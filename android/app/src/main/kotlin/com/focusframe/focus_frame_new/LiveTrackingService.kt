package com.focusframe.focus_frame_new

import android.app.*
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.Color
import android.graphics.PixelFormat
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.provider.Settings
import android.view.Gravity
import android.view.WindowManager
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.TextView

class LiveTrackingService : Service() {

    private var windowManager: WindowManager? = null
    private var overlayView: FrameLayout? = null
    private var overlayLabel: TextView? = null
    private val handler = Handler(Looper.getMainLooper())
    private var pollingRunnable: Runnable? = null

    companion object {
        const val CHANNEL_ID = "focus_live_tracking"
        const val NOTIF_ID   = 2001
        const val EXTRA_TARGET_PKG = "targetPkg"
        const val EXTRA_LIMIT_SEC  = "limitSec"
        const val EXTRA_START_MS   = "startMs"

        /** Mode: just watch background activity and enforce daily limits */
        const val MODE_GUARDIAN = "guardian"
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        windowManager = getSystemService(WINDOW_SERVICE) as WindowManager
        createNotificationChannel()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val targetPkg = intent?.getStringExtra(EXTRA_TARGET_PKG) ?: ""
        val limitSec  = intent?.getLongExtra(EXTRA_LIMIT_SEC, 0L) ?: 0L
        val startMs   = intent?.getLongExtra(EXTRA_START_MS, System.currentTimeMillis()) ?: System.currentTimeMillis()

        startForeground(NOTIF_ID, buildNotification("Focus Frame is protecting your focus…"))

        when {
            targetPkg == "__focus_guard__" -> beginFocusGuard(limitSec, startMs)
            targetPkg == MODE_GUARDIAN     -> beginGuardianMode()
            targetPkg.isNotEmpty() && limitSec > 0 -> beginSpecificAppTracking(targetPkg, limitSec, startMs)
            else -> {
                stopSelf()
                return START_NOT_STICKY
            }
        }
        return START_STICKY
    }

    // ─────────────────────────────────────────────
    //  MODE 1: FOCUS SESSION GUARD
    //  Show overlay on ANY non-FocusFrame app
    // ─────────────────────────────────────────────
    private fun beginFocusGuard(limitSec: Long, startMs: Long) {
        val usm = getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
        pollingRunnable?.let { handler.removeCallbacks(it) }

        pollingRunnable = object : Runnable {
            override fun run() {
                val prefs = getSharedPreferences("FlutterSharedPreferences", MODE_PRIVATE)
                val active = prefs.getString("flutter.liveTargetApp", null)
                if (active.isNullOrEmpty()) { cleanupAndStop(); return }

                val elapsedSec = (System.currentTimeMillis() - startMs) / 1000L
                val remainSec  = limitSec - elapsedSec

                if (remainSec <= 0) {
                    removeOverlay()
                    prefs.edit().remove("flutter.liveTargetApp").apply()
                    goHome(); cleanupAndStop(); return
                }

                val currentApp = getForegroundApp(usm)
                val ourPkg     = "com.focusframe.focus_frame_new"
                val mins = remainSec / 60; val secs = remainSec % 60
                // Re-read mode on every tick so toggling takes effect immediately
                val isAggressive = prefs.getBoolean("flutter.isAggressiveMode", false)

                if (currentApp != null && currentApp != ourPkg) {
                    if (isAggressive) {
                        // Aggressive: forcibly evict the user back to home screen
                        removeOverlay()
                        goHome()
                        updateNotification("🔴 Blocked! Stay focused — %02d:%02d left".format(mins, secs))
                    } else {
                        // Normal: gentle overlay reminder
                        showOrUpdateOverlay("🎯 Focus Session Active\nGet back to work! %02d:%02d left".format(mins, secs))
                        updateNotification("⚠️ Distraction detected! %02d:%02d remaining".format(mins, secs))
                    }
                } else {
                    removeOverlay()
                    updateNotification("✅ Focusing — %02d:%02d remaining".format(mins, secs))
                }
                handler.postDelayed(this, 1_000)
            }
        }
        handler.post(pollingRunnable!!)
    }

    // ─────────────────────────────────────────────
    //  MODE 2: SPECIFIC APP LIVE-TRACKER
    //  Count down while ONE specific app is open
    // ─────────────────────────────────────────────
    private fun beginSpecificAppTracking(targetPkg: String, limitSec: Long, startMs: Long) {
        val usm = getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
        pollingRunnable?.let { handler.removeCallbacks(it) }

        pollingRunnable = object : Runnable {
            override fun run() {
                val prefs  = getSharedPreferences("FlutterSharedPreferences", MODE_PRIVATE)
                val active = prefs.getString("flutter.liveTargetApp", null)
                if (active.isNullOrEmpty()) { cleanupAndStop(); return }

                val elapsedSec = (System.currentTimeMillis() - startMs) / 1000L
                val remainSec  = limitSec - elapsedSec

                if (remainSec <= 0) {
                    removeOverlay()
                    prefs.edit().remove("flutter.liveTargetApp").apply()
                    goHome(); cleanupAndStop(); return
                }

                val currentApp = getForegroundApp(usm)
                val mins = remainSec / 60; val secs = remainSec % 60
                val label = "🔴 %02d:%02d left on this app".format(mins, secs)

                if (currentApp == targetPkg) {
                    showOrUpdateOverlay(label)
                    updateNotification(label)
                } else {
                    removeOverlay()
                    updateNotification("⏸ Paused • %02d:%02d left".format(mins, secs))
                }
                handler.postDelayed(this, 1_000)
            }
        }
        handler.post(pollingRunnable!!)
    }

