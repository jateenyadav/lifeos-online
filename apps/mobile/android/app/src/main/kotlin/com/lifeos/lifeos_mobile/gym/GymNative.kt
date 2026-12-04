package com.lifeos.lifeos_mobile.gym

import android.app.Activity
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import androidx.core.app.ActivityCompat
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import androidx.work.CoroutineWorker
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.ExistingWorkPolicy
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.PeriodicWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.WorkerParameters
import com.lifeos.lifeos_mobile.MainActivity
import com.lifeos.lifeos_mobile.R
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit

/**
 * Gym space native helpers on the "lifeos/gym" channel: the phone's own step
 * counter (fallback when Health Connect has no steps), the evening reminder,
 * the rest-timer buzz and "open Gym" from a notification / Health Connect.
 */
object GymNative {
    const val CHANNEL = "lifeos/gym"
    const val EXTRA_OPEN = "lifeos_open"
    private const val PERMISSION_CODE = 7301
    private const val PREFS = "lifeos_gym"
    private var pendingResult: MethodChannel.Result? = null
    private var pendingOpen: String? = null

    fun register(activity: Activity, engine: FlutterEngine) {
        MethodChannel(engine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "phoneSteps" -> Thread {
                    val steps = StepCounter.read(activity.applicationContext)
                    Handler(Looper.getMainLooper()).post { result.success(steps) }
                }.start()
                "hasStepSensor" -> result.success(StepCounter.hasSensor(activity))
                "hasActivityPermission" -> result.success(hasActivityPermission(activity))
                "requestActivityPermission" -> {
                    if (Build.VERSION.SDK_INT < 29 || hasActivityPermission(activity)) {
                        result.success(true)
                    } else {
                        pendingResult?.success(false)
                        pendingResult = result
                        ActivityCompat.requestPermissions(
                            activity, arrayOf(android.Manifest.permission.ACTIVITY_RECOGNITION), PERMISSION_CODE)
                    }
                }
                "setReminder" -> {
                    val on = call.argument<Boolean>("enabled") ?: false
                    val hour = call.argument<Int>("hour") ?: 19
                    val minute = call.argument<Int>("minute") ?: 0
                    prefs(activity).edit()
                        .putBoolean("reminder_on", on).putInt("reminder_hour", hour).putInt("reminder_minute", minute)
                        .putString("reminder_title", call.argument<String>("title") ?: "Gym")
                        .putString("reminder_text", call.argument<String>("text") ?: "Clothes on. Ten minutes.")
                        .apply()
                    GymReminderWorker.schedule(activity.applicationContext)
                    StepSampleWorker.schedule(activity.applicationContext)
                    result.success(true)
                }
                "markDone" -> {
                    prefs(activity).edit().putString("done_date", call.argument<String>("date")).apply()
                    result.success(true)
                }
                "vibrate" -> {
                    vibrate(activity, (call.argument<Int>("ms") ?: 400).toLong())
                    result.success(true)
                }
                "takeOpen" -> {
                    result.success(pendingOpen)
                    pendingOpen = null
                }
                else -> result.notImplemented()
            }
        }
    }

    /** Asks Flutter to open a space next time it checks (see "takeOpen"). */
    fun requestOpen(value: String) {
        pendingOpen = value
    }

    /** MainActivity forwards its intents: Gym reminder tap or Health Connect's privacy link. */
    fun takeIntent(intent: Intent?) {
        intent ?: return
        intent.getStringExtra(EXTRA_OPEN)?.let { pendingOpen = it; return }
        if (intent.action == "androidx.health.ACTION_SHOW_PERMISSIONS_RATIONALE" ||
            intent.action == "android.intent.action.VIEW_PERMISSION_USAGE") {
            pendingOpen = "gym_health"
        }
    }

    fun onPermissionResult(code: Int, grantResults: IntArray): Boolean {
        if (code != PERMISSION_CODE) return false
        pendingResult?.success(grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED)
        pendingResult = null
        return true
    }

    fun prefs(ctx: Context) = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    fun hasActivityPermission(ctx: Context) = Build.VERSION.SDK_INT < 29 ||
        ContextCompat.checkSelfPermission(ctx, android.Manifest.permission.ACTIVITY_RECOGNITION) == PackageManager.PERMISSION_GRANTED

    fun today(): String = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())

    private fun vibrate(ctx: Context, ms: Long) {
        try {
            val v = if (Build.VERSION.SDK_INT >= 31) {
                (ctx.getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager).defaultVibrator
            } else {
                @Suppress("DEPRECATION") ctx.getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
            }
            v.vibrate(VibrationEffect.createWaveform(longArrayOf(0, ms, 150, ms), -1))
        } catch (_: Exception) {}
    }
}

/**
 * TYPE_STEP_COUNTER counts since boot. Steps today = reading − baseline;
 * the baseline is the last reading from an earlier day (else the first
 * reading today), and it is moved after a reboot so today's count is kept.
 */
object StepCounter {
    fun hasSensor(ctx: Context): Boolean =
        (ctx.getSystemService(Context.SENSOR_SERVICE) as SensorManager).getDefaultSensor(Sensor.TYPE_STEP_COUNTER) != null

    /** Steps since midnight, or null (no sensor / no permission / no reading). */
    fun read(ctx: Context): Int? {
        if (!GymNative.hasActivityPermission(ctx)) return null
        val value = sample(ctx) ?: return null
        return record(ctx, value)
    }

