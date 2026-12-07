package com.example.gym

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.PowerManager

/**
 * Handles background timer expiration alarms and notification "Stop vibration" actions
 * even while the user is actively using another application.
 */
class RestTimerReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        val action = intent?.action ?: return

        val powerManager = context.getSystemService(Context.POWER_SERVICE) as PowerManager
        val wakeLock = powerManager.newWakeLock(
            PowerManager.PARTIAL_WAKE_LOCK,
            "gym:RestTimerWakeLock"
        )
        wakeLock.acquire(4_000L)

        try {
            when (action) {
                RestTimerManager.ACTION_TIMER_EXPIRED -> {
                    val endTimeMs = intent.getLongExtra(RestTimerManager.EXTRA_END_TIME_MS, -1L)
                    val hasShowExtra = intent.hasExtra(RestTimerManager.EXTRA_SHOW_NOTIFICATION)
                    val showNotifOverride = if (hasShowExtra) {
                        intent.getBooleanExtra(RestTimerManager.EXTRA_SHOW_NOTIFICATION, false)
                    } else {
                        null
                    }
                    RestTimerManager.handleTimerCompleted(
                        context = context,
                        targetEndTimeMs = endTimeMs,
                        showNotificationOverride = showNotifOverride,
                        titleOverride = intent.getStringExtra(RestTimerManager.EXTRA_NOTIF_TITLE),
                        bodyOverride = intent.getStringExtra(RestTimerManager.EXTRA_NOTIF_BODY),
                        stopLabelOverride = intent.getStringExtra(RestTimerManager.EXTRA_STOP_LABEL)
                    )
                }

                RestTimerManager.ACTION_STOP_VIBRATION -> {
                    RestTimerManager.stopVibration(context, dismissNotification = true)
                }

                RestTimerManager.ACTION_AUTO_STOP_VIBRATION -> {
                    RestTimerManager.handleAutoStopTimeout(context)
                }
            }
        } finally {
            if (wakeLock.isHeld) {
                wakeLock.release()
            }
        }
    }
}
