package dev.gatget.node

import android.content.Intent
import android.content.pm.PackageInfo
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.SystemClock
import android.provider.Settings
import android.view.WindowManager
import androidx.core.content.FileProvider
import dev.gatget.node.files.FilesBridge
import dev.gatget.node.files.FolderBridge
import dev.gatget.node.sync.SyncBridge
import dev.gatget.node.vpn.VpnBridge
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.security.MessageDigest

// FragmentActivity is required by local_auth (BiometricPrompt).
class MainActivity : FlutterFragmentActivity() {
    private var vpn: VpnBridge? = null
    private var files: FilesBridge? = null
    private var folders: FolderBridge? = null
    private var sync: SyncBridge? = null
    private var privacyScreen = false
    private var secretScreen = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // The recent-apps preview would show server names, addresses and
        // terminal output. Android 13+ can hide just the preview; the user
        // can still take screenshots.
        if (Build.VERSION.SDK_INT >= 33) setRecentsScreenshotEnabled(false)
    }

    /**
     * Older Android versions can hide the preview only with FLAG_SECURE,
     * which also blocks screenshots: used while the app lock is on.
     */
    private fun setPrivacyScreen(enabled: Boolean): Boolean {
        if (Build.VERSION.SDK_INT >= 33) return true
        privacyScreen = enabled
        updateSecureFlag()
        return true
    }

    /** No screenshots and recordings while private keys can be on the screen. */
    private fun setSecretScreen(enabled: Boolean): Boolean {
        secretScreen = enabled
        updateSecureFlag()
        return true
    }

    private fun updateSecureFlag() {
        if (privacyScreen || secretScreen) {
            window.setFlags(WindowManager.LayoutParams.FLAG_SECURE, WindowManager.LayoutParams.FLAG_SECURE)
        } else {
            window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        vpn = VpnBridge(this, flutterEngine.dartExecutor.binaryMessenger)
        files = FilesBridge(this, flutterEngine.dartExecutor.binaryMessenger)
        folders = FolderBridge(applicationContext, flutterEngine.dartExecutor.binaryMessenger)
        sync = SyncBridge(applicationContext, flutterEngine.dartExecutor.binaryMessenger)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "shareText" -> result.success(
                        shareText(call.argument<String>("text") ?: "", call.argument<String>("subject") ?: ""),
                    )
                    "systemInfo" -> result.success(
                        mapOf("release" to Build.VERSION.RELEASE, "sdk" to Build.VERSION.SDK_INT),
                    )
                    "uptime" -> result.success(SystemClock.elapsedRealtime())
                    "installedPackage" -> result.success(installedPackage())
                    "inspectApk" -> result.success(inspectApk(updateFile(call.argument<String>("path"))))
                    "updateDirectory" -> result.success(updateDir().absolutePath)
                    "installApk" -> result.success(installApk(updateFile(call.argument<String>("path"))))
                    "setSecretScreen" -> result.success(setSecretScreen(call.argument<Boolean>("enabled") ?: false))
                    "setPrivacyScreen" -> result.success(setPrivacyScreen(call.argument<Boolean>("enabled") ?: false))
                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                // Only the exception type: no paths or other details.
                result.error("platform", e.javaClass.simpleName, null)
            }
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        vpn?.dispose()
        vpn = null
        files?.dispose()
        files = null
        folders?.dispose()
        folders = null
        sync?.dispose()
        sync = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    @Deprecated("The VPN consent and the file pickers still answer here.")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (vpn?.onActivityResult(requestCode, resultCode, data) == true) return
        if (files?.onActivityResult(requestCode, resultCode, data) == true) return
        @Suppress("DEPRECATION")
        super.onActivityResult(requestCode, resultCode, data)
    }

    /** Private directory for downloaded updates (app cache, not shared). */
    private fun updateDir(): File = File(cacheDir, "updates").apply { mkdirs() }

    /** Accepts only APK files directly inside [updateDir]. */
    private fun updateFile(path: String?): File {
        val file = File(path ?: throw IllegalArgumentException("path")).canonicalFile
        require(file.parentFile == updateDir().canonicalFile && file.name.endsWith(".apk")) { "path" }
        return file
    }

    private fun shareText(text: String, subject: String): Boolean {
        val send = Intent(Intent.ACTION_SEND).apply {
            type = "text/plain"
            putExtra(Intent.EXTRA_TEXT, text)
            putExtra(Intent.EXTRA_SUBJECT, subject)
        }
        startActivity(Intent.createChooser(send, subject))
        return true
    }

    private fun installedPackage(): Map<String, Any> = facts(packageInfo(null) ?: throw IllegalStateException("package"))

    private fun inspectApk(file: File): Map<String, Any>? = packageInfo(file)?.let { facts(it) }

    @Suppress("DEPRECATION")
    private fun packageInfo(apk: File?): PackageInfo? {
        // GET_SIGNATURES as well: the fallback when signingInfo is missing.
        val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            PackageManager.GET_SIGNING_CERTIFICATES or PackageManager.GET_SIGNATURES
        } else {
            PackageManager.GET_SIGNATURES
        }
        if (apk == null) return packageManager.getPackageInfo(packageName, flags)
        val info = packageManager.getPackageArchiveInfo(apk.absolutePath, flags) ?: return null
        // Some Android versions only read an archive's signatures with these set.
        info.applicationInfo?.let {
            it.sourceDir = apk.absolutePath
            it.publicSourceDir = apk.absolutePath
        }
        return info
    }

    /** App id, versionCode and SHA-256 digests of the signing certificates. */
    @Suppress("DEPRECATION")
    private fun facts(info: PackageInfo): Map<String, Any> {
        val signers = mutableListOf<String>()
        val history = mutableListOf<String>()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            val signing = info.signingInfo
            if (signing != null) {
                if (signing.hasMultipleSigners()) {
                    signing.apkContentsSigners?.forEach { signers.add(sha256(it.toByteArray())) }
                } else {
                    // Oldest first; the last entry is the current certificate.
                    val chain = signing.signingCertificateHistory
                    chain?.forEach { history.add(sha256(it.toByteArray())) }
                    chain?.lastOrNull()?.let { signers.add(sha256(it.toByteArray())) }
                }
            }
        }
        if (signers.isEmpty()) {
            info.signatures?.forEach { signers.add(sha256(it.toByteArray())) }
        }
        val versionCode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            info.longVersionCode
        } else {
            info.versionCode.toLong()
        }
        return mapOf(
            "packageName" to (info.packageName ?: ""),
            "versionCode" to versionCode,
            "signers" to signers,
            "history" to history,
        )
    }

    private fun canInstall(): Boolean =
        Build.VERSION.SDK_INT < Build.VERSION_CODES.O || packageManager.canRequestPackageInstalls()

    /** Hands a verified APK to the system installer, which asks the user. */
    private fun installApk(file: File): String {
        if (!canInstall()) {
            startActivity(Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, Uri.parse("package:$packageName")))
            return "needsPermission"
        }
        val uri = FileProvider.getUriForFile(this, "$packageName.updates", file)
        val intent = Intent(Intent.ACTION_VIEW).apply {
            setDataAndType(uri, "application/vnd.android.package-archive")
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        startActivity(intent)
        return "started"
    }

    private fun sha256(bytes: ByteArray): String =
        MessageDigest.getInstance("SHA-256").digest(bytes).joinToString("") { "%02x".format(it) }

    private companion object {
        const val CHANNEL = "dev.gatget.node/platform"
    }
}
