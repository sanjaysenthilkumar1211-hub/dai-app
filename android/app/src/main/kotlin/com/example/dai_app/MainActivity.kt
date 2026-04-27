package com.example.dai_app

import android.app.AppOpsManager
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.os.Process
import android.provider.Settings
import android.service.notification.StatusBarNotification
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    private val CHANNEL = "com.dai.app/usage"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getUsageStats" -> {
                        val hours = call.argument<Int>("hours") ?: 24
                        result.success(getUsageEvents(hours))
                    }
                    "isPermissionGranted" -> {
                        result.success(hasUsagePermission())
                    }
                    "openUsageSettings" -> {
                        startActivity(Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS))
                        result.success(null)
                    }
                    "getUnlockCount" -> {
                        result.success(getUnlockCount())
                    }
                    "getNotificationCount" -> {
                        val hours = call.argument<Int>("hours") ?: 1
                        result.success(getNotificationCount(hours))
                    }
                    "getPhantomUnlockCount" -> {
                        result.success(getPhantomUnlockCount())
                    }
                    "getDailyScreenTimeMinutes" -> {
                        result.success(getDailyScreenTimeMinutes())
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun getUsageEvents(hours: Int): List<Map<String, Any>> {
        val usm = getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
        val now = System.currentTimeMillis()
        val start = now - hours * 3600_000L
        val events = usm.queryEvents(start, now)
        val event = UsageEvents.Event()
        val result = mutableListOf<Map<String, Any>>()

        while (events.hasNextEvent()) {
            events.getNextEvent(event)
            if (event.eventType == UsageEvents.Event.MOVE_TO_FOREGROUND) {
                val pkg = event.packageName ?: continue
                result.add(mapOf(
                    "packageName" to pkg,
                    "appName" to getAppLabel(pkg),
                    "timestamp" to event.timeStamp,
                    "eventType" to event.eventType
                ))
            }
        }
        return result
    }

    private fun getAppLabel(packageName: String): String {
        return try {
            val pm = packageManager
            val info = pm.getApplicationInfo(packageName, 0)
            pm.getApplicationLabel(info).toString()
        } catch (e: Exception) {
            packageName.split(".").last()
                .replaceFirstChar { it.uppercase() }
        }
    }

    private fun getUnlockCount(): Int {
        val usm = getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
        val now = System.currentTimeMillis()
        val start = now - 3600_000L
        val events = usm.queryEvents(start, now)
        val event = UsageEvents.Event()
        var count = 0
        while (events.hasNextEvent()) {
            events.getNextEvent(event)
            // KEYGUARD_HIDDEN = 18 (API 28+)
            if (event.eventType == 18) count++
        }
        return count
    }

    /**
     * Count notifications received in the last [hours] hours.
     * Uses NOTIFICATION_SEEN (event type 10, API 28+) from UsageEvents.
     */
    private fun getNotificationCount(hours: Int): Int {
        val usm = getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
        val now = System.currentTimeMillis()
        val start = now - hours * 3600_000L
        val events = usm.queryEvents(start, now)
        val event = UsageEvents.Event()
        var count = 0
        while (events.hasNextEvent()) {
            events.getNextEvent(event)
            // NOTIFICATION_SEEN = 10 (API 28+)
            if (event.eventType == 10) count++
        }
        return count
    }

    /**
     * "Phantom unlock" = unlock with no subsequent foreground app usage
     * within 10 seconds. Counts unlocks in the last hour that had no
     * MOVE_TO_FOREGROUND within 10 s after KEYGUARD_HIDDEN.
     */
    private fun getPhantomUnlockCount(): Int {
        val usm = getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
        val now = System.currentTimeMillis()
        val start = now - 3600_000L
        val events = usm.queryEvents(start, now)
        val event = UsageEvents.Event()

        data class EventRecord(val type: Int, val time: Long)
        val allEvents = mutableListOf<EventRecord>()

        while (events.hasNextEvent()) {
            events.getNextEvent(event)
            allEvents.add(EventRecord(event.eventType, event.timeStamp))
        }

        var phantomCount = 0
        for (i in allEvents.indices) {
            val e = allEvents[i]
            // KEYGUARD_HIDDEN = 18
            if (e.type == 18) {
                val windowEnd = e.time + 10_000L
                var hadForeground = false
                for (j in (i + 1) until allEvents.size) {
                    if (allEvents[j].time > windowEnd) break
                    if (allEvents[j].type == UsageEvents.Event.MOVE_TO_FOREGROUND) {
                        hadForeground = true
                        break
                    }
                }
                if (!hadForeground) phantomCount++
            }
        }
        return phantomCount
    }

    /**
     * Total foreground screen-time today in minutes.
     * Uses UsageStats (daily bucket) for the current day.
     */
    private fun getDailyScreenTimeMinutes(): Int {
        val usm = getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
        val now = System.currentTimeMillis()
        // Start of today
        val cal = java.util.Calendar.getInstance()
        cal.set(java.util.Calendar.HOUR_OF_DAY, 0)
        cal.set(java.util.Calendar.MINUTE, 0)
        cal.set(java.util.Calendar.SECOND, 0)
        cal.set(java.util.Calendar.MILLISECOND, 0)
        val startOfDay = cal.timeInMillis

        val stats = usm.queryUsageStats(
            UsageStatsManager.INTERVAL_DAILY, startOfDay, now
        )
        var totalMs = 0L
        for (s in stats) {
            totalMs += s.totalTimeInForeground
        }
        return (totalMs / 60_000L).toInt()
    }

    private fun hasUsagePermission(): Boolean {
        val aom = getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
        val mode = aom.checkOpNoThrow(
            AppOpsManager.OPSTR_GET_USAGE_STATS,
            Process.myUid(),
            packageName
        )
        return mode == AppOpsManager.MODE_ALLOWED
    }
}
