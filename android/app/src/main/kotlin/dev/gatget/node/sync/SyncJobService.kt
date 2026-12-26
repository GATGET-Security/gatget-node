package dev.gatget.node.sync

import android.app.job.JobParameters
import android.app.job.JobService
import android.os.Handler
import android.os.Looper
import dev.gatget.node.files.FolderBridge
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor

/**
 * Synchronises one pair of folders when Android says it is time, without a
 * screen: it runs `syncInBackground` of the app. There is nobody to ask, so
 * whatever would need an answer is left for the next time the app is open.
 */
class SyncJobService : JobService() {
    private class Run(val engine: FlutterEngine, val bridge: SyncBridge, val folders: FolderBridge)

    private val runs = mutableMapOf<Int, Run>()
    private val main = Handler(Looper.getMainLooper())

    override fun onStartJob(params: JobParameters): Boolean {
        val pair = params.extras.getString(PAIR) ?: return false
        val loader = FlutterInjector.instance().flutterLoader()
        if (!loader.initialized()) {
            loader.startInitialization(applicationContext)
            loader.ensureInitializationComplete(applicationContext, null)
        }
        val engine = FlutterEngine(applicationContext)
        val messenger = engine.dartExecutor.binaryMessenger
        val bridge = SyncBridge(applicationContext, messenger)
        bridge.job = pair
        bridge.onDone = { again -> main.post { end(params, again) } }
        runs[params.jobId] = Run(engine, bridge, FolderBridge(applicationContext, messenger))
        engine.dartExecutor.executeDartEntrypoint(
            DartExecutor.DartEntrypoint(loader.findAppBundlePath(), "syncInBackground"),
        )
        return true
    }

    /** Time is up, or the network is gone. The next run goes on. */
    override fun onStopJob(params: JobParameters): Boolean {
        val run = runs[params.jobId] ?: return false
        run.bridge.onDone = { main.post { close(params.jobId) } }
        run.bridge.stop()
        // It writes down how far it came, but does not get forever for that.
        main.postDelayed({ close(params.jobId) }, GRACE)
        return true
    }

    private fun end(params: JobParameters, again: Boolean) {
        if (!runs.containsKey(params.jobId)) return
        close(params.jobId)
        jobFinished(params, again)
    }

    private fun close(id: Int) {
        val run = runs.remove(id) ?: return
        run.bridge.dispose()
        run.folders.dispose()
        run.engine.destroy()
    }

    override fun onDestroy() {
        for (id in runs.keys.toList()) close(id)
        super.onDestroy()
    }

    companion object {
        const val PAIR = "pair"
        const val WISH = "wish"
        private const val GRACE = 8_000L
    }
}
