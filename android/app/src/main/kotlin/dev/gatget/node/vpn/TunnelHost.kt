package dev.gatget.node.vpn

import android.content.Context
import android.net.VpnService
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.system.ErrnoException
import android.system.Os
import android.system.OsConstants
import com.wireguard.android.backend.BackendException
import com.wireguard.android.backend.GoBackend
import com.wireguard.android.backend.Tunnel
import com.wireguard.config.BadConfigException
import com.wireguard.config.Config
import com.wireguard.config.InetNetwork
import com.wireguard.config.Interface
import com.wireguard.config.Peer
import java.net.Inet4Address
import java.net.InetAddress
import java.net.InetSocketAddress
import java.net.SocketException
import java.util.concurrent.Callable
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit
import java.util.concurrent.TimeoutException

/**
 * The tunnel of the app: the WireGuard library on top of Android's
 * `VpnService`. One for the whole process.
 *
 * Two rules are kept here, whatever the caller asks for:
 *
 * - Only this app goes through the tunnel.
 * - `VpnService.prepare()` disconnects the VPN of another app when the user
 *   confirmed this one before. It is therefore only called after looking for
 *   another VPN, unless the user asked to replace it.
 */
internal class TunnelHost private constructor(private val context: Context) {
    private val worker = Executors.newSingleThreadExecutor()
    private val lookups = Executors.newCachedThreadPool()
    private val main = Handler(Looper.getMainLooper())
    private val networks = Networks(context)

    @Volatile private var backend: GoBackend? = null

    @Volatile private var current: AppTunnel? = null

    @Volatile private var addresses: Set<InetAddress> = emptySet()

    @Volatile private var stoppedAt = 0L

    /**
     * The living activities; there can be two for a moment, or for longer if
     * another app opens this one in its own task. Main thread only. Called
     * when the tunnel stops without being asked to.
     */
    private val listeners = mutableListOf<() -> Unit>()

    val activeId: String? get() = current?.id

    private inner class AppTunnel(val id: String) : Tunnel {
        @Volatile var stopping = false

        // Shown by Android in its VPN settings and used in the system log.
        override fun getName() = "GATGET Node"

        override fun onStateChange(newState: Tunnel.State) {
            if (newState != Tunnel.State.DOWN) return
            stoppedAt = SystemClock.elapsedRealtime()
            if (current === this) current = null
            if (!stopping) main.post { listeners.toList().forEach { it() } }
        }
    }

    /** Addresses of the tunnel while it is up and shortly afterwards. */
    fun recentAddresses(): Set<InetAddress> =
        if (current != null || justStopped()) addresses else emptySet()

    private fun justStopped() = stoppedAt != 0L && SystemClock.elapsedRealtime() - stoppedAt < SETTLE_MS

    /** Runs [task] on the tunnel's thread and hands its result to the main thread. */
    fun <T> run(task: () -> T, done: (Result<T>) -> Unit) {
        worker.execute {
            val result = runCatching(task)
            main.post { done(result) }
        }
    }

    /**
     * Starts the tunnel. Returns `up`, or why it did not start: `otherVpn`,
     * `consent` (Android wants to ask the user), `config`, `dns`, `service`.
     */
    fun up(id: String, text: String, replaceOther: Boolean): String {
        val config = try {
            appOnly(Config.parse(text.byteInputStream()))
        } catch (_: BadConfigException) {
            return "config"
        }
        // Before the lookup: another tunnel would send that to its own DNS.
        down()
        if (!awaitStopped()) return "service"
        if (!resolve(config)) return "dns"
        if (!replaceOther && !awaitNoVpn()) return "otherVpn"
        val tunnel = AppTunnel(id)
        return try {
            if (VpnService.prepare(context) != null) return "consent"
            val b = backend ?: GoBackend(context).also {
                backend = it
                // Never asked for (see the manifest); do nothing if it happens.
                GoBackend.setAlwaysOnCallback { }
            }
            addresses = config.`interface`.addresses.map { it.address }.toSet()
            current = tunnel
            b.setState(tunnel, Tunnel.State.UP, config)
            if (awaitRoute(tunnel, config)) "up" else "service".also { down() }
        } catch (e: BackendException) {
            when (e.reason) {
                BackendException.Reason.VPN_NOT_AUTHORIZED, BackendException.Reason.TUN_CREATION_ERROR -> "consent"
                BackendException.Reason.DNS_RESOLUTION_FAILURE -> "dns"
                else -> "service"
            }
        } catch (_: IllegalArgumentException) {
            "config" // An address or route that Android refuses.
        } catch (_: Exception) {
            "service"
        } catch (_: LinkageError) {
            "service"
        }.also { if (it != "up" && current === tunnel) current = null }
    }

    /** Stops the tunnel, if there is one. */
    fun down() {
        val tunnel = current ?: return
        tunnel.stopping = true
        try {
            backend?.setState(tunnel, Tunnel.State.DOWN, null)
        } finally {
            if (current === tunnel) current = null
        }
    }

    fun stats(): Map<String, Any>? {
        val tunnel = current ?: return null
        val s = backend?.getStatistics(tunnel) ?: return null
        val handshake = s.peers().mapNotNull { s.peer(it)?.latestHandshakeEpochMillis }.maxOrNull() ?: 0L
        return mapOf("rx" to s.totalRx(), "tx" to s.totalTx(), "handshake" to handshake)
    }

