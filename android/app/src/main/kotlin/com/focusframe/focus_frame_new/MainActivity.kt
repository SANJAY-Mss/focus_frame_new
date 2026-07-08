package com.focusframe.focus_frame_new

import android.app.AppOpsManager
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.Calendar

class MainActivity : FlutterActivity() {
    private val USAGE_CHANNEL = "com.focusframe/usage"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, USAGE_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "checkPermission" -> {
                    result.success(hasUsageStatsPermission())
                }
                "getUsage" -> {
                    val startTimestamp = call.argument<Long>("start") ?: 0L
                    val endTimestamp = call.argument<Long>("end") ?: System.currentTimeMillis()
                    
                    try {
                        val usageList = getRequestedUsageStats(startTimestamp, endTimestamp)
                        result.success(usageList)
                    } catch (e: Exception) {
                        result.error("UNAVAILABLE", "Usage stats not available.", null)
                    }
                }
                "openUsageSettings" -> {
                    val intent = android.content.Intent(android.provider.Settings.ACTION_USAGE_ACCESS_SETTINGS)
                    intent.addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK)
                    startActivity(intent)
                    result.success(true)
                }
                "openAccessibilitySettings" -> {
                    val intent = Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS)
                    intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    startActivity(intent)
                    result.success(true)
                }
                "checkOverlayPermission" -> {
                    result.success(Settings.canDrawOverlays(this))
                }
                "openOverlaySettings" -> {
                    val intent = Intent(
                        Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                        Uri.parse("package:$packageName")
                    )
                    intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    startActivity(intent)
                    result.success(true)
                }
                "bringToForeground" -> {
                    val intent = Intent(this, MainActivity::class.java).apply {
                        flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_REORDER_TO_FRONT
                    }
                    startActivity(intent)
                    result.success(true)
                }
                "getPendingIntervention" -> {
                    val prefs = getSharedPreferences("FlutterSharedPreferences", MODE_PRIVATE)
                    val app = prefs.getString("flutter.pendingInterventionApp", null)
                    val mins = prefs.getInt("flutter.pendingInterventionMinutes", 0)
                    if (app != null) {
                        result.success(mapOf("app" to app, "minutes" to mins))
                    } else {
                        result.success(null)
                    }
                }
                "clearPendingIntervention" -> {
                    getSharedPreferences("FlutterSharedPreferences", MODE_PRIVATE)
                        .edit()
                        .remove("flutter.pendingInterventionApp")
                        .remove("flutter.pendingInterventionMinutes")
                        .apply()
                    result.success(true)
                }
                "startLiveTracking" -> {
                    val targetPkg = call.argument<String>("packageName") ?: ""
                    val limitSec = call.argument<Int>("limitSeconds")?.toLong() ?: 0L
                    val startMs = System.currentTimeMillis()
                    val intent = Intent(this, LiveTrackingService::class.java).apply {
                        putExtra(LiveTrackingService.EXTRA_TARGET_PKG, targetPkg)
                        putExtra(LiveTrackingService.EXTRA_LIMIT_SEC, limitSec)
                        putExtra(LiveTrackingService.EXTRA_START_MS, startMs)
                    }
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        startForegroundService(intent)
                    } else {
                        startService(intent)
                    }
                    result.success(true)
                }
                "stopLiveTracking" -> {
                    stopService(Intent(this, LiveTrackingService::class.java))
                    result.success(true)
                }
                else -> {
                    result.notImplemented()
                }
            }
        }
    }

    private fun hasUsageStatsPermission(): Boolean {
        val appOps = getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
        val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            appOps.unsafeCheckOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS,
                android.os.Process.myUid(), packageName
            )
        } else {
            appOps.checkOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS,
                android.os.Process.myUid(), packageName
            )
        }
        return mode == AppOpsManager.MODE_ALLOWED
    }

    private fun getRequestedUsageStats(start: Long, end: Long): List<Map<String, Any>> {
        val usageStatsManager = getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
        val stats = usageStatsManager.queryUsageStats(UsageStatsManager.INTERVAL_DAILY, start, end)

        val events = usageStatsManager.queryEvents(start, end)
        val event = android.app.usage.UsageEvents.Event()
        val launchCounts = mutableMapOf<String, Int>()

        while (events.hasNextEvent()) {
            events.getNextEvent(event)
            if (event.eventType == android.app.usage.UsageEvents.Event.ACTIVITY_RESUMED) {
                val pkg = event.packageName
                launchCounts[pkg] = launchCounts.getOrDefault(pkg, 0) + 1
            }
        }

        val pm = packageManager
        val resultList = mutableListOf<Map<String, Any>>()

        for (usageStats in stats) {
            if (usageStats.totalTimeInForeground > 0) {
                // Try to get app name
                var appName = usageStats.packageName
                try {
                    val appInfo = pm.getApplicationInfo(usageStats.packageName, 0)
                    appName = pm.getApplicationLabel(appInfo).toString()
                } catch (e: PackageManager.NameNotFoundException) {
                    // Ignore and use package name
                }
                
                val launches = launchCounts[usageStats.packageName] ?: 0

                resultList.add(
                    mapOf(
                        "packageName" to usageStats.packageName,
                        "appName" to appName,
                        "totalTimeInForeground" to usageStats.totalTimeInForeground,
                        "launches" to launches
                    )
                )
            }
        }
        
        // Aggregate if duplicate packageNames appear in daily interval
        val aggregated = resultList.groupBy { it["packageName"] as String }.map { entry ->
            val totalTime = entry.value.sumOf { (it["totalTimeInForeground"] as Number).toLong() }
            val totalLaunches = entry.value.sumOf { (it["launches"] as Number).toInt() }
            val appName = entry.value.first()["appName"] as String
            mapOf(
                "packageName" to entry.key,
                "appName" to appName,
                "totalTimeInForeground" to totalTime,
                "launches" to totalLaunches
            )
        }

        return aggregated
    }
}