    private fun sample(ctx: Context): Float? {
        val sm = ctx.getSystemService(Context.SENSOR_SERVICE) as SensorManager
        val sensor = sm.getDefaultSensor(Sensor.TYPE_STEP_COUNTER) ?: return null
        val latch = CountDownLatch(1)
        var value: Float? = null
        val listener = object : SensorEventListener {
            override fun onSensorChanged(e: SensorEvent) {
                value = e.values.firstOrNull(); latch.countDown()
            }
            override fun onAccuracyChanged(s: Sensor?, a: Int) {}
        }
        return try {
            sm.registerListener(listener, sensor, SensorManager.SENSOR_DELAY_NORMAL, Handler(Looper.getMainLooper()))
            latch.await(4, TimeUnit.SECONDS)
            value
        } catch (_: Exception) {
            null
        } finally {
            sm.unregisterListener(listener)
        }
    }

    @Synchronized
    fun record(ctx: Context, value: Float, day: String = GymNative.today()): Int {
        val p = GymNative.prefs(ctx)
        var baseDate = p.getString("steps_base_date", null)
        var base = p.getFloat("steps_base", value)
        val lastDate = p.getString("steps_last_date", null)
        val last = p.getFloat("steps_last", value)
        if (baseDate != day) {
            base = if (lastDate != null && lastDate != day && value >= last) last else value
            baseDate = day
        } else if (value < last) {
            // Rebooted: the counter restarted. Keep today's steps so far.
            base = value - (last - base)
        }
        p.edit().putString("steps_base_date", baseDate).putFloat("steps_base", base)
            .putString("steps_last_date", day).putFloat("steps_last", value).apply()
        return (value - base).toInt().coerceAtLeast(0)
    }
}

/** Samples the step counter every hour so the midnight baseline stays close. */
class StepSampleWorker(ctx: Context, params: WorkerParameters) : CoroutineWorker(ctx, params) {
    override suspend fun doWork(): Result {
        StepCounter.read(applicationContext)
        return Result.success()
    }

    companion object {
        fun schedule(ctx: Context) {
            try {
                val req = PeriodicWorkRequestBuilder<StepSampleWorker>(1, TimeUnit.HOURS).build()
                WorkManager.getInstance(ctx).enqueueUniquePeriodicWork("lifeos_gym_steps", ExistingPeriodicWorkPolicy.KEEP, req)
            } catch (_: Exception) {}
        }
    }
}

/** Evening reminder at the chosen time, only if no session or tick today. */
class GymReminderWorker(ctx: Context, params: WorkerParameters) : CoroutineWorker(ctx, params) {
    override suspend fun doWork(): Result {
        val ctx = applicationContext
        val p = GymNative.prefs(ctx)
        if (p.getBoolean("reminder_on", false) && p.getString("done_date", null) != GymNative.today()) {
            post(ctx, p.getString("reminder_title", "Gym") ?: "Gym", p.getString("reminder_text", "Clothes on. Ten minutes.") ?: "")
        }
        schedule(ctx)
        return Result.success()
    }

    companion object {
        private const val WORK = "lifeos_gym_reminder"
        private const val CHANNEL_ID = "lifeos_gym"
        private const val NOTIFICATION_ID = 7302

        fun schedule(ctx: Context) {
            try {
                val p = GymNative.prefs(ctx)
                val wm = WorkManager.getInstance(ctx)
                if (!p.getBoolean("reminder_on", false)) {
                    wm.cancelUniqueWork(WORK); return
                }
                val now = Calendar.getInstance()
                val next = Calendar.getInstance().apply {
                    set(Calendar.HOUR_OF_DAY, p.getInt("reminder_hour", 19))
                    set(Calendar.MINUTE, p.getInt("reminder_minute", 0))
                    set(Calendar.SECOND, 0); set(Calendar.MILLISECOND, 0)
                    if (!after(now)) add(Calendar.DAY_OF_MONTH, 1)
                }
                val req = OneTimeWorkRequestBuilder<GymReminderWorker>()
                    .setInitialDelay(next.timeInMillis - now.timeInMillis, TimeUnit.MILLISECONDS).build()
                wm.enqueueUniqueWork(WORK, ExistingWorkPolicy.REPLACE, req)
            } catch (_: Exception) {}
        }

        fun post(ctx: Context, title: String, text: String) {
            if (Build.VERSION.SDK_INT >= 33 && ContextCompat.checkSelfPermission(
                    ctx, android.Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) return
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val nm = ctx.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
                if (nm.getNotificationChannel(CHANNEL_ID) == null) {
                    nm.createNotificationChannel(NotificationChannel(CHANNEL_ID, "Gym reminders", NotificationManager.IMPORTANCE_DEFAULT).apply {
                        description = "One evening nudge on days without a session"
                    })
                }
            }
            val open = Intent(ctx, MainActivity::class.java)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
                .putExtra(GymNative.EXTRA_OPEN, "gym")
            val pi = PendingIntent.getActivity(ctx, NOTIFICATION_ID, open, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
            val n = NotificationCompat.Builder(ctx, CHANNEL_ID)
                .setSmallIcon(R.drawable.ic_stat_gym)
                .setContentTitle(title)
                .setContentText(text)
                .setContentIntent(pi)
                .setAutoCancel(true)
                .build()
            NotificationManagerCompat.from(ctx).notify(NOTIFICATION_ID, n)
        }
    }
}
