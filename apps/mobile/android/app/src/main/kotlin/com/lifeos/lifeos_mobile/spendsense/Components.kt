package com.lifeos.lifeos_mobile.spendsense

import com.lifeos.lifeos_mobile.MainActivity
import com.lifeos.lifeos_mobile.R

import android.annotation.SuppressLint
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.service.quicksettings.Tile
import android.service.quicksettings.TileService
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.work.CoroutineWorker
import androidx.work.ExistingWorkPolicy
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.WorkerParameters
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import java.util.concurrent.TimeUnit

/** Category button tapped on a fallback notification. */
class CategoryActionReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val hash = intent.getStringExtra("hash") ?: return
        val cat = intent.getIntExtra("categoryId", -1).takeIf { it > 0 } ?: return
        EventStore.append(context, EventStore.categoryHint(hash, cat))
        val nid = intent.getIntExtra("notificationId", 0)
        if (nid != 0) NotificationManagerCompat.from(context).cancel(nid)
    }
}

/** Quick Settings tile: opens the lightweight Quick Add screen. */
class QuickTileService : TileService() {
    override fun onStartListening() {
        super.onStartListening()
        qsTile?.apply {
            state = Tile.STATE_INACTIVE
            label = "Quick Add"
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) subtitle = "LifeOS"
            updateTile()
        }
    }

    @SuppressLint("StartActivityAndCollapseDeprecated")
    override fun onClick() {
        super.onClick()
        val intent = Intent(this, QuickAddActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        if (Build.VERSION.SDK_INT >= 34) {
            val pi = PendingIntent.getActivity(this, 7, intent, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
            startActivityAndCollapse(pi)
        } else {
            @Suppress("DEPRECATION")
            startActivityAndCollapse(intent)
        }
    }
}

/** Flutter screen started directly on the /quick-add route. */
class QuickAddActivity : FlutterActivity() {
    override fun getInitialRoute(): String = "/quick-add"
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        NativeChannels.register(this, flutterEngine)
    }

    override fun onDestroy() {
        NativeChannels.unregister(this)
        super.onDestroy()
    }
}

/**
 * WorkManager job: if captured transactions have been waiting in the native
 * queue (Flutter cannot run while the app is closed), remind the user to open
 * SpendSense so they are added to the ledger. No data leaves the device.
 */
class ReminderWorker(ctx: Context, params: WorkerParameters) : CoroutineWorker(ctx, params) {
    override suspend fun doWork(): Result {
        val count = EventStore.pendingCount(applicationContext)
        if (count == 0) return Result.success()
        if (Build.VERSION.SDK_INT >= 33 && androidx.core.content.ContextCompat.checkSelfPermission(
                applicationContext, android.Manifest.permission.POST_NOTIFICATIONS) != android.content.pm.PackageManager.PERMISSION_GRANTED) {
            return Result.success()
        }
        BannerManager.ensureChannel(applicationContext)
        val open = PendingIntent.getActivity(applicationContext, 99, BannerManager.openAppIntent(applicationContext),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
        val n = NotificationCompat.Builder(applicationContext, BannerManager.CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_stat_spendsense)
            .setContentTitle("$count transaction${if (count == 1) "" else "s"} captured")
            .setContentText("Open LifeOS to review and categorise.")
            .setContentIntent(open)
            .setAutoCancel(true)
            .build()
        NotificationManagerCompat.from(applicationContext).notify(REMINDER_ID, n)
        return Result.success()
    }

    companion object {
        const val REMINDER_ID = 4242
        const val WORK_NAME = "spendsense_pending_reminder"

        fun schedule(ctx: Context) {
            try {
                val req = OneTimeWorkRequestBuilder<ReminderWorker>().setInitialDelay(2, TimeUnit.HOURS).build()
                WorkManager.getInstance(ctx.applicationContext).enqueueUniqueWork(WORK_NAME, ExistingWorkPolicy.KEEP, req)
            } catch (_: Exception) {
                // WorkManager not initialised (e.g. in some test contexts) - non-fatal.
            }
        }

        fun cancel(ctx: Context) {
            try {
                WorkManager.getInstance(ctx.applicationContext).cancelUniqueWork(WORK_NAME)
                NotificationManagerCompat.from(ctx).cancel(REMINDER_ID)
            } catch (_: Exception) {}
        }
    }
}
