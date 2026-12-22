package dev.gatget.node.vpn

import android.Manifest
import android.app.Activity
import android.content.pm.PackageManager
import android.graphics.Color
import android.os.Bundle
import android.view.WindowManager
import com.google.zxing.BarcodeFormat
import com.google.zxing.ResultPoint
import com.journeyapps.barcodescanner.BarcodeCallback
import com.journeyapps.barcodescanner.BarcodeResult
import com.journeyapps.barcodescanner.DecoratedBarcodeView
import com.journeyapps.barcodescanner.DefaultDecoderFactory

/** Reads one QR code with the camera, on the device. */
class QrScanActivity : Activity() {
    private lateinit var view: DecoratedBarcodeView
    private var asked = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // The code contains a private key.
        window.setFlags(WindowManager.LayoutParams.FLAG_SECURE, WindowManager.LayoutParams.FLAG_SECURE)
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        asked = savedInstanceState?.getBoolean(ASKED) ?: false
        view = DecoratedBarcodeView(this)
        view.fitsSystemWindows = true
        view.setBackgroundColor(Color.BLACK)
        view.barcodeView.decoderFactory = DefaultDecoderFactory(listOf(BarcodeFormat.QR_CODE))
        view.setStatusText(intent.getStringExtra(PROMPT).orEmpty())
        setContentView(view)
        view.decodeSingle(object : BarcodeCallback {
            override fun barcodeResult(result: BarcodeResult) {
                // Kept in the process: a result intent would travel through the system.
                found = result.text
                setResult(RESULT_OK)
                finish()
            }

            override fun possibleResultPoints(points: MutableList<ResultPoint>?) = Unit
        })
    }

    override fun onResume() {
        super.onResume()
        when {
            checkSelfPermission(Manifest.permission.CAMERA) == PackageManager.PERMISSION_GRANTED -> view.resume()
            !asked -> {
                asked = true
                requestPermissions(arrayOf(Manifest.permission.CAMERA), 1)
            }
        }
    }

    override fun onRequestPermissionsResult(code: Int, permissions: Array<out String>, results: IntArray) {
        super.onRequestPermissionsResult(code, permissions, results)
        if (results.firstOrNull() == PackageManager.PERMISSION_GRANTED) return
        setResult(DENIED)
        finish()
    }

    override fun onPause() {
        super.onPause()
        view.pause()
    }

    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        outState.putBoolean(ASKED, asked)
    }

    companion object {
        const val PROMPT = "prompt"
        const val DENIED = RESULT_FIRST_USER
        private const val ASKED = "asked"
        private var found: String? = null

        /** The text of the last code, once. */
        fun take(): String? = found.also { found = null }
    }
}
