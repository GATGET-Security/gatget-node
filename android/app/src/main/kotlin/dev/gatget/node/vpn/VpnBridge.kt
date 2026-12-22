package dev.gatget.node.vpn

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.net.VpnService
import android.os.Handler
import android.os.Looper
import android.provider.OpenableColumns
import android.provider.Settings
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

/**
 * Connects the Dart side (`lib/data/vpn/vpn_platform.dart`) with the tunnel.
 * Errors carry a fixed word, never a configuration or an address.
 */
class VpnBridge(private val activity: Activity, messenger: BinaryMessenger) :
    MethodChannel.MethodCallHandler, EventChannel.StreamHandler {
    private val tunnel = TunnelHost.of(activity)
    private val networks = Networks(activity.applicationContext)
    private val io = Executors.newCachedThreadPool()
    private val main = Handler(Looper.getMainLooper())
    private val methods = MethodChannel(messenger, "dev.gatget.node/vpn")
    private val events = EventChannel(messenger, "dev.gatget.node/vpn/events")

    private var sink: EventChannel.EventSink? = null
    private var stopWatching: (() -> Unit)? = null
    private var last: Map<String, Any>? = null

    /** What waits for an activity result, by request code. */
    private val waiting = mutableMapOf<Int, MethodChannel.Result>()

    private val onLost: () -> Unit = { sink?.success(mapOf("event" to "lost")) }

    init {
        tunnel.attach(onLost)
        methods.setMethodCallHandler(this)
        events.setStreamHandler(this)
    }

    fun dispose() {
        methods.setMethodCallHandler(null)
        events.setStreamHandler(null)
        onCancel(null)
        tunnel.detach(onLost)
        QrScanActivity.take()
        io.shutdown()
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        try {
            when (call.method) {
                "network" -> result.success(networks.snapshot(tunnel))
                "active" -> result.success(tunnel.activeId)
                "stats" -> tunnel.run({ tunnel.stats() }) { result.success(it.getOrNull()) }
                "up" -> {
                    val id = call.argument<String>("id")!!
                    val config = call.argument<String>("config")!!
                    val replace = call.argument<Boolean>("replaceOther") ?: false
                    tunnel.run({ tunnel.up(id, config, replace) }) { result.success(it.getOrDefault("service")) }
                }
                "down" -> tunnel.run({ tunnel.down() }) { result.success(null) }
                "probeDirect" -> probe(call, result)
                "requestConsent" -> requestConsent(call.argument<Boolean>("replaceOther") ?: false, result)
                "openVpnSettings" -> result.success(openVpnSettings())
                "pickFile" -> pickFile(result)
                "scanQr" -> scanQr(call.argument<String>("prompt").orEmpty(), result)
                else -> result.notImplemented()
            }
        } catch (e: Exception) {
            result.error("vpn", e.javaClass.simpleName, null)
        }
    }

    // --- Network events ------------------------------------------------------

    override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        sink = events
        last = null
        stopWatching?.invoke()
        stopWatching = networks.watch { main.post(::report) }
        report()
    }

    override fun onCancel(arguments: Any?) {
        stopWatching?.invoke()
        stopWatching = null
        sink = null
    }

    private fun report() {
        val events = sink ?: return
        val now = networks.snapshot(tunnel)
        if (now == last) return
        last = now
        events.success(mapOf("event" to "network") + now)
    }

    // --- Checks --------------------------------------------------------------

    private fun probe(call: MethodCall, result: MethodChannel.Result) {
        val host = call.argument<String>("host")!!
        val port = call.argument<Int>("port")!!
        val pin = call.argument<String>("pin")
        val timeout = call.argument<Int>("timeoutMs") ?: 3000
        io.execute {
            val answer = runCatching { DirectProbe.check(networks.nearest(), host, port, pin, timeout) }
            main.post { result.success(answer.getOrDefault("unreachable")) }
        }
    }

    // --- Consent and settings --------------------------------------------------

    /** `granted`, `denied`, `otherVpn` or `unsupported`. */
    private fun requestConsent(replaceOther: Boolean, result: MethodChannel.Result) {
        // Asking disconnects the other VPN if this app was confirmed before.
        if (!replaceOther && networks.otherVpns(tunnel).isNotEmpty()) return result.success("otherVpn")
        val intent = VpnService.prepare(activity) ?: return result.success("granted")
        start(CONSENT, intent, result)
    }

    private fun openVpnSettings(): Boolean {
        for (action in listOf(Settings.ACTION_VPN_SETTINGS, Settings.ACTION_WIRELESS_SETTINGS)) {
            try {
                activity.startActivity(Intent(action))
                return true
            } catch (_: ActivityNotFoundException) {
                // Try the next one.
            }
        }
        return false
    }

    // --- Import ----------------------------------------------------------------

    private fun pickFile(result: MethodChannel.Result) = start(
        FILE,
        Intent(Intent.ACTION_OPEN_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE).setType("*/*"),
        result,
    )

    private fun scanQr(prompt: String, result: MethodChannel.Result) {
        if (!activity.packageManager.hasSystemFeature(PackageManager.FEATURE_CAMERA_ANY)) {
            return result.error("noCamera", null, null)
        }
        QrScanActivity.take()
        start(QR, Intent(activity, QrScanActivity::class.java).putExtra(QrScanActivity.PROMPT, prompt), result)
    }

    private fun start(code: Int, intent: Intent, result: MethodChannel.Result) {
        if (waiting.containsKey(code)) return result.error("busy", null, null)
        waiting[code] = result
        try {
            @Suppress("DEPRECATION")
            activity.startActivityForResult(intent, code)
        } catch (_: ActivityNotFoundException) {
            waiting.remove(code)
            if (code == CONSENT) result.success("unsupported") else result.error("unsupported", null, null)
        }
    }

    /** Returns whether the result was for this class. */
    fun onActivityResult(code: Int, resultCode: Int, data: Intent?): Boolean {
        if (code !in listOf(CONSENT, FILE, QR)) return false
        val result = waiting.remove(code) ?: return true
        when (code) {
            CONSENT -> result.success(if (resultCode == Activity.RESULT_OK) "granted" else "denied")
            FILE -> {
                val uri = data?.data
                if (resultCode != Activity.RESULT_OK || uri == null) result.success(null) else read(uri, result)
            }
            QR -> when (resultCode) {
                Activity.RESULT_OK -> result.success(QrScanActivity.take())
                QrScanActivity.DENIED -> result.error("denied", null, null)
                else -> result.success(null)
            }
        }
        return true
    }

    private fun read(uri: Uri, result: MethodChannel.Result) {
        io.execute {
            val file = runCatching {
                val name = activity.contentResolver
                    .query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)
                    ?.use { if (it.moveToFirst()) it.getString(0) else null }
                val bytes = activity.contentResolver.openInputStream(uri)!!.use { input ->
                    // One byte more than allowed, so that the reader can tell.
                    val buffer = ByteArray(MAX_FILE + 1)
                    var size = 0
                    while (size < buffer.size) {
                        val n = input.read(buffer, size, buffer.size - size)
                        if (n < 0) break
                        size += n
                    }
                    buffer.copyOf(size)
                }
                mapOf("name" to (name ?: ""), "bytes" to bytes)
            }
            main.post {
                file.fold({ result.success(it) }, { result.error("unreadable", null, null) })
            }
        }
    }

    private companion object {
        const val CONSENT = 0x6701
        const val FILE = 0x6702
        const val QR = 0x6703
        const val MAX_FILE = 1024 * 1024
    }
}
