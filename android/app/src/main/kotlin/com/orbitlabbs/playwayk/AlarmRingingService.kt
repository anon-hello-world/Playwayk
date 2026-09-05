package com.orbitlabbs.playwayk

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import androidx.core.app.NotificationCompat
import androidx.core.app.ServiceCompat
import androidx.core.content.ContextCompat
import org.json.JSONArray
import org.json.JSONObject
import java.time.ZonedDateTime
import java.util.Locale

internal object AlarmIntents {
    const val ACTION_START = "com.orbitlabbs.playwayk.action.START_ALARM"
    const val ACTION_STOP = "com.orbitlabbs.playwayk.action.STOP_ALARM"
    const val ACTION_CANCEL = "com.orbitlabbs.playwayk.action.CANCEL_ALARM"
    const val ACTION_OPEN = "com.orbitlabbs.playwayk.action.OPEN_ALARM"

    const val EXTRA_ALARM_ID = "alarmId"
    const val EXTRA_NOTIFICATION_ID = "notificationId"
    const val EXTRA_TRIGGER_AT = "triggerAtMillis"
    const val EXTRA_LABEL = "label"
    const val EXTRA_TIME_LABEL = "timeLabel"
    const val EXTRA_SOUND = "sound"
    const val EXTRA_VOLUME_RAMP = "volumeRamp"
    const val EXTRA_VIBRATE = "vibrate"
    const val EXTRA_REPEAT_DAYS = "repeatDays"
    const val EXTRA_HOUR = "hour"
    const val EXTRA_MINUTE = "minute"
}

internal data class NativeAlarmSpec(
    val alarmId: String,
    val notificationId: Int,
    val triggerAtMillis: Long,
    val label: String,
    val timeLabel: String,
    val sound: String,
    val volumeRamp: Boolean,
    val vibrate: Boolean,
    val repeatDays: List<Int>,
    val hour: Int,
    val minute: Int,
) {
    fun putInto(intent: Intent): Intent = intent.apply {
        putExtra(AlarmIntents.EXTRA_ALARM_ID, alarmId)
        putExtra(AlarmIntents.EXTRA_NOTIFICATION_ID, notificationId)
        putExtra(AlarmIntents.EXTRA_TRIGGER_AT, triggerAtMillis)
        putExtra(AlarmIntents.EXTRA_LABEL, label)
        putExtra(AlarmIntents.EXTRA_TIME_LABEL, timeLabel)
        putExtra(AlarmIntents.EXTRA_SOUND, sound)
        putExtra(AlarmIntents.EXTRA_VOLUME_RAMP, volumeRamp)
        putExtra(AlarmIntents.EXTRA_VIBRATE, vibrate)
        putIntegerArrayListExtra(
            AlarmIntents.EXTRA_REPEAT_DAYS,
            ArrayList(repeatDays),
        )
        putExtra(AlarmIntents.EXTRA_HOUR, hour)
        putExtra(AlarmIntents.EXTRA_MINUTE, minute)
    }

    fun toJson(): String = JSONObject().apply {
        put(AlarmIntents.EXTRA_ALARM_ID, alarmId)
        put(AlarmIntents.EXTRA_NOTIFICATION_ID, notificationId)
        put(AlarmIntents.EXTRA_TRIGGER_AT, triggerAtMillis)
        put(AlarmIntents.EXTRA_LABEL, label)
        put(AlarmIntents.EXTRA_TIME_LABEL, timeLabel)
        put(AlarmIntents.EXTRA_SOUND, sound)
        put(AlarmIntents.EXTRA_VOLUME_RAMP, volumeRamp)
        put(AlarmIntents.EXTRA_VIBRATE, vibrate)
        put(AlarmIntents.EXTRA_REPEAT_DAYS, JSONArray(repeatDays))
        put(AlarmIntents.EXTRA_HOUR, hour)
        put(AlarmIntents.EXTRA_MINUTE, minute)
    }.toString()

    companion object {
        fun fromIntent(intent: Intent): NativeAlarmSpec? {
            val alarmId = intent.getStringExtra(AlarmIntents.EXTRA_ALARM_ID)
                ?.takeIf { it.isNotBlank() } ?: return null
            return NativeAlarmSpec(
                alarmId = alarmId,
                notificationId = intent.getIntExtra(
                    AlarmIntents.EXTRA_NOTIFICATION_ID,
                    alarmId.hashCode() and Int.MAX_VALUE,
                ),
                triggerAtMillis = intent.getLongExtra(
                    AlarmIntents.EXTRA_TRIGGER_AT,
                    System.currentTimeMillis(),
                ),
                label = intent.getStringExtra(AlarmIntents.EXTRA_LABEL)
                    ?.takeIf { it.isNotBlank() } ?: "Playwayk alarm",
                timeLabel = intent.getStringExtra(AlarmIntents.EXTRA_TIME_LABEL)
                    ?.takeIf { it.isNotBlank() } ?: "Alarm",
                sound = intent.getStringExtra(AlarmIntents.EXTRA_SOUND) ?: "Default",
                volumeRamp = intent.getBooleanExtra(
                    AlarmIntents.EXTRA_VOLUME_RAMP,
                    true,
                ),
                vibrate = intent.getBooleanExtra(AlarmIntents.EXTRA_VIBRATE, true),
                repeatDays = intent.getIntegerArrayListExtra(
                    AlarmIntents.EXTRA_REPEAT_DAYS,
                )?.toList() ?: emptyList(),
                hour = intent.getIntExtra(AlarmIntents.EXTRA_HOUR, 7),
                minute = intent.getIntExtra(AlarmIntents.EXTRA_MINUTE, 0),
            )
        }

        fun fromJson(value: String): NativeAlarmSpec? = runCatching {
            val json = JSONObject(value)
            val repeatJson = json.optJSONArray(AlarmIntents.EXTRA_REPEAT_DAYS)
                ?: JSONArray()
            NativeAlarmSpec(
                alarmId = json.getString(AlarmIntents.EXTRA_ALARM_ID),
                notificationId = json.getInt(AlarmIntents.EXTRA_NOTIFICATION_ID),
                triggerAtMillis = json.getLong(AlarmIntents.EXTRA_TRIGGER_AT),
                label = json.optString(AlarmIntents.EXTRA_LABEL, "Playwayk alarm"),
                timeLabel = json.optString(AlarmIntents.EXTRA_TIME_LABEL, "Alarm"),
                sound = json.optString(AlarmIntents.EXTRA_SOUND, "Default"),
                volumeRamp = json.optBoolean(AlarmIntents.EXTRA_VOLUME_RAMP, true),
                vibrate = json.optBoolean(AlarmIntents.EXTRA_VIBRATE, true),
                repeatDays = List(repeatJson.length()) { repeatJson.getInt(it) },
                hour = json.optInt(AlarmIntents.EXTRA_HOUR, 7),
                minute = json.optInt(AlarmIntents.EXTRA_MINUTE, 0),
            )
        }.getOrNull()
    }
}

