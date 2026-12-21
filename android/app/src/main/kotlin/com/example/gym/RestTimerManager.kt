package com.example.gym

import android.Manifest
import android.annotation.SuppressLint
import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.content.pm.PackageManager
import android.graphics.drawable.Icon
import android.media.AudioAttributes
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.VibrationAttributes
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager

/**
 * Native coordinator for background-reliable rest timer alarms, high-priority
 * timer completion notifications, and stoppable alarm-usage vibration.
 */
object RestTimerManager {
    private const val PREFS_NAME = "gym_rest_timer_prefs"
    private const val KEY_SCHEDULED_END_MS = "scheduled_end_ms"
    private const val KEY_LAST_HANDLED_END_MS = "last_handled_end_ms"
    private const val KEY_IS_VIBRATING = "is_vibrating"
    private const val KEY_VIBRATION_END_MS = "vibration_end_ms"
    private const val KEY_SHOW_NOTIFICATION = "show_notification"
    private const val KEY_NOTIF_TITLE = "notif_title"
    private const val KEY_NOTIF_BODY = "notif_body"
    private const val KEY_STOP_LABEL = "stop_label"
    private const val KEY_RESTART_LABEL = "restart_label"
    private const val KEY_DEFAULT_DURATION_SECONDS = "default_duration_seconds"

    private const val CHANNEL_ID = "rest_timer_finished_v2"
    private const val CHANNEL_NAME = "Timer"
    private const val NOTIFICATION_ID = 4102

    private const val ALARM_REQUEST_CODE = 4103
    private const val AUTO_STOP_REQUEST_CODE = 4104
    private const val STOP_ACTION_REQUEST_CODE = 4105
    private const val CONTENT_REQUEST_CODE = 4106
    private const val DELETE_REQUEST_CODE = 4107
    private const val RESTART_ACTION_REQUEST_CODE = 4108

    private const val DEFAULT_DURATION_SECONDS = 120
    private const val VIBRATION_DURATION_MS = 3_000L

    private val mainHandler = Handler(Looper.getMainLooper())
    private var autoStopRunnable: Runnable? = null

    const val ACTION_TIMER_EXPIRED = "com.example.gym.ACTION_REST_TIMER_EXPIRED"
    const val ACTION_STOP_VIBRATION = "com.example.gym.ACTION_STOP_REST_VIBRATION"
    const val ACTION_RESTART_TIMER = "com.example.gym.ACTION_RESTART_REST_TIMER"
    const val ACTION_AUTO_STOP_VIBRATION = "com.example.gym.ACTION_AUTO_STOP_REST_VIBRATION"
    const val ACTION_STATE_CHANGED = "com.example.gym.ACTION_REST_TIMER_STATE_CHANGED"

    const val EXTRA_END_TIME_MS = "extra_end_time_ms"
    const val EXTRA_DURATION_SECONDS = "extra_duration_seconds"
    const val EXTRA_SHOW_NOTIFICATION = "extra_show_notification"
    const val EXTRA_NOTIF_TITLE = "extra_notif_title"
    const val EXTRA_NOTIF_BODY = "extra_notif_body"
    const val EXTRA_STOP_LABEL = "extra_stop_label"
    const val EXTRA_RESTART_LABEL = "extra_restart_label"
    const val EXTRA_STOP_VIBRATION_ON_OPEN = "extra_stop_vibration_on_open"

    private fun prefs(context: Context): SharedPreferences =
        context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    @Synchronized
    fun syncDefaultDuration(context: Context, durationSeconds: Int) {
        if (durationSeconds <= 0) return
        prefs(context.applicationContext).edit()
            .putInt(KEY_DEFAULT_DURATION_SECONDS, durationSeconds)
            .commit()
    }

