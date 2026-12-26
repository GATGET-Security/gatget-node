package dev.gatget.node.sync

import android.app.job.JobInfo
import android.app.job.JobScheduler
import android.content.ComponentName
import android.content.Context
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.os.Build
import android.os.BatteryManager
import android.os.PersistableBundle
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.File

/**
 * What the synchronisation needs from Android (docs/adr/0042): a private
 * directory, one run at a time in the whole process, what the phone is
 * connected to, and the clock of the system.
 */
class SyncBridge(private val context: Context, messenger: BinaryMessenger) {
    private val channel = MethodChannel(messenger, CHANNEL)

    /** Of the engine Android was woken for: its pair, and whom to tell. */
    var job: String? = null
    var onDone: ((Boolean) -> Unit)? = null

    init {
        channel.setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "directory" -> result.success(File(context.filesDir, "sync").apply { mkdirs() }.absolutePath)
                    "acquire" -> result.success(acquire(this))
                    "release" -> result.success(release(this))
                    "conditions" -> result.success(conditions())
                    "schedule" -> result.success(schedule(call.arguments<List<Map<String, Any>>>() ?: emptyList()))
                    "job" -> result.success(job)
                    "done" -> {
                        result.success(null)
                        onDone?.invoke(call.arguments as? Boolean ?: false)
                    }
                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                result.error("platform", e.javaClass.simpleName, null)
            }
        }
    }

    fun stop() = channel.invokeMethod("stop", null)

    fun dispose() {
        channel.setMethodCallHandler(null)
        release(this)
    }

    private fun conditions(): Map<String, Boolean> {
        val networks = context.getSystemService(ConnectivityManager::class.java)
        // The tunnel of this app says nothing about what carries it.
        @Suppress("DEPRECATION")
        val carriers = networks.allNetworks.mapNotNull { networks.getNetworkCapabilities(it) }
            .filter { it.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET) }
            .filter { !it.hasTransport(NetworkCapabilities.TRANSPORT_VPN) }
        val local = carriers.any {
            it.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) || it.hasTransport(NetworkCapabilities.TRANSPORT_ETHERNET)
        }
        val metered = networks.isActiveNetworkMetered
        val battery = context.getSystemService(BatteryManager::class.java)
        return mapOf("unmetered" to (local && !metered), "charging" to battery.isCharging)
    }

    /** Exactly [pairs] from now on. What is planned already keeps its time. */
    private fun schedule(pairs: List<Map<String, Any>>): Boolean {
        val scheduler = context.getSystemService(JobScheduler::class.java)
        val wanted = pairs.associateBy { it["id"] as String }
        val planned = scheduler.allPendingJobs.filter { it.service.className == SyncJobService::class.java.name }
        val kept = mutableSetOf<String>()
        for (job in planned) {
            val id = job.extras.getString(SyncJobService.PAIR)
            val pair = wanted[id]
            if (pair != null && job.extras.getString(SyncJobService.WISH) == wish(pair)) kept.add(id!!) else scheduler.cancel(job.id)
        }
        val used = planned.map { it.id }.toMutableSet()
        var good = true
        for ((id, pair) in wanted) {
            if (id in kept) continue
            var number = FIRST_JOB
            while (!used.add(number)) number++
            val extras = PersistableBundle().apply {
                putString(SyncJobService.PAIR, id)
                putString(SyncJobService.WISH, wish(pair))
            }
            val info = JobInfo.Builder(number, ComponentName(context, SyncJobService::class.java))
                .setExtras(extras)
                .setPeriodic((pair["minutes"] as Int) * 60_000L)
                .setRequiredNetworkType(
                    if (pair["unmetered"] == true) JobInfo.NETWORK_TYPE_UNMETERED else JobInfo.NETWORK_TYPE_ANY,
                )
                .setRequiresCharging(pair["charging"] == true)
                .setPersisted(true)
                .apply { if (Build.VERSION.SDK_INT >= 26) setRequiresBatteryNotLow(true) }
                .build()
            good = scheduler.schedule(info) == JobScheduler.RESULT_SUCCESS && good
        }
        return good
    }

    private fun wish(pair: Map<String, Any>) = "${pair["minutes"]} ${pair["unmetered"]} ${pair["charging"]}"

    companion object {
        const val CHANNEL = "dev.gatget.node/sync"
        private const val FIRST_JOB = 7100

        /** Who synchronises right now. The app and a woken run share the process. */
        private var holder: SyncBridge? = null

        @Synchronized
        private fun acquire(who: SyncBridge): Boolean {
            if (holder != null) return false
            holder = who
            return true
        }

        @Synchronized
        private fun release(who: SyncBridge) {
            if (holder === who) holder = null
        }
    }
}