internal object NativeAlarmScheduler {
    private const val SCHEDULE_PREFS = "playwayk_native_alarm_schedules"
    private const val STOP_PREFS = "playwayk_native_alarm_stops"
    private const val STOPPED_IDS = "stopped_alarm_ids"

    fun schedule(context: Context, spec: NativeAlarmSpec) {
        schedulePendingIntent(context, spec)
        schedulePreferences(context).edit().putString(spec.alarmId, spec.toJson()).apply()
    }

    fun cancel(context: Context, alarmId: String, notificationId: Int) {
        val alarmManager = context.getSystemService(AlarmManager::class.java)
        alarmManager.cancel(alarmPendingIntent(context, alarmId, notificationId))
        schedulePreferences(context).edit().remove(alarmId).apply()
        AlarmRingingService.stop(context, alarmId)
    }

    fun cancelAll(context: Context, exceptAlarmId: String?) {
        val stored = schedulePreferences(context).all.values
            .filterIsInstance<String>()
            .mapNotNull(NativeAlarmSpec::fromJson)
        val alarmManager = context.getSystemService(AlarmManager::class.java)
        for (spec in stored) {
            if (spec.alarmId == exceptAlarmId) continue
            alarmManager.cancel(alarmPendingIntent(context, spec.alarmId, spec.notificationId))
            schedulePreferences(context).edit().remove(spec.alarmId).apply()
        }
        if (exceptAlarmId == null) AlarmRingingService.stop(context, null)
    }

    fun alarmFired(context: Context, spec: NativeAlarmSpec) {
        if (spec.repeatDays.isEmpty()) {
            schedulePreferences(context).edit().remove(spec.alarmId).apply()
        } else {
            schedule(context, nextRepeatSpec(spec))
        }
    }

    fun restore(context: Context) {
        val now = System.currentTimeMillis()
        val stored = schedulePreferences(context).all.values
            .filterIsInstance<String>()
            .mapNotNull(NativeAlarmSpec::fromJson)
        for (spec in stored) {
            when {
                spec.triggerAtMillis > now -> schedulePendingIntent(context, spec)
                spec.repeatDays.isNotEmpty() -> {
                    schedule(context, nextRepeatSpec(spec))
                }
                else -> schedulePreferences(context).edit().remove(spec.alarmId).apply()
            }
        }
    }

