package dev.gatget.node.vpn

import android.content.Context
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.net.NetworkRequest
import android.os.Build
import android.os.Process

/**
 * What the app needs to know about the networks of the device: whether
 * there is one, and whether another VPN is running. No names, no addresses,
 * nothing that identifies a place.
 */
internal class Networks(context: Context) {
    private val manager = context.getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager

    /** Every VPN of the device, also one that this app does not go through. */
    @Suppress("DEPRECATION")
    fun vpns(): List<Network> = manager.allNetworks.filter { has(it, NetworkCapabilities.TRANSPORT_VPN) }

    /**
     * VPNs of other apps. Android runs one per user, so while the own
     * tunnel is up there is none. Shortly after it stopped its network can
     * still be listed.
     */
    fun otherVpns(tunnel: TunnelHost): List<Network> = vpns().filterNot { isOwn(it, tunnel) }

    private fun isOwn(network: Network, tunnel: TunnelHost): Boolean {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            return manager.getNetworkCapabilities(network)?.ownerUid == Process.myUid()
        }
        val addresses = tunnel.recentAddresses()
        return addresses.isNotEmpty() &&
            manager.getLinkProperties(network)?.linkAddresses.orEmpty().any { it.address in addresses }
    }

    /** The networks below any VPN, the nearest first: Wi-Fi and cable before mobile data. */
    @Suppress("DEPRECATION")
    fun underlying(): List<Network> = manager.allNetworks
        .filter {
            val caps = manager.getNetworkCapabilities(it)
            caps != null && !caps.hasTransport(NetworkCapabilities.TRANSPORT_VPN) &&
                caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)
        }
        .sortedBy { if (isNear(it)) 0 else 1 }

    /** What the app uses without a VPN: mobile data only when there is no Wi-Fi or cable. */
    fun nearest(): List<Network> = underlying().let { below -> below.filter { isNear(it) }.ifEmpty { below } }

    private fun isNear(network: Network) =
        has(network, NetworkCapabilities.TRANSPORT_WIFI) || has(network, NetworkCapabilities.TRANSPORT_ETHERNET)

    private fun has(network: Network, transport: Int): Boolean =
        manager.getNetworkCapabilities(network)?.hasTransport(transport) ?: false

    fun snapshot(tunnel: TunnelHost): Map<String, Any> {
        val below = underlying()
        val near = below.filter { isNear(it) }
        val others = otherVpns(tunnel)
        return mapOf(
            "online" to below.isNotEmpty(),
            "near" to near.isNotEmpty(),
            // Changes with every new connection, even to the same Wi-Fi.
            "key" to (near.ifEmpty { below }).map { it.networkHandle }.sorted().joinToString(","),
            "otherVpn" to others.isNotEmpty(),
            "otherVpnCoversApp" to (manager.activeNetwork?.let { it in others } ?: false),
        )
    }

    /** Calls [changed] on every change until the returned function is called. */
    fun watch(changed: () -> Unit): () -> Unit {
        class Callback : ConnectivityManager.NetworkCallback() {
            override fun onAvailable(network: Network) = changed()
            override fun onLost(network: Network) = changed()
            override fun onCapabilitiesChanged(network: Network, capabilities: NetworkCapabilities) = changed()
        }

        val own = Callback()
        val all = Callback()
        manager.registerDefaultNetworkCallback(own)
        manager.registerNetworkCallback(
            NetworkRequest.Builder()
                .addCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)
                .removeCapability(NetworkCapabilities.NET_CAPABILITY_NOT_VPN)
                .build(),
            all,
        )
        return {
            for (c in listOf(own, all)) {
                try {
                    manager.unregisterNetworkCallback(c)
                } catch (_: IllegalArgumentException) {
                    // Already gone.
                }
            }
        }
    }
}
