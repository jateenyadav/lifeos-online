package com.lifeos.lifeos_mobile.spendsense

import com.lifeos.lifeos_mobile.MainActivity
import com.lifeos.lifeos_mobile.R

import android.app.Activity
import android.app.StatusBarManager
import android.content.ComponentName
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.drawable.Icon
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.provider.Settings
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

/** Platform channel between Flutter and the native capture layer. */
object NativeChannels {
    private const val METHODS = "spendsense/native"
    private const val EVENTS = "spendsense/events"
    const val REQ_SMS = 3101
    const val REQ_NOTIF = 3102
    const val REQ_ACCOUNT = 3103
    private var pendingAccount: MethodChannel.Result? = null

    private val pending = HashMap<Int, MethodChannel.Result>()
    private val io = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())
    private val sinks = HashMap<Activity, EventChannel.EventSink>()
    private var methods: MethodChannel? = null
    private val sharedImages = ArrayList<String>()

    /** Queues shared screenshot paths and pings Flutter if it is running. */
    fun addSharedImages(paths: List<String>) {
        synchronized(sharedImages) { sharedImages.addAll(paths) }
        main.post { methods?.invokeMethod("sharedImagesAvailable", null) }
    }

    private fun takeSharedImages(): List<String> = synchronized(sharedImages) {
        val out = ArrayList(sharedImages); sharedImages.clear(); out
    }

    fun register(activity: Activity, engine: FlutterEngine) {
        val messenger = engine.dartExecutor.binaryMessenger
        val channel = MethodChannel(messenger, METHODS)
        if (activity is MainActivity) methods = channel
        channel.setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "takeSharedImages" -> result.success(takeSharedImages())
                    "permissionStatus" -> result.success(status(activity))
                    "requestSmsPermission" -> requestPerms(activity, REQ_SMS,
                        arrayOf(android.Manifest.permission.RECEIVE_SMS, android.Manifest.permission.READ_SMS), result)
                    "requestPostNotifications" -> if (Build.VERSION.SDK_INT >= 33) {
                        requestPerms(activity, REQ_NOTIF, arrayOf(android.Manifest.permission.POST_NOTIFICATIONS), result)
                    } else result.success(true)
                    "openAppInfo" -> {
                        activity.startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:${activity.packageName}")))
                        result.success(null)
                    }
                    "rebindNotificationListener" -> {
                        PaymentNotificationListener.requestRebind(activity)
                        result.success(null)
                    }
                    "openNotificationListenerSettings" -> {
                        activity.startActivity(Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS))
                        result.success(null)
                    }
                    "openOverlaySettings" -> {
                        activity.startActivity(Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION, Uri.parse("package:${activity.packageName}")))
                        result.success(null)
                    }
                    "openBatterySettings" -> {
                        activity.startActivity(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))
                        result.success(null)
                    }
                    "readSmsInbox" -> {
                        val since = (call.argument<Number>("sinceMillis"))?.toLong()
                        val limit = (call.argument<Number>("limit"))?.toInt() ?: 5000
                        io.execute {
                            val list = try { readInbox(activity, since, limit) } catch (e: Exception) { null }
                            main.post { if (list == null) result.error("sms_read_failed", "Could not read SMS", null) else result.success(list) }
                        }
                    }
                    "drainEvents" -> {
                        val list = EventStore.drain(activity).map { EventStore.toMap(it) }
                        ReminderWorker.cancel(activity)
                        result.success(list)
                    }
                    "setBannerConfig" -> {
                        @Suppress("UNCHECKED_CAST")
                        val cats = (call.argument<List<Map<String, Any>>>("categories") ?: emptyList())
                            .mapNotNull { m -> (m["id"] as? Number)?.toInt()?.let { id -> id to (m["name"] as? String ?: "") } }
                        NativeConfig.setBannerConfig(activity,
                            call.argument<Boolean>("enabled") ?: true,
                            (call.argument<Number>("durationMs") ?: 8000).toLong(),
                            call.argument<Boolean>("respectDnd") ?: true,
                            call.argument<Boolean>("hideAmounts") ?: false,
                            cats)
                        result.success(null)
                    }
                    "syncMerchantCategories" -> {
                        val map = call.argument<Map<String, String>>("map") ?: emptyMap()
                        io.execute { NativeConfig.setMerchantCategories(activity, map) }
                        result.success(null)
                    }
                    "requestAddTile" -> requestAddTile(activity, result)
                    "setCaptureEnabled" -> {
                        NativeConfig.setCaptureEnabled(activity, call.argument<Boolean>("enabled") ?: true)
                        result.success(null)
                    }
                    "isPackageInstalled" -> {
                        val pkg = call.argument<String>("package") ?: ""
                        val installed = try {
                            activity.packageManager.getPackageInfo(pkg, 0); true
                        } catch (_: PackageManager.NameNotFoundException) { false }
                        result.success(installed)
                    }
                    "chooseGoogleAccount" -> {
                        // Android's own account list, including "Add account".
                        pendingAccount?.success(null)
                        pendingAccount = result
                        val intent = android.accounts.AccountManager.newChooseAccountIntent(
                            null, null, arrayOf("com.google"), null, null, null, null)
                        activity.startActivityForResult(intent, REQ_ACCOUNT)
                    }
                    "showTestBanner" -> {
                        BannerManager.resetForTests()
                        BannerManager.show(activity, QuickParser.Quick(45000, true, "Sharma Grocery", "HDFC Bank", "UPI"),
                            "test_${System.currentTimeMillis()}", "HDFC Bank")
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                result.error("native_error", e.javaClass.simpleName, null)
            }
        }
        EventChannel(messenger, EVENTS).setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
                sinks[activity] = events
                EventBus.listener = { sinks.values.forEach { it.success("events") } }
            }
            override fun onCancel(arguments: Any?) {
                sinks.remove(activity)
                if (sinks.isEmpty()) EventBus.listener = null
            }
        })
    }

    fun unregister(activity: Activity) {
        if (activity is MainActivity) methods = null
        sinks.remove(activity)
        if (sinks.isEmpty()) EventBus.listener = null
    }

    private fun status(activity: Activity): Map<String, Any> {
        fun granted(p: String) = ContextCompat.checkSelfPermission(activity, p) == PackageManager.PERMISSION_GRANTED
        val pm = activity.getSystemService(PowerManager::class.java)
        return mapOf(
            "sms" to (granted(android.Manifest.permission.RECEIVE_SMS) && granted(android.Manifest.permission.READ_SMS)),
            "notificationListener" to PaymentNotificationListener.isEnabled(activity),
            "notificationListenerConnected" to PaymentNotificationListener.connected,
            "diagnostics" to Diagnostics.snapshot(activity),
            "overlay" to BannerManager.canDrawOverlays(activity),
            "postNotifications" to (Build.VERSION.SDK_INT < 33 || granted(android.Manifest.permission.POST_NOTIFICATIONS)),
            "batteryUnrestricted" to (pm?.isIgnoringBatteryOptimizations(activity.packageName) ?: false),
            "sdkInt" to Build.VERSION.SDK_INT,
        )
    }

    private fun requestPerms(activity: Activity, code: Int, perms: Array<String>, result: MethodChannel.Result) {
        if (perms.all { ContextCompat.checkSelfPermission(activity, it) == PackageManager.PERMISSION_GRANTED }) {
            result.success(true); return
        }
        pending.remove(code)?.success(false)
        pending[code] = result
        ActivityCompat.requestPermissions(activity, perms, code)
    }

    /** Result of the Google account chooser. */
    fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != REQ_ACCOUNT) return false
        val r = pendingAccount ?: return true
        pendingAccount = null
        val name = if (resultCode == Activity.RESULT_OK)
            data?.getStringExtra(android.accounts.AccountManager.KEY_ACCOUNT_NAME) else null
        r.success(name)
        return true
    }

    fun onPermissionResult(code: Int, grantResults: IntArray) {
        val r = pending.remove(code) ?: return
        r.success(grantResults.isNotEmpty() && grantResults.all { it == PackageManager.PERMISSION_GRANTED })
    }

    /** Reads the SMS inbox; only finance-looking messages are returned to Dart. */
    private fun readInbox(activity: Activity, since: Long?, limit: Int): List<Map<String, Any>> {
        if (ContextCompat.checkSelfPermission(activity, android.Manifest.permission.READ_SMS) != PackageManager.PERMISSION_GRANTED) {
            return emptyList()
        }
        val out = ArrayList<Map<String, Any>>()
        val selection = if (since != null) "date > ?" else null
        val args = if (since != null) arrayOf(since.toString()) else null
        activity.contentResolver.query(Uri.parse("content://sms/inbox"), arrayOf("address", "body", "date"),
            selection, args, "date DESC")?.use { c ->
            val ia = c.getColumnIndex("address"); val ib = c.getColumnIndex("body"); val id = c.getColumnIndex("date")
            while (c.moveToNext() && out.size < limit) {
                val sender = c.getString(ia) ?: continue
                val body = c.getString(ib) ?: continue
                if (!QuickParser.looksFinancial(body)) continue
                out.add(mapOf("sender" to sender, "body" to body, "timestamp" to c.getLong(id), "hash" to QuickParser.smsHash(sender, body)))
            }
        }
        return out
    }

    private fun requestAddTile(activity: Activity, result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < 33) { result.success(false); return }
        val sbm = activity.getSystemService(StatusBarManager::class.java)
        if (sbm == null) { result.success(false); return }
        sbm.requestAddTileService(
            ComponentName(activity, QuickTileService::class.java),
            "LifeOS Quick Add",
            Icon.createWithResource(activity, R.drawable.ic_tile),
            activity.mainExecutor,
        ) { code ->
            result.success(code == StatusBarManager.TILE_ADD_REQUEST_RESULT_TILE_ADDED ||
                code == StatusBarManager.TILE_ADD_REQUEST_RESULT_TILE_ALREADY_ADDED)
        }
    }
}