    fun scheduledAlarmIds(context: Context): List<String> {
        // Re-register future alarms in case the app was force-stopped or the
        // process was recreated, then report the schedules Flutter must keep.
        restore(context)
        return schedulePreferences(context).all.values
            .filterIsInstance<String>()
            .mapNotNull(NativeAlarmSpec::fromJson)
            .map(NativeAlarmSpec::alarmId)
            .distinct()
    }

    fun recordStopped(context: Context, alarmId: String) {
        val prefs = context.getSharedPreferences(STOP_PREFS, Context.MODE_PRIVATE)
        val stopped = prefs.getStringSet(STOPPED_IDS, emptySet()).orEmpty().toMutableSet()
        stopped.add(alarmId)
        prefs.edit().putStringSet(STOPPED_IDS, stopped).apply()
    }

    fun clearStopped(context: Context, alarmId: String) {
        val prefs = context.getSharedPreferences(STOP_PREFS, Context.MODE_PRIVATE)
        val stopped = prefs.getStringSet(STOPPED_IDS, emptySet()).orEmpty().toMutableSet()
        if (stopped.remove(alarmId)) {
            prefs.edit().putStringSet(STOPPED_IDS, stopped).apply()
        }
    }

    fun takeStopped(context: Context): List<String> {
        val prefs = context.getSharedPreferences(STOP_PREFS, Context.MODE_PRIVATE)
        val stopped = prefs.getStringSet(STOPPED_IDS, emptySet()).orEmpty().toList()
        prefs.edit().remove(STOPPED_IDS).apply()
        return stopped
    }

    private fun schedulePendingIntent(context: Context, spec: NativeAlarmSpec) {
        val alarmManager = context.getSystemService(AlarmManager::class.java)
        val operation = alarmPendingIntent(context, spec.alarmId, spec.notificationId, spec)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            if (
                Build.VERSION.SDK_INT < Build.VERSION_CODES.S ||
                alarmManager.canScheduleExactAlarms()
            ) {
                alarmManager.setExactAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    spec.triggerAtMillis,
                    operation,
                )
            } else {
                alarmManager.setAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    spec.triggerAtMillis,
                    operation,
                )
            }
        } else {
            alarmManager.setExact(AlarmManager.RTC_WAKEUP, spec.triggerAtMillis, operation)
        }
    }

    private fun alarmPendingIntent(
        context: Context,
        alarmId: String,
        notificationId: Int,
        spec: NativeAlarmSpec? = null,
    ): PendingIntent {
        val intent = Intent(context, AlarmRingingReceiver::class.java).apply {
            action = AlarmIntents.ACTION_START
            putExtra(AlarmIntents.EXTRA_ALARM_ID, alarmId)
            spec?.putInto(this)
        }
        return PendingIntent.getBroadcast(
            context,
            notificationId,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    private fun nextRepeatMillis(spec: NativeAlarmSpec): Long {
        val now = ZonedDateTime.now()
        for (offset in 0..7) {
            val date = now.toLocalDate().plusDays(offset.toLong())
            if (!spec.repeatDays.contains(date.dayOfWeek.value)) continue
            val candidate = date.atTime(spec.hour, spec.minute).atZone(now.zone)
            if (candidate.isAfter(now.plusSeconds(1))) return candidate.toInstant().toEpochMilli()
        }
        return now.plusDays(1).withHour(spec.hour).withMinute(spec.minute)
            .withSecond(0).withNano(0).toInstant().toEpochMilli()
    }

    private fun nextRepeatSpec(spec: NativeAlarmSpec): NativeAlarmSpec {
        val hour12 = when (val value = spec.hour % 12) {
            0 -> 12
            else -> value
        }
        val timeLabel = String.format(
            Locale.US,
            "%d:%02d %s",
            hour12,
            spec.minute,
            if (spec.hour < 12) "AM" else "PM",
        )
        return spec.copy(
            triggerAtMillis = nextRepeatMillis(spec),
            timeLabel = timeLabel,
        )
    }

    private fun schedulePreferences(context: Context) =
        context.getSharedPreferences(SCHEDULE_PREFS, Context.MODE_PRIVATE)
}

class AlarmRingingReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val spec = NativeAlarmSpec.fromIntent(intent) ?: return
        NativeAlarmScheduler.alarmFired(context, spec)
        AlarmRingingService.start(context, spec)
    }
}

class AlarmBootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (
            intent.action == Intent.ACTION_BOOT_COMPLETED ||
            intent.action == Intent.ACTION_MY_PACKAGE_REPLACED
        ) {
            NativeAlarmScheduler.restore(context)
        }
    }
}