    /** A screen of the app is there and controls the tunnel. */
    fun attach(onLost: () -> Unit) {
        main.removeCallbacks(releaseTask)
        listeners += onLost
    }

    /** After the last one the process may stay, but nobody controls the tunnel any more. */
    fun detach(onLost: () -> Unit) {
        listeners -= onLost
        if (listeners.isEmpty()) main.postDelayed(releaseTask, RELEASE_MS)
    }

    private val releaseTask = Runnable { run({ down() }) { } }

    /** [config] for this app alone, whatever its file said about other apps. */
    private fun appOnly(config: Config): Config {
        val i = config.`interface`
        val own = Interface.Builder()
            .addAddresses(i.addresses)
            .addDnsServers(i.dnsServers)
            .addDnsSearchDomains(i.dnsSearchDomains)
            .setKeyPair(i.keyPair)
            .includeApplication(context.packageName)
        i.listenPort.ifPresent { own.setListenPort(it) }
        i.mtu.ifPresent { own.setMtu(it) }
        return Config.Builder().setInterface(own.build()).addPeers(config.peers).build()
    }

    /** Looks up the endpoints. The library alone would try for a long time, and log the names. */
    private fun resolve(config: Config): Boolean {
        val endpoints = config.peers.mapNotNull { p: Peer -> p.endpoint.orElse(null) }
        repeat(LOOKUPS) { attempt ->
            if (attempt > 0) Thread.sleep(LOOKUP_PAUSE_MS)
            val lookup = lookups.submit(Callable { endpoints.all { it.resolved.isPresent } })
            try {
                if (lookup.get(LOOKUP_MS, TimeUnit.MILLISECONDS)) return true
            } catch (_: Exception) {
                lookup.cancel(true)
            }
        }
        return false
    }

    /** The service of a stopped tunnel ends a moment later, and would take a new tunnel with it. */
    private fun awaitStopped(): Boolean {
        repeat(STOP_POLLS) {
            if (!serviceAlive()) return true
            Thread.sleep(100)
        }
        return false
    }

    private fun serviceAlive(): Boolean {
        val b = backend ?: return false
        return try {
            // Only asks whether there is a service object.
            b.isAlwaysOn
            true
        } catch (_: TimeoutException) {
            false
        } catch (_: LinkageError) {
            true // There is one, but Android < 10 lacks the method behind it.
        }
    }

    /** Waits for the network of the own, stopped tunnel to go away. */
    private fun awaitNoVpn(): Boolean {
        while (true) {
            if (networks.vpns().isEmpty()) return true
            if (!justStopped()) return false
            Thread.sleep(100)
        }
    }

    /**
     * The tunnel exists before Android sends this app's connections there.
     * One that is made in between would still go to the network the phone is
     * in, where somebody else can have the address of the server. The kernel
     * knows the way of this app; asking it sends nothing.
     */
    private fun awaitRoute(tunnel: AppTunnel, config: Config): Boolean {
        val own = addresses
        val targets = config.peers.flatMap { it.allowedIps }.map { inside(it) }
            .filter { t -> t !in own && own.any { it.javaClass == t.javaClass } }
        if (targets.isEmpty()) return true
        repeat(ROUTE_POLLS) {
            if (current !== tunnel) return false
            if (targets.any { sourceFor(it) in own }) return true
            Thread.sleep(100)
        }
        return false
    }

    /** An address in [net]: its second one, or one for documentation if [net] is everything. */
    private fun inside(net: InetNetwork): InetAddress {
        val bytes = net.address.address
        if (net.mask == 0) {
            return InetAddress.getByAddress(
                if (bytes.size == 4) byteArrayOf(192.toByte(), 0, 2, 1)
                else byteArrayOf(0x20, 0x01, 0x0d, 0xb8.toByte()) + ByteArray(11) + byteArrayOf(1),
            )
        }
        for (bit in net.mask until bytes.size * 8) {
            bytes[bit / 8] = (bytes[bit / 8].toInt() and (0x80 shr bit % 8).inv()).toByte()
        }
        if (net.mask < bytes.size * 8) bytes[bytes.size - 1] = (bytes.last() + 1).toByte()
        return InetAddress.getByAddress(bytes)
    }

    /** The own address the kernel would use towards [target], or null without a way there. */
    private fun sourceFor(target: InetAddress): InetAddress? {
        val family = if (target is Inet4Address) OsConstants.AF_INET else OsConstants.AF_INET6
        return try {
            val socket = Os.socket(family, OsConstants.SOCK_DGRAM, 0)
            try {
                Os.connect(socket, target, PROBE_PORT)
                (Os.getsockname(socket) as? InetSocketAddress)?.address
            } finally {
                Os.close(socket)
            }
        } catch (_: ErrnoException) {
            null
        } catch (_: SocketException) {
            null
        }
    }

    companion object {
        private const val ROUTE_POLLS = 80
        private const val PROBE_PORT = 9
        private const val SETTLE_MS = 3000L
        private const val STOP_POLLS = 50
        private const val RELEASE_MS = 10_000L
        private const val LOOKUPS = 3
        private const val LOOKUP_MS = 5000L
        private const val LOOKUP_PAUSE_MS = 700L

        @Volatile private var instance: TunnelHost? = null

        fun of(context: Context): TunnelHost = instance ?: synchronized(this) {
            instance ?: TunnelHost(context.applicationContext).also { instance = it }
        }
    }
}
