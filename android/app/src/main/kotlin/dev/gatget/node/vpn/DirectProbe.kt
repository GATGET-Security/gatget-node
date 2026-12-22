package dev.gatget.node.vpn

import android.annotation.SuppressLint
import android.net.Network
import android.net.VpnService
import java.io.IOException
import java.net.InetSocketAddress
import java.net.Socket
import java.security.MessageDigest
import java.security.cert.CertificateException
import java.security.cert.X509Certificate
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean
import javax.net.ssl.HttpsURLConnection
import javax.net.ssl.SSLContext
import javax.net.ssl.SSLSocket
import javax.net.ssl.X509TrustManager

/**
 * Checks whether the user's server answers outside the tunnel while it is
 * up: a TLS handshake that only succeeds with the confirmed certificate. No
 * request is sent, so no other device ever sees a sign-in.
 */
internal object DirectProbe {
    /** Lets single connections of this app past its own tunnel. */
    private val passage = object : VpnService() {}

    private val guard = Executors.newSingleThreadScheduledExecutor { Thread(it, "probe").apply { isDaemon = true } }

    /** `match`, `foreign` (something else answers there) or `unreachable`. */
    fun check(networks: List<Network>, host: String, port: Int, pin: String?, timeoutMs: Int): String {
        var result = UNREACHABLE
        for (network in networks) {
            val addresses = try {
                network.getAllByName(host).take(MAX_ADDRESSES)
            } catch (_: Exception) {
                continue
            }
            for (address in addresses) {
                val answer = Socket().use { socket ->
                    // Whoever answers byte by byte would never run into the timeout of a read.
                    val expired = AtomicBoolean()
                    val end = guard.schedule({
                        expired.set(true)
                        runCatching { socket.close() }
                    }, timeoutMs.toLong(), TimeUnit.MILLISECONDS)
                    try {
                        network.bindSocket(socket)
                        passage.protect(socket)
                        socket.connect(InetSocketAddress(address, port), timeoutMs)
                        socket.soTimeout = timeoutMs
                    } catch (_: IOException) {
                        return@use UNREACHABLE
                    }
                    val seen = identify(socket, host, port, pin)
                    end.cancel(false)
                    if (seen == FOREIGN && expired.get()) UNREACHABLE else seen
                }
                if (answer == MATCH) return MATCH
                if (answer == FOREIGN) result = FOREIGN
            }
        }
        return result
    }

    private fun identify(socket: Socket, host: String, port: Int, pin: String?): String = try {
        val tls = SSLContext.getInstance("TLS")
        // Without a pin the trust store of the system decides.
        tls.init(null, if (pin == null) null else arrayOf(PinnedTrust(pin)), null)
        (tls.socketFactory.createSocket(socket, host, port, true) as SSLSocket).use { ssl ->
            ssl.startHandshake()
            val named = pin != null || HttpsURLConnection.getDefaultHostnameVerifier().verify(host, ssl.session)
            if (named) MATCH else FOREIGN
        }
    } catch (_: java.net.SocketTimeoutException) {
        UNREACHABLE
    } catch (_: java.net.SocketException) {
        UNREACHABLE
    } catch (_: Exception) {
        FOREIGN
    }

    /** Accepts exactly one certificate, by its SHA-256 fingerprint. */
    @SuppressLint("CustomX509TrustManager")
    private class PinnedTrust(pin: String) : X509TrustManager {
        private val expected = pin.filter { it.isLetterOrDigit() }.lowercase()

        override fun checkServerTrusted(chain: Array<X509Certificate>?, authType: String?) {
            val leaf = chain?.firstOrNull() ?: throw CertificateException("no certificate")
            val digest = MessageDigest.getInstance("SHA-256").digest(leaf.encoded)
            if (digest.joinToString("") { "%02x".format(it) } != expected) throw CertificateException("other certificate")
        }

        override fun checkClientTrusted(chain: Array<X509Certificate>?, authType: String?) =
            throw CertificateException("not a server")

        override fun getAcceptedIssuers(): Array<X509Certificate> = emptyArray()
    }

    private const val MATCH = "match"
    private const val FOREIGN = "foreign"
    private const val UNREACHABLE = "unreachable"
    private const val MAX_ADDRESSES = 4
}