class AlarmRingingService : Service() {
    private val mainHandler = Handler(Looper.getMainLooper())
    private var mediaPlayer: MediaPlayer? = null
    private var vibrator: Vibrator? = null
    private var wakeLock: PowerManager.WakeLock? = null
    private var audioFocusRequest: AudioFocusRequest? = null
    private var currentSpec: NativeAlarmSpec? = null
    private var rampStep = 0

    private val volumeRamp = object : Runnable {
        override fun run() {
            val player = mediaPlayer ?: return
            rampStep += 1
            val volume = (0.1f + (0.9f * (rampStep / 30f))).coerceAtMost(1f)
            player.setVolume(volume, volume)
            if (rampStep < 30) mainHandler.postDelayed(this, 1_000L)
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            AlarmIntents.ACTION_STOP -> stopFromNotification(
                intent.getStringExtra(AlarmIntents.EXTRA_ALARM_ID),
            )
            AlarmIntents.ACTION_CANCEL -> cancelRinging(
                intent.getStringExtra(AlarmIntents.EXTRA_ALARM_ID),
            )
            AlarmIntents.ACTION_START -> NativeAlarmSpec.fromIntent(intent)?.let(::startRinging)
        }
        return START_NOT_STICKY
    }

    private fun startRinging(spec: NativeAlarmSpec) {
        createNotificationChannel()
        if (currentSpec?.alarmId == spec.alarmId && mediaPlayer != null) {
            activeAlarmId = spec.alarmId
            promoteToForeground(spec)
            return
        }

        releaseRingingResources(removeNotification = true)
        currentSpec = spec
        activeAlarmId = spec.alarmId
        promoteToForeground(spec)
        acquireWakeLock()
        requestAudioFocus()
        startMediaPlayer(spec)
        if (spec.vibrate) startVibration()
    }

