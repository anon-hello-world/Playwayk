package com.orbitlabbs.playwayk

import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.provider.Settings
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val ALARM_AUDIO_CHANNEL = "com.orbitlabbs.playwayk/alarm_audio"
        private var alarmChannel: MethodChannel? = null

        internal fun notifyAlarmStopped(
            alarmId: String,
            callback: (Boolean) -> Unit,
        ) {
            Handler(Looper.getMainLooper()).post {
                val channel = alarmChannel
                if (channel == null) {
                    callback(false)
                    return@post
                }
                channel.invokeMethod(
                    "alarmStopped",
                    mapOf(AlarmIntents.EXTRA_ALARM_ID to alarmId),
                    object : MethodChannel.Result {
                        override fun success(result: Any?) = callback(true)
                        override fun error(
                            errorCode: String,
                            errorMessage: String?,
                            errorDetails: Any?,
                        ) = callback(false)

                        override fun notImplemented() = callback(false)
                    },
                )
            }
        }
    }

    private var pendingAlarmId: String? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        captureAlarmIntent(intent, notifyFlutter = false)
        super.onCreate(savedInstanceState)

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
        } else {
            @Suppress("DEPRECATION")
            window.addFlags(
                WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                    WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON,
            )
        }
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        captureAlarmIntent(intent, notifyFlutter = true)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val channel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            ALARM_AUDIO_CHANNEL,
        )
        alarmChannel = channel
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "scheduleAlarm" -> runCatching {
                    NativeAlarmScheduler.schedule(this, alarmSpecFrom(call))
                }.fold(
                    onSuccess = { result.success(null) },
                    onFailure = { error ->
                        result.error("ALARM_SCHEDULE_FAILED", error.message, null)
                    },
                )
                "cancelAlarm" -> {
                    val alarmId = call.argument<String>(AlarmIntents.EXTRA_ALARM_ID)
                    val notificationId = call.argument<Int>(
                        AlarmIntents.EXTRA_NOTIFICATION_ID,
                    )
                    if (alarmId == null || notificationId == null) {
                        result.error("INVALID_ALARM", "Missing alarm ID or notification ID", null)
                    } else {
                        NativeAlarmScheduler.cancel(this, alarmId, notificationId)
                        result.success(null)
                    }
                }
                "cancelAllAlarms" -> {
                    NativeAlarmScheduler.cancelAll(
                        this,
                        call.argument<String>("exceptAlarmId"),
                    )
                    result.success(null)
                }
                "startAlarm" -> runCatching {
                    AlarmRingingService.start(this, alarmSpecFrom(call))
                }.fold(
                    onSuccess = { result.success(null) },
                    onFailure = { error ->
                        result.error("ALARM_AUDIO_START_FAILED", error.message, null)
                    },
                )
                "stopAlarm" -> {
                    AlarmRingingService.stop(
                        this,
                        call.argument<String>(AlarmIntents.EXTRA_ALARM_ID),
                    )
                    result.success(null)
                }
                "takePendingAlarmId" -> {
                    val alarmId = pendingAlarmId?.takeIf(
                        AlarmRingingService::isActivelyRinging,
                    )
                    pendingAlarmId = null
                    result.success(alarmId)
                }
                "takeStoppedAlarmIds" -> {
                    result.success(NativeAlarmScheduler.takeStopped(this))
                }
                "getScheduledAlarmIds" -> {
                    result.success(NativeAlarmScheduler.scheduledAlarmIds(this))
                }
                "getAlarmPermissionStatus" -> result.success(alarmPermissionStatus())
                "openBatteryOptimizationSettings" -> {
                    startActivity(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))
                    result.success(null)
                }
                "openAlarmNotificationSettings" -> {
                    val channelId = call.argument<String>("channelId")
                    val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        Intent(Settings.ACTION_CHANNEL_NOTIFICATION_SETTINGS).apply {
                            putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                            putExtra(Settings.EXTRA_CHANNEL_ID, channelId)
                        }
                    } else {
                        Intent(
                            Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                            Uri.parse("package:$packageName"),
                        )
                    }
                    startActivity(intent)
                    result.success(null)
                }
                "openExactAlarmSettings" -> {
                    val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                        Intent(
                            Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM,
                            Uri.parse("package:$packageName"),
                        )
                    } else {
                        appDetailsIntent()
                    }
                    startActivity(intent)
                    result.success(null)
                }
                "openFullScreenIntentSettings" -> {
                    val intent =
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                            Intent(
                                Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT,
                                Uri.parse("package:$packageName"),
                            )
                        } else {
                            appDetailsIntent()
                        }
                    startActivity(intent)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun alarmSpecFrom(call: io.flutter.plugin.common.MethodCall): NativeAlarmSpec {
        val alarmId = requireNotNull(call.argument<String>(AlarmIntents.EXTRA_ALARM_ID))
        return NativeAlarmSpec(
            alarmId = alarmId,
            notificationId = requireNotNull(
                call.argument<Int>(AlarmIntents.EXTRA_NOTIFICATION_ID),
            ),
            triggerAtMillis = call.argument<Long>(AlarmIntents.EXTRA_TRIGGER_AT)
                ?: System.currentTimeMillis(),
            label = call.argument<String>(AlarmIntents.EXTRA_LABEL)
                ?.takeIf { it.isNotBlank() } ?: "Playwayk alarm",
            timeLabel = call.argument<String>(AlarmIntents.EXTRA_TIME_LABEL)
                ?.takeIf { it.isNotBlank() } ?: "Alarm",
            sound = call.argument<String>(AlarmIntents.EXTRA_SOUND) ?: "Default",
            volumeRamp = call.argument<Boolean>(AlarmIntents.EXTRA_VOLUME_RAMP) ?: true,
            vibrate = call.argument<Boolean>(AlarmIntents.EXTRA_VIBRATE) ?: true,
            repeatDays = call.argument<List<Int>>(AlarmIntents.EXTRA_REPEAT_DAYS)
                ?: emptyList(),
            hour = call.argument<Int>(AlarmIntents.EXTRA_HOUR) ?: 7,
            minute = call.argument<Int>(AlarmIntents.EXTRA_MINUTE) ?: 0,
        )
    }

    private fun captureAlarmIntent(intent: Intent?, notifyFlutter: Boolean) {
        if (intent?.action != AlarmIntents.ACTION_OPEN) return
        val alarmId = intent.getStringExtra(AlarmIntents.EXTRA_ALARM_ID)
            ?.takeIf { it.isNotBlank() } ?: return
        if (!AlarmRingingService.isActivelyRinging(alarmId)) {
            pendingAlarmId = null
            return
        }
        pendingAlarmId = alarmId
        if (!notifyFlutter) return
        alarmChannel?.invokeMethod(
            "alarmNotificationTapped",
            mapOf(AlarmIntents.EXTRA_ALARM_ID to alarmId),
        )
    }

    private fun alarmPermissionStatus(): Map<String, Boolean> {
        val notificationManager =
            getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val fullScreenIntentAllowed =
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                notificationManager.canUseFullScreenIntent()
            } else {
                true
            }
        val batteryOptimizationDisabled =
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                val powerManager = getSystemService(Context.POWER_SERVICE) as PowerManager
                powerManager.isIgnoringBatteryOptimizations(packageName)
            } else {
                true
            }
        return mapOf(
            "fullScreenIntentAllowed" to fullScreenIntentAllowed,
            "batteryOptimizationDisabled" to batteryOptimizationDisabled,
        )
    }

    private fun appDetailsIntent() = Intent(
        Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
        Uri.parse("package:$packageName"),
    )

    override fun onDestroy() {
        if (alarmChannel != null) alarmChannel = null
        super.onDestroy()
    }
}
