package com.focusframe.focus_frame_new

import android.accessibilityservice.AccessibilityService
import android.accessibilityservice.AccessibilityServiceInfo
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.PixelFormat
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.view.Gravity
import android.view.WindowManager
import android.view.accessibility.AccessibilityEvent
import android.widget.TextView
import java.util.Calendar

class AppBlockAccessibilityService : AccessibilityService() {

    private var overlayView: TextView? = null
    private var windowManager: WindowManager? = null
    private val handler = Handler(Looper.getMainLooper())
    private var lastOverlayPkg: String? = null

    // Per-app last intervention timestamps (for 3-minute cooldown in Normal mode)
    private val lastInterventionTime = mutableMapOf<String, Long>()
    // Reset daily hard-blocked notification tracking
    private val notifiedApps = mutableSetOf<String>()
    private var notifiedAppsDay: Int = -1

    companion object {
        const val NOTIF_CHANNEL = "focus_block"
        const val NOTIF_ID = 3001
    }

    override fun onServiceConnected() {
        super.onServiceConnected()
        val info = AccessibilityServiceInfo().apply {
            eventTypes = (
                AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED or
                AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED or
                AccessibilityEvent.TYPE_VIEW_TEXT_CHANGED
            )
            feedbackType    = AccessibilityServiceInfo.FEEDBACK_GENERIC
            notificationTimeout = 100
        }
        serviceInfo = info
        windowManager = getSystemService(WINDOW_SERVICE) as WindowManager
        createNotifChannel()
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event == null) return
        val pkg = event.packageName?.toString() ?: return
        if (pkg == "com.focusframe.focus_frame_new") {
            // User came back to our app — remove any intervention overlay
            removeOverlay()
            lastOverlayPkg = null
            return
        }

        val prefs = getSharedPreferences("FlutterSharedPreferences", MODE_PRIVATE)

        // Reset daily notification set if day changed
        val today = Calendar.getInstance().get(Calendar.DAY_OF_YEAR)
        if (today != notifiedAppsDay) { notifiedApps.clear(); notifiedAppsDay = today }

        val isAggressive = prefs.getBoolean("flutter.isAggressiveMode", false)
        val isWithinSchedule = isWithinSchedule(prefs)

        // ── WINDOW STATE CHANGED ───────────────────────────────────────────────
        if (event.eventType == AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED && isWithinSchedule) {

            // 1. Hard-blocked apps (manually blocked until midnight via the Limits screen)
            val hardBlocked = prefs.getString("flutter.blockedApps", "") ?: ""
            if (hardBlocked.isNotEmpty() && hardBlocked.split(",").contains(pkg)) {
                if (isAggressive) {
                    removeOverlay(); goHome(); return
                } else {
                    // Normal mode: launch Focus Frame with a task every 3 minutes
                    val now = System.currentTimeMillis()
                    val lastTime = lastInterventionTime["hard_$pkg"] ?: 0L
                    if ((now - lastTime) / 60_000L >= 3) {
                        lastInterventionTime["hard_$pkg"] = now
                        prefs.edit()
                            .putString("flutter.pendingInterventionApp", pkg)
                            .putInt("flutter.pendingInterventionMinutes", 0)
                            .apply()
                        startActivity(Intent(applicationContext, MainActivity::class.java).apply {
                            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_REORDER_TO_FRONT
                        })
                    }
                    return
                }
            }

            // 2. Daily-limit enforcement — check app's actual usage via UsageStatsManager
            val appLimits = parseAppLimits(prefs)
            if (appLimits.containsKey(pkg)) {
                val limitMin = appLimits[pkg] ?: return
                val usageMin = getTodayUsageMinutes(pkg)
                if (usageMin >= limitMin) {
                    if (isAggressive) {
                        removeOverlay(); goHome(); return
                    } else {
                        // Normal mode: every 3 minutes, trigger a mandatory AI task
                        val now = System.currentTimeMillis()
                        val lastTime = lastInterventionTime[pkg] ?: 0L
                        val elapsedMin = (now - lastTime) / 60_000L
                        if (elapsedMin >= 3) {
                            lastInterventionTime[pkg] = now
                            // Store pending intervention for Flutter to pick up
                            prefs.edit()
                                .putString("flutter.pendingInterventionApp", pkg)
                                .putInt("flutter.pendingInterventionMinutes", usageMin.toInt())
                                .apply()
                            // Bring Focus Frame to foreground
                            val intent = Intent(applicationContext, MainActivity::class.java).apply {
                                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_REORDER_TO_FRONT
                            }
                            startActivity(intent)
                        }
                        return
                    }
                } else {
                    // Under limit — nothing to do
                    removeOverlay()
                }
            } else {
                // App not tracked — nothing to do
                removeOverlay()
            }
        }