    private fun promoteToForeground(spec: NativeAlarmSpec) {
        val notification = buildNotification(spec)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            ServiceCompat.startForeground(
                this,
                spec.notificationId,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_SYSTEM_EXEMPTED,
            )
        } else {
            startForeground(spec.notificationId, notification)
        }
    }

    private fun startMediaPlayer(spec: NativeAlarmSpec) {
        val alarmUri = resolveAlarmUri(spec.sound)
        val initialVolume = if (spec.volumeRamp) 0.1f else 1f
        mediaPlayer = MediaPlayer().apply {
            setAudioAttributes(ALARM_AUDIO_ATTRIBUTES)
            setWakeMode(applicationContext, PowerManager.PARTIAL_WAKE_LOCK)
            setDataSource(applicationContext, alarmUri)
            isLooping = true
            setVolume(initialVolume, initialVolume)
            prepare()
            start()
        }
        if (spec.volumeRamp) {
            rampStep = 0
            mainHandler.postDelayed(volumeRamp, 1_000L)
        }
    }

    private fun resolveAlarmUri(sound: String): Uri {
        val rawName = sound.lowercase()
            .replace(Regex("[^a-z0-9_]"), "_")
            .replace(Regex("_+"), "_")
        if (rawName.isNotBlank() && rawName != "default") {
            val resourceId = resources.getIdentifier(rawName, "raw", packageName)
            if (resourceId != 0) {
                return Uri.parse("android.resource://$packageName/$resourceId")
            }
        }
        return RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
            ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
    }

    private fun startVibration() {
        vibrator = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            getSystemService(VibratorManager::class.java).defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
        }
        val pattern = longArrayOf(0L, 1_000L, 500L)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            vibrator?.vibrate(VibrationEffect.createWaveform(pattern, 0))
        } else {
            @Suppress("DEPRECATION")
            vibrator?.vibrate(pattern, 0)
        }
    }

    private fun acquireWakeLock() {
        val powerManager = getSystemService(PowerManager::class.java)
        wakeLock = powerManager.newWakeLock(
            PowerManager.PARTIAL_WAKE_LOCK,
            "$packageName:alarm_ringing",
        ).apply { acquire(60 * 60 * 1_000L) }
    }

    private fun requestAudioFocus() {
        val audioManager = getSystemService(AudioManager::class.java)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            audioFocusRequest = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT)
                .setAudioAttributes(ALARM_AUDIO_ATTRIBUTES)
                .setOnAudioFocusChangeListener { }
                .build()
            audioManager.requestAudioFocus(audioFocusRequest!!)
        } else {
            @Suppress("DEPRECATION")
            audioManager.requestAudioFocus(
                null,
                AudioManager.STREAM_ALARM,
                AudioManager.AUDIOFOCUS_GAIN_TRANSIENT,
            )
        }
    }

    private fun stopFromNotification(alarmId: String?) {
        val active = currentSpec ?: return
        if (alarmId != active.alarmId) return

        NativeAlarmScheduler.recordStopped(this, active.alarmId)
        MainActivity.notifyAlarmStopped(active.alarmId) { delivered ->
            if (delivered) NativeAlarmScheduler.clearStopped(this, active.alarmId)
        }
        releaseRingingResources(removeNotification = true)
        stopSelf()
    }

    private fun cancelRinging(alarmId: String?) {
        val active = currentSpec ?: run {
            stopSelf()
            return
        }
        if (alarmId != null && alarmId != active.alarmId) return
        releaseRingingResources(removeNotification = true)
        stopSelf()
    }

    private fun releaseRingingResources(removeNotification: Boolean) {
        mainHandler.removeCallbacks(volumeRamp)
        vibrator?.cancel()
        vibrator = null
        mediaPlayer?.let { player ->
            runCatching { if (player.isPlaying) player.stop() }
            player.release()
        }
        mediaPlayer = null
        wakeLock?.let { lock -> if (lock.isHeld) lock.release() }
        wakeLock = null
        abandonAudioFocus()

        if (removeNotification) {
            currentSpec?.let { spec ->
                getSystemService(NotificationManager::class.java)
                    .cancel(spec.notificationId)
            }
        }
        currentSpec = null
        activeAlarmId = null
        stopForeground(STOP_FOREGROUND_REMOVE)
    }

    private fun abandonAudioFocus() {
        val audioManager = getSystemService(AudioManager::class.java)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            audioFocusRequest?.let(audioManager::abandonAudioFocusRequest)
        } else {
            @Suppress("DEPRECATION")
            audioManager.abandonAudioFocus(null)
        }
        audioFocusRequest = null
    }

    private fun buildNotification(spec: NativeAlarmSpec): Notification {
        val openIntent = spec.putInto(Intent(this, MainActivity::class.java)).apply {
            action = AlarmIntents.ACTION_OPEN
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                Intent.FLAG_ACTIVITY_SINGLE_TOP or
                Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val contentIntent = PendingIntent.getActivity(
            this,
            spec.notificationId xor OPEN_REQUEST_SALT,
            openIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(spec.timeLabel)
            .setContentText(spec.label)
            .setSubText("Playwayk alarm")
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setOngoing(true)
            .setAutoCancel(false)
            .setOnlyAlertOnce(true)
            .setContentIntent(contentIntent)
            .setFullScreenIntent(contentIntent, true)
            // Notification actions only open the protected ringing flow.
            // Audio stops exclusively after Snooze in-app or game completion.
            .addAction(R.mipmap.ic_launcher, "SNOOZE", contentIntent)
            .addAction(R.mipmap.ic_launcher, "STOP", contentIntent)
            .build()
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = getSystemService(NotificationManager::class.java)
        if (manager.getNotificationChannel(CHANNEL_ID) != null) return
        val channel = NotificationChannel(
            CHANNEL_ID,
            CHANNEL_NAME,
            NotificationManager.IMPORTANCE_HIGH,
        ).apply {
            description = "Active Playwayk alarms"
            lockscreenVisibility = Notification.VISIBILITY_PUBLIC
            setSound(null, null)
            enableVibration(false)
            setShowBadge(false)
        }
        manager.createNotificationChannel(channel)
    }

    override fun onDestroy() {
        releaseRingingResources(removeNotification = true)
        super.onDestroy()
    }

    companion object {
        const val CHANNEL_ID = "playwayk_ringing_v3"
        const val CHANNEL_NAME = "Ringing alarms"
        private const val OPEN_REQUEST_SALT = 0x2152411
        @Volatile
        private var activeAlarmId: String? = null
        private val ALARM_AUDIO_ATTRIBUTES = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_ALARM)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()

        internal fun isActivelyRinging(alarmId: String): Boolean =
            activeAlarmId == alarmId

        internal fun start(context: Context, spec: NativeAlarmSpec) {
            val intent = spec.putInto(Intent(context, AlarmRingingService::class.java)).apply {
                action = AlarmIntents.ACTION_START
            }
            ContextCompat.startForegroundService(context, intent)
        }

        internal fun stop(context: Context, alarmId: String?) {
            val intent = Intent(context, AlarmRingingService::class.java).apply {
                action = AlarmIntents.ACTION_CANCEL
                alarmId?.let { putExtra(AlarmIntents.EXTRA_ALARM_ID, it) }
            }
            context.startService(intent)
        }
    }
}
