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
        val run = Run(engine, bridge, FolderBridge(applicationContext, messenger))
        bridge.onDone = { again -> main.post { if (close(params.jobId, run)) jobFinished(params, again) } }
        // Android may start it again while the one before still writes down how far it came.
        runs.put(params.jobId, run)?.let { free(it) }
        // With its library: in the emulator tests the app starts from another one.
        engine.dartExecutor.executeDartEntrypoint(
            DartExecutor.DartEntrypoint(loader.findAppBundlePath(), LIBRARY, "syncInBackground"),
        )
        return true
    }

    /** Time is up, or the network is gone. The next run goes on. */
    override fun onStopJob(params: JobParameters): Boolean {
        val run = runs[params.jobId] ?: return false
        run.bridge.onDone = { main.post { close(params.jobId, run) } }
        run.bridge.stop()
        // It writes down how far it came, but does not get forever for that.
        main.postDelayed({ close(params.jobId, run) }, GRACE)
        return true
    }

    /** Only [run] itself, never a newer one of the same pair. */
    private fun close(id: Int, run: Run): Boolean {
        if (runs[id] !== run) return false
        runs.remove(id)
        free(run)
        return true
    }

    private fun free(run: Run) {
        run.bridge.dispose()
        run.folders.dispose()
        run.engine.destroy()
    }

    override fun onDestroy() {
        runs.values.forEach { free(it) }
        runs.clear()
        super.onDestroy()
    }

    companion object {
        const val PAIR = "pair"
        const val WISH = "wish"
        private const val LIBRARY = "package:gatget_node/main.dart"
        private const val GRACE = 8_000L
    }
}