    // ─────────────────────────────────────────────
    //  MODE 3: GUARDIAN MODE (always-on enforcement)
    //  Checks ALL blocked apps with daily limits.
    //  Kicks user home if they open an over-limit app.
    //  Also relays pending normal-mode interventions.
    // ─────────────────────────────────────────────
    private fun beginGuardianMode() {
        val usm = getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
        pollingRunnable?.let { handler.removeCallbacks(it) }
        var lastKickedPkg: String? = null

        pollingRunnable = object : Runnable {
            override fun run() {
                val prefs       = getSharedPreferences("FlutterSharedPreferences", MODE_PRIVATE)
                val guardianOn  = prefs.getBoolean("flutter.guardianMode", false)
                if (!guardianOn) { cleanupAndStop(); return }

                val isAggressive   = prefs.getBoolean("flutter.isAggressiveMode", false)
                val blockedAppsStr = prefs.getString("flutter.blockedApps", "") ?: ""
                val currentApp     = getForegroundApp(usm)

                if (currentApp != null && blockedAppsStr.isNotEmpty()) {
                    val blocked = blockedAppsStr.split(",").filter { it.isNotEmpty() }
                    if (blocked.contains(currentApp) && currentApp != lastKickedPkg) {
                        if (isAggressive) {
                            lastKickedPkg = currentApp
                            removeOverlay()
                            goHome()
                        } else {
                            // Normal mode: show a gentle overlay reminder
                            showOrUpdateOverlay("⏰ You've hit your limit!\nReturn to Focus Frame for your task.")
                        }
                    } else if (!blocked.contains(currentApp)) {
                        lastKickedPkg = null
                        removeOverlay()
                    }
                }

                updateNotification("🛡 Focus Frame is protecting your screen time.")
                handler.postDelayed(this, 2_000) // check every 2s in guardian mode
            }
        }
        handler.post(pollingRunnable!!)
    }

    // ─────────────────────────────────────────────
    //  HELPERS
    // ─────────────────────────────────────────────

    private fun goHome() {
        val home = Intent(Intent.ACTION_MAIN).apply {
            addCategory(Intent.CATEGORY_HOME)
            flags = Intent.FLAG_ACTIVITY_NEW_TASK
        }
        startActivity(home)
    }

    /** Uses UsageEvents to find the most recently resumed app. */
    private fun getForegroundApp(usm: UsageStatsManager): String? {
        val now = System.currentTimeMillis()
        val events = usm.queryEvents(now - 5_000, now)
        val ev = UsageEvents.Event()
        var last: String? = null
        while (events.hasNextEvent()) {
            events.getNextEvent(ev)
            if (ev.eventType == UsageEvents.Event.ACTIVITY_RESUMED) last = ev.packageName
        }
        return last
    }

    private fun showOrUpdateOverlay(text: String) {
        if (!Settings.canDrawOverlays(this)) return

        if (overlayView == null) {
            val params = WindowManager.LayoutParams(
                WindowManager.LayoutParams.MATCH_PARENT,
                WindowManager.LayoutParams.WRAP_CONTENT,
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O)
                    WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
                else
                    @Suppress("DEPRECATION") WindowManager.LayoutParams.TYPE_PHONE,
                WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                        WindowManager.LayoutParams.FLAG_NOT_TOUCH_MODAL or
                        WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON,
                PixelFormat.TRANSLUCENT
            )
            params.gravity = Gravity.TOP
            params.y = 0

            val layout = FrameLayout(this)
            layout.setBackgroundColor(Color.parseColor("#E6000000"))

            val tv = TextView(this).apply {
                setTextColor(Color.WHITE)
                textSize = 15f
                gravity  = Gravity.CENTER
                setPadding(48, 36, 48, 36)
            }
            layout.addView(tv)
            overlayView  = layout
            overlayLabel = tv

            try {
                windowManager?.addView(overlayView, params)
            } catch (e: Exception) {
                overlayView = null; overlayLabel = null; return
            }
        }
        overlayLabel?.text = text
    }

    private fun removeOverlay() {
        overlayView?.let {
            try { windowManager?.removeView(it) } catch (_: Exception) {}
            overlayView  = null
            overlayLabel = null
        }
    }

    private fun cleanupAndStop() {
        pollingRunnable?.let { handler.removeCallbacks(it) }
        pollingRunnable = null
        removeOverlay()
        stopForeground(STOP_FOREGROUND_REMOVE)
        stopSelf()
    }

    override fun onDestroy() { cleanupAndStop(); super.onDestroy() }

    // ─────────────────────────────────────────────
    //  NOTIFICATION
    // ─────────────────────────────────────────────

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val ch = NotificationChannel(
                CHANNEL_ID, "Live App Tracking",
                NotificationManager.IMPORTANCE_LOW
            ).apply { setShowBadge(false) }
            getSystemService(NotificationManager::class.java).createNotificationChannel(ch)
        }
    }

    private fun buildNotification(text: String): Notification {
        val pi = PendingIntent.getActivity(
            this, 0, Intent(this, MainActivity::class.java),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        )
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
                .setContentTitle("Focus Frame")
                .setContentText(text)
                .setSmallIcon(android.R.drawable.ic_media_play)
                .setContentIntent(pi)
                .setOngoing(true)
                .build()
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
                .setContentTitle("Focus Frame")
                .setContentText(text)
                .setSmallIcon(android.R.drawable.ic_media_play)
                .setContentIntent(pi)
                .setOngoing(true)
                .build()
        }
    }

    private fun updateNotification(text: String) {
        getSystemService(NotificationManager::class.java).notify(NOTIF_ID, buildNotification(text))
    }
}