    @Synchronized
    fun scheduleAlarm(
        context: Context,
        endTimeEpochMs: Long,
        durationSeconds: Int,
        showNotification: Boolean,
        title: String,
        body: String,
        stopActionLabel: String,
        restartActionLabel: String
    ) {
        val appContext = context.applicationContext
        cancelPendingAlarmOnly(appContext)

        val safeDuration = durationSeconds.coerceAtLeast(1)
        prefs(appContext).edit()
            .putLong(KEY_SCHEDULED_END_MS, endTimeEpochMs)
            .putInt(KEY_DEFAULT_DURATION_SECONDS, safeDuration)
            .putBoolean(KEY_SHOW_NOTIFICATION, showNotification)
            .putString(KEY_NOTIF_TITLE, title)
            .putString(KEY_NOTIF_BODY, body)
            .putString(KEY_STOP_LABEL, stopActionLabel)
            .putString(KEY_RESTART_LABEL, restartActionLabel)
            .commit()

        val intent = Intent(appContext, RestTimerReceiver::class.java).apply {
            action = ACTION_TIMER_EXPIRED
            putExtra(EXTRA_END_TIME_MS, endTimeEpochMs)
            putExtra(EXTRA_DURATION_SECONDS, safeDuration)
            putExtra(EXTRA_SHOW_NOTIFICATION, showNotification)
            putExtra(EXTRA_NOTIF_TITLE, title)
            putExtra(EXTRA_NOTIF_BODY, body)
            putExtra(EXTRA_STOP_LABEL, stopActionLabel)
            putExtra(EXTRA_RESTART_LABEL, restartActionLabel)
        }

        val pendingIntent = PendingIntent.getBroadcast(
            appContext,
            ALARM_REQUEST_CODE,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val alarmManager = appContext.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        scheduleWakeupAlarm(alarmManager, endTimeEpochMs, pendingIntent)
    }

    @Synchronized
    fun cancelAlarm(context: Context) {
        val appContext = context.applicationContext
        cancelPendingAlarmOnly(appContext)
        prefs(appContext).edit()
            .putLong(KEY_SCHEDULED_END_MS, -1L)
            .commit()
    }

    @Synchronized
    fun handleTimerCompleted(
        context: Context,
        targetEndTimeMs: Long,
        durationSecondsOverride: Int?,
        showNotificationOverride: Boolean?,
        titleOverride: String?,
        bodyOverride: String?,
        stopLabelOverride: String?,
        restartLabelOverride: String?
    ): Boolean {
        val appContext = context.applicationContext
        val sp = prefs(appContext)
        val lastHandled = sp.getLong(KEY_LAST_HANDLED_END_MS, -1L)

        if (targetEndTimeMs > 0L && lastHandled == targetEndTimeMs) {
            return false
        }

        cancelPendingAlarmOnly(appContext)

        val resolvedDuration = (durationSecondsOverride
            ?: sp.getInt(KEY_DEFAULT_DURATION_SECONDS, DEFAULT_DURATION_SECONDS))
            .coerceAtLeast(1)
        val resolvedShowNotif = showNotificationOverride
            ?: sp.getBoolean(KEY_SHOW_NOTIFICATION, false)
        val resolvedTitle = titleOverride
            ?: sp.getString(KEY_NOTIF_TITLE, "Timer finished")
            ?: "Timer finished"
        val resolvedBody = bodyOverride
            ?: sp.getString(KEY_NOTIF_BODY, "The timer has finished.")
            ?: "The timer has finished."
        val resolvedStopLabel = stopLabelOverride
            ?: sp.getString(KEY_STOP_LABEL, "Stop vibration")
            ?: "Stop vibration"
        val resolvedRestartLabel = restartLabelOverride
            ?: sp.getString(KEY_RESTART_LABEL, "Restart")
            ?: "Restart"

        val canNotify = resolvedShowNotif && hasNotificationPermission(appContext)
        val startedVibration = startVibration(appContext)
        val vibrationEndMs =
            if (startedVibration) System.currentTimeMillis() + VIBRATION_DURATION_MS else -1L

        sp.edit()
            .putLong(KEY_LAST_HANDLED_END_MS, targetEndTimeMs)
            .putLong(KEY_SCHEDULED_END_MS, -1L)
            .putInt(KEY_DEFAULT_DURATION_SECONDS, resolvedDuration)
            .putBoolean(KEY_IS_VIBRATING, startedVibration)
            .putLong(KEY_VIBRATION_END_MS, vibrationEndMs)
            .commit()

        if (startedVibration) {
            scheduleAutoStopCallbacks(appContext, vibrationEndMs)
        }

        if (canNotify) {
            showCompletionNotification(
                appContext,
                title = resolvedTitle,
                body = resolvedBody,
                stopActionLabel = resolvedStopLabel,
                restartActionLabel = resolvedRestartLabel
            )
        }

        notifyFlutterStateChanged(appContext)
        return true
    }

    @Synchronized
    fun restartTimerFromNotification(context: Context) {
        val appContext = context.applicationContext
        val sp = prefs(appContext)
        clearVibrationState(appContext, dismissNotification = true)

        val durationSeconds =
            sp.getInt(KEY_DEFAULT_DURATION_SECONDS, DEFAULT_DURATION_SECONDS).coerceAtLeast(1)
        val showNotification = sp.getBoolean(KEY_SHOW_NOTIFICATION, true)
        val title = sp.getString(KEY_NOTIF_TITLE, "Timer finished") ?: "Timer finished"
        val body = sp.getString(KEY_NOTIF_BODY, "The timer has finished.")
            ?: "The timer has finished."
        val stopLabel = sp.getString(KEY_STOP_LABEL, "Stop vibration") ?: "Stop vibration"
        val restartLabel = sp.getString(KEY_RESTART_LABEL, "Restart") ?: "Restart"

        val newEndTimeMs = System.currentTimeMillis() + (durationSeconds * 1000L)
        scheduleAlarm(
            context = appContext,
            endTimeEpochMs = newEndTimeMs,
            durationSeconds = durationSeconds,
            showNotification = showNotification,
            title = title,
            body = body,
            stopActionLabel = stopLabel,
            restartActionLabel = restartLabel
        )
        notifyFlutterStateChanged(appContext)
    }

    @Synchronized
    fun stopVibration(context: Context, dismissNotification: Boolean = true) {
        val appContext = context.applicationContext
        clearVibrationState(appContext, dismissNotification = dismissNotification)
        notifyFlutterStateChanged(appContext)
    }

    @Synchronized
    fun handleAutoStopTimeout(context: Context) {
        val appContext = context.applicationContext
        clearVibrationState(appContext, dismissNotification = false)
        notifyFlutterStateChanged(appContext)
    }

    private fun clearVibrationState(context: Context, dismissNotification: Boolean) {
        cancelAutoStopCallbacks(context)
        getVibrator(context)?.cancel()

        prefs(context).edit()
            .putBoolean(KEY_IS_VIBRATING, false)
            .putLong(KEY_VIBRATION_END_MS, -1L)
            .commit()

        if (dismissNotification) {
            val notificationManager =
                context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            notificationManager.cancel(NOTIFICATION_ID)
        }
    }

    @Synchronized
    fun getSnapshotMap(context: Context): Map<String, Any?> {
        val appContext = context.applicationContext
        val sp = prefs(appContext)
        var isVibrating = sp.getBoolean(KEY_IS_VIBRATING, false)
        val vibrationEndMs = sp.getLong(KEY_VIBRATION_END_MS, -1L)

        if (isVibrating && vibrationEndMs > 0L && System.currentTimeMillis() >= vibrationEndMs) {
            getVibrator(appContext)?.cancel()
            cancelAutoStopCallbacks(appContext)
            sp.edit()
                .putBoolean(KEY_IS_VIBRATING, false)
                .putLong(KEY_VIBRATION_END_MS, -1L)
                .commit()
            isVibrating = false
        }

        val scheduled = sp.getLong(KEY_SCHEDULED_END_MS, -1L)
        val lastHandled = sp.getLong(KEY_LAST_HANDLED_END_MS, -1L)
        return mapOf(
            "isVibrating" to isVibrating,
            "scheduledEndTimeMs" to if (scheduled > 0L) scheduled else null,
            "lastHandledEndTimeMs" to if (lastHandled > 0L) lastHandled else null
        )
    }

    private fun scheduleWakeupAlarm(
        alarmManager: AlarmManager,
        triggerAtMillis: Long,
        pendingIntent: PendingIntent
    ) {
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                if (alarmManager.canScheduleExactAlarms()) {
                    alarmManager.setExactAndAllowWhileIdle(
                        AlarmManager.RTC_WAKEUP,
                        triggerAtMillis,
                        pendingIntent
                    )
                } else {
                    alarmManager.setAndAllowWhileIdle(
                        AlarmManager.RTC_WAKEUP,
                        triggerAtMillis,
                        pendingIntent
                    )
                }
            } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                alarmManager.setExactAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    triggerAtMillis,
                    pendingIntent
                )
            } else {
                alarmManager.setExact(
                    AlarmManager.RTC_WAKEUP,
                    triggerAtMillis,
                    pendingIntent
                )
            }
        } catch (_: SecurityException) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                alarmManager.setAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    triggerAtMillis,
                    pendingIntent
                )
            } else {
                alarmManager.set(AlarmManager.RTC_WAKEUP, triggerAtMillis, pendingIntent)
            }
        }
    }

    private fun scheduleAutoStopCallbacks(context: Context, triggerAtMillis: Long) {
        cancelAutoStopCallbacks(context)

        val runnable = Runnable {
            handleAutoStopTimeout(context)
        }
        autoStopRunnable = runnable
        val delayMs = (triggerAtMillis - System.currentTimeMillis()).coerceIn(0L, VIBRATION_DURATION_MS)
        mainHandler.postDelayed(runnable, delayMs)

        scheduleAutoStopVibration(context, triggerAtMillis)
    }

    private fun cancelAutoStopCallbacks(context: Context) {
        autoStopRunnable?.let { mainHandler.removeCallbacks(it) }
        autoStopRunnable = null
        cancelAutoStopAlarmOnly(context)
    }

    private fun scheduleAutoStopVibration(context: Context, triggerAtMillis: Long) {
        val intent = Intent(context, RestTimerReceiver::class.java).apply {
            action = ACTION_AUTO_STOP_VIBRATION
        }
        val pendingIntent = PendingIntent.getBroadcast(
            context,
            AUTO_STOP_REQUEST_CODE,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            alarmManager.setAndAllowWhileIdle(
                AlarmManager.RTC_WAKEUP,
                triggerAtMillis,
                pendingIntent
            )
        } else {
            alarmManager.set(AlarmManager.RTC_WAKEUP, triggerAtMillis, pendingIntent)
        }
    }

    private fun cancelPendingAlarmOnly(context: Context) {
        val intent = Intent(context, RestTimerReceiver::class.java).apply {
            action = ACTION_TIMER_EXPIRED
        }
        val existing = PendingIntent.getBroadcast(
            context,
            ALARM_REQUEST_CODE,
            intent,
            PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE
        )
        if (existing != null) {
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            alarmManager.cancel(existing)
            existing.cancel()
        }
    }

    private fun cancelAutoStopAlarmOnly(context: Context) {
        val intent = Intent(context, RestTimerReceiver::class.java).apply {
            action = ACTION_AUTO_STOP_VIBRATION
        }
        val existing = PendingIntent.getBroadcast(
            context,
            AUTO_STOP_REQUEST_CODE,
            intent,
            PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE
        )
        if (existing != null) {
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            alarmManager.cancel(existing)
            existing.cancel()
        }
    }

    private fun startVibration(context: Context): Boolean {
        val vibrator = getVibrator(context) ?: return false
        if (!vibrator.hasVibrator()) return false

        vibrator.cancel()

        // Total waveform duration equals strictly 3,000 ms (550+250)*3 + 600.
        val timings = longArrayOf(
            0L, 550L, 250L,
            550L, 250L,
            550L, 250L,
            600L
        )
        val repeatIndex = -1

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            val effect = VibrationEffect.createWaveform(timings, repeatIndex)
            val attrs = VibrationAttributes.Builder()
                .setUsage(VibrationAttributes.USAGE_ALARM)
                .build()
            vibrator.vibrate(effect, attrs)
        } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val effect = VibrationEffect.createWaveform(timings, repeatIndex)
            val audioAttrs = AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_ALARM)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                .build()
            @Suppress("DEPRECATION")
            vibrator.vibrate(effect, audioAttrs)
        } else {
            val audioAttrs = AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_ALARM)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                .build()
            @Suppress("DEPRECATION")
            vibrator.vibrate(timings, repeatIndex, audioAttrs)
        }

        return true
    }

    private fun getVibrator(context: Context): Vibrator? {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val vm =
                context.getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager
            vm?.defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            context.getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
        }
    }

    private fun hasNotificationPermission(context: Context): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            context.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) ==
                PackageManager.PERMISSION_GRANTED
        } else {
            true
        }
    }

    @SuppressLint("MissingPermission")
    private fun showCompletionNotification(
        context: Context,
        title: String,
        body: String,
        stopActionLabel: String,
        restartActionLabel: String
    ) {
        val notificationManager =
            context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val existing = notificationManager.getNotificationChannel(CHANNEL_ID)
            if (existing == null) {
                val channel = NotificationChannel(
                    CHANNEL_ID,
                    CHANNEL_NAME,
                    NotificationManager.IMPORTANCE_HIGH
                ).apply {
                    enableLights(true)
                    // Keep channel vibration off so Vibrator alarm waveform stays stoppable.
                    enableVibration(false)
                }
                notificationManager.createNotificationChannel(channel)
            }
        }

        val contentIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
            putExtra(EXTRA_STOP_VIBRATION_ON_OPEN, true)
        }
        val contentPendingIntent = PendingIntent.getActivity(
            context,
            CONTENT_REQUEST_CODE,
            contentIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val stopIntent = Intent(context, RestTimerReceiver::class.java).apply {
            action = ACTION_STOP_VIBRATION
        }
        val stopPendingIntent = PendingIntent.getBroadcast(
            context,
            STOP_ACTION_REQUEST_CODE,
            stopIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val deletePendingIntent = PendingIntent.getBroadcast(
            context,
            DELETE_REQUEST_CODE,
            stopIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val restartIntent = Intent(context, RestTimerReceiver::class.java).apply {
            action = ACTION_RESTART_TIMER
        }
        val restartPendingIntent = PendingIntent.getBroadcast(
            context,
            RESTART_ACTION_REQUEST_CODE,
            restartIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(context, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(context)
        }

        builder
            .setSmallIcon(R.drawable.ic_timer_notification)
            .setColor(0xFFFFC107.toInt())
            .setContentTitle(title)
            .setContentText(body)
            .setCategory(Notification.CATEGORY_ALARM)
            .setAutoCancel(true)
            .setContentIntent(contentPendingIntent)
            .setDeleteIntent(deletePendingIntent)

        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            @Suppress("DEPRECATION")
            builder.setPriority(Notification.PRIORITY_HIGH)
        }

        builder.addAction(
            buildNotificationAction(
                context = context,
                iconResId = android.R.drawable.ic_menu_close_clear_cancel,
                label = stopActionLabel,
                pendingIntent = stopPendingIntent
            )
        )
        builder.addAction(
            buildNotificationAction(
                context = context,
                iconResId = android.R.drawable.ic_menu_rotate,
                label = restartActionLabel,
                pendingIntent = restartPendingIntent
            )
        )

        notificationManager.notify(NOTIFICATION_ID, builder.build())
    }

    private fun buildNotificationAction(
        context: Context,
        iconResId: Int,
        label: String,
        pendingIntent: PendingIntent
    ): Notification.Action {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            Notification.Action.Builder(
                Icon.createWithResource(context, iconResId),
                label,
                pendingIntent
            ).build()
        } else {
            @Suppress("DEPRECATION")
            Notification.Action.Builder(
                iconResId,
                label,
                pendingIntent
            ).build()
        }
    }

    private fun notifyFlutterStateChanged(context: Context) {
        val stateIntent = Intent(ACTION_STATE_CHANGED).apply {
            setPackage(context.packageName)
        }
        context.sendBroadcast(stateIntent)
    }
}
