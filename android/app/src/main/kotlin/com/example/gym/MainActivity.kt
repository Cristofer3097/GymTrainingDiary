package com.example.gym

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val REST_TIMER_CHANNEL = "com.example.gym/rest_timer"
    }

    private var timerChannel: MethodChannel? = null
    private var isReceiverRegistered = false

    private val stateChangedReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent?) {
            timerChannel?.invokeMethod(
                "onStateChanged",
                RestTimerManager.getSnapshotMap(this@MainActivity)
            )
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        handleNotificationIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        handleNotificationIntent(intent)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, REST_TIMER_CHANNEL)
        timerChannel = channel

        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "scheduleAlarm" -> {
                    val endTimeMs = (call.argument<Number>("endTimeEpochMs"))?.toLong() ?: -1L
                    val durationSeconds = (call.argument<Number>("durationSeconds"))?.toInt() ?: 120
                    val showNotification = call.argument<Boolean>("showNotification") ?: false
                    val title = call.argument<String>("title") ?: "Timer finished"
                    val body = call.argument<String>("body") ?: "The timer has finished."
                    val stopActionLabel = call.argument<String>("stopActionLabel") ?: "Stop vibration"
                    val restartActionLabel = call.argument<String>("restartActionLabel") ?: "Restart"
                    if (endTimeMs > 0L) {
                        RestTimerManager.scheduleAlarm(
                            context = this,
                            endTimeEpochMs = endTimeMs,
                            durationSeconds = durationSeconds,
                            showNotification = showNotification,
                            title = title,
                            body = body,
                            stopActionLabel = stopActionLabel,
                            restartActionLabel = restartActionLabel
                        )
                    }
                    result.success(null)
                }

                "cancelAlarm" -> {
                    RestTimerManager.cancelAlarm(this)
                    result.success(null)
                }

                "completeTimerNow" -> {
                    val endTimeMs = (call.argument<Number>("endTimeEpochMs"))?.toLong() ?: -1L
                    val durationSeconds = (call.argument<Number>("durationSeconds"))?.toInt()
                    val showNotification = call.argument<Boolean>("showNotification")
                    val title = call.argument<String>("title")
                    val body = call.argument<String>("body")
                    val stopActionLabel = call.argument<String>("stopActionLabel")
                    val restartActionLabel = call.argument<String>("restartActionLabel")
                    RestTimerManager.handleTimerCompleted(
                        context = this,
                        targetEndTimeMs = endTimeMs,
                        durationSecondsOverride = durationSeconds,
                        showNotificationOverride = showNotification,
                        titleOverride = title,
                        bodyOverride = body,
                        stopLabelOverride = stopActionLabel,
                        restartLabelOverride = restartActionLabel
                    )
                    result.success(RestTimerManager.getSnapshotMap(this))
                }

                "syncDefaultDuration" -> {
                    val durationSeconds = (call.argument<Number>("durationSeconds"))?.toInt() ?: 0
                    if (durationSeconds > 0) {
                        RestTimerManager.syncDefaultDuration(this, durationSeconds)
                    }
                    result.success(null)
                }

                "stopVibration" -> {
                    RestTimerManager.stopVibration(this, dismissNotification = true)
                    result.success(null)
                }

                "getNativeState" -> {
                    result.success(RestTimerManager.getSnapshotMap(this))
                }

                else -> result.notImplemented()
            }
        }
    }

    override fun onResume() {
        super.onResume()
        if (!isReceiverRegistered) {
            val filter = IntentFilter(RestTimerManager.ACTION_STATE_CHANGED)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                registerReceiver(stateChangedReceiver, filter, Context.RECEIVER_NOT_EXPORTED)
            } else {
                @Suppress("UnspecifiedRegisterReceiverFlag")
                registerReceiver(stateChangedReceiver, filter)
            }
            isReceiverRegistered = true
        }
    }

    override fun onPause() {
        if (isReceiverRegistered) {
            unregisterReceiver(stateChangedReceiver)
            isReceiverRegistered = false
        }
        super.onPause()
    }

    private fun handleNotificationIntent(intent: Intent?) {
        if (intent?.getBooleanExtra(RestTimerManager.EXTRA_STOP_VIBRATION_ON_OPEN, false) == true) {
            intent.removeExtra(RestTimerManager.EXTRA_STOP_VIBRATION_ON_OPEN)
            RestTimerManager.stopVibration(this, dismissNotification = true)
        }
    }
}