        // ── URL INTERCEPT (browser address bar) ───────────────────────────────
        if ((event.eventType == AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED ||
             event.eventType == AccessibilityEvent.TYPE_VIEW_TEXT_CHANGED) &&
             isAggressive && isWithinSchedule &&
             event.className?.toString() == "android.widget.EditText") {

            val text = event.text.joinToString(" ")
            val blockedUrls = (prefs.getString("flutter.blockedUrls", "") ?: "")
                .split(",").filter { it.isNotEmpty() }
            for (url in blockedUrls) {
                if (text.contains(url, ignoreCase = true)) {
                    removeOverlay(); goHome(); return
                }
            }
        }
    }

    // ─────────────────────────────────────────────────────────────────────────
    //  HELPERS
    // ─────────────────────────────────────────────────────────────────────────

    private fun parseAppLimits(prefs: SharedPreferences): Map<String, Long> {
        val raw = prefs.getString("flutter.appLimits", "") ?: ""
        if (raw.isEmpty()) return emptyMap()
        return raw.split(",")
            .filter { it.contains(":") }
            .associate { entry ->
                val parts = entry.split(":")
                parts[0].trim() to (parts.getOrNull(1)?.trim()?.toLongOrNull() ?: 0L)
            }
    }

    private fun getTodayUsageMinutes(packageName: String): Long {
        val usm = getSystemService(Context.USAGE_STATS_SERVICE) as? UsageStatsManager ?: return 0L
        val cal = Calendar.getInstance().apply {
            set(Calendar.HOUR_OF_DAY, 0); set(Calendar.MINUTE, 0); set(Calendar.SECOND, 0)
        }
        val stats = usm.queryUsageStats(
            UsageStatsManager.INTERVAL_DAILY,
            cal.timeInMillis,
            System.currentTimeMillis()
        )
        val appStat = stats?.firstOrNull { it.packageName == packageName } ?: return 0L
        return appStat.totalTimeInForeground / 60_000L
    }

    private fun isWithinSchedule(prefs: SharedPreferences): Boolean {
        val startHour = prefs.getLong("flutter.scheduleStartHour", 0L).toInt()
        val endHour   = prefs.getLong("flutter.scheduleEndHour", 24L).toInt()
        val cur       = Calendar.getInstance().get(Calendar.HOUR_OF_DAY)
        return when {
            startHour < endHour -> cur in startHour..endHour
            startHour > endHour -> cur >= startHour || cur <= endHour
            else -> true
        }
    }

    private fun goHome() {
        startActivity(Intent(Intent.ACTION_MAIN).apply {
            addCategory(Intent.CATEGORY_HOME)
            flags = Intent.FLAG_ACTIVITY_NEW_TASK
        })
    }

    private fun showInterventionOverlay(pkg: String, text: String) {
        if (!Settings.canDrawOverlays(this)) return
        if (lastOverlayPkg == pkg && overlayView != null) {
            overlayView?.text = text; return
        }
        removeOverlay()
        lastOverlayPkg = pkg

        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.WRAP_CONTENT,
            WindowManager.LayoutParams.TYPE_ACCESSIBILITY_OVERLAY,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                    WindowManager.LayoutParams.FLAG_NOT_TOUCH_MODAL,
            PixelFormat.TRANSLUCENT
        ).apply { gravity = Gravity.TOP; y = 0 }

        overlayView = TextView(this).apply {
            this.text = text
            textSize  = 15f
            gravity   = Gravity.CENTER
            setTextColor(android.graphics.Color.WHITE)
            setBackgroundColor(android.graphics.Color.parseColor("#E6000000"))
            setPadding(48, 36, 48, 36)
        }
        try { windowManager?.addView(overlayView, params) } catch (_: Exception) { overlayView = null }
    }

    private fun removeOverlay() {
        overlayView?.let {
            try { windowManager?.removeView(it) } catch (_: Exception) {}
            overlayView = null
        }
    }

    private fun createNotifChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val ch = NotificationChannel(NOTIF_CHANNEL, "Focus Frame Alerts",
                NotificationManager.IMPORTANCE_HIGH)
            getSystemService(NotificationManager::class.java).createNotificationChannel(ch)
        }
    }

    override fun onInterrupt() { removeOverlay() }

    override fun onDestroy() { removeOverlay(); super.onDestroy() }
}
