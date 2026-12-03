package com.lifeos.lifeos_mobile.spendsense

import com.lifeos.lifeos_mobile.MainActivity
import com.lifeos.lifeos_mobile.R

import android.app.Notification
import android.content.ComponentName
import android.content.Context
import android.content.pm.PackageManager
import android.provider.Settings
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import android.os.Build
import android.util.Log
import androidx.core.content.ContextCompat

/**
 * Reads notifications from payment and bank apps to capture transactions in
 * real time (including UPI apps that may not trigger a bank SMS).
 *
 * Android only binds this service after the user grants "Notification
 * access" in system settings. It is not called while the app is
 * force-stopped. Only allow-listed packages are inspected; everything else
 * is ignored immediately and nothing is logged.
 */
class PaymentNotificationListener : NotificationListenerService() {

    override fun onListenerConnected() {
        super.onListenerConnected()
        connected = true
        Diagnostics.mark(applicationContext, "listener_connected_at")
        Log.i(TAG, "listener connected")
    }

    override fun onListenerDisconnected() {
        super.onListenerDisconnected()
        connected = false
        Log.i(TAG, "listener disconnected, asking Android to rebind")
        // Some phones unbind listeners after app updates / memory pressure.
        requestRebind(applicationContext)
    }

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        sbn ?: return
        if (!NativeConfig.captureEnabled(applicationContext)) return
        try {
            handle(applicationContext, sbn.packageName, sbn.notification, sbn.postTime)
        } catch (e: Exception) {
            // Never crash the listener on malformed notifications. No content is logged.
            Log.w(TAG, "notification from ${sbn.packageName} failed: ${e.javaClass.simpleName}")
        }
    }

    companion object {
        private const val TAG = "SpendSense"

        /** True while Android has this listener bound in the current process. */
        @Volatile var connected = false

        /** Asks Android to (re)bind the listener if access is granted. Safe to call often. */
        fun requestRebind(ctx: Context) {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.N || !isEnabled(ctx)) return
            try {
                NotificationListenerService.requestRebind(ComponentName(ctx, PaymentNotificationListener::class.java))
            } catch (_: Exception) {}
        }

        /** Known payment / bank / card / wallet apps (always checked). */
        val PAYMENT_PACKAGES = setOf(
            "com.google.android.apps.nbu.paisa.user", "com.phonepe.app", "net.one97.paytm", "in.org.npci.upiapp",
            "in.amazon.mShop.android.shopping", "com.dreamplug.androidapp", "money.super.payments", "com.mobikwik_new",
            "com.snapwork.hdfc", "com.hdfcbank.payzapp", "com.sbi.lotusintouch", "com.sbi.upi",
            "com.csam.icici.bank.imobile", "com.axis.mobile", "com.msf.kbank.mobile", "com.pnb.pnbone",
            "com.bankofbaroda.mconnect", "com.idfcfirstbank.optimus", "com.whatsapp",
            // More UPI / wallet / card apps.
            "com.tatadigital.tcp", "com.naviapp", "com.bharatpe.app", "money.jupiter", "com.epifi.paisa",
            "indwin.c3.shareapp", "com.freecharge.android", "com.myairtelapp", "com.samsung.android.spay",
            "com.google.android.apps.walletnfcrel", "com.flipkart.android", "com.olacabs.olamoney",
            "com.kotak811mobilebankingapp.instantsavingsupiscanandpayrecharge", "com.fss.indus", "com.fedmobile",
            "com.canarabank.mobility", "com.unionbankofindia.vyom", "com.yesbank", "com.aubank.aubankapp",
            "com.sbicard.app", "com.onecard.app", "com.uni.cards", "com.nextbillion.groww", "com.zeta.android",
            "com.icicibank.pockets", "com.citrus.citruspay", "com.lazypay", "com.simpl.android", "com.payzapp",
        )
        /** SMS apps: used only as a fallback when SMS permission is not granted. */
        val SMS_APPS = setOf(
            "com.google.android.apps.messaging", "com.samsung.android.messaging", "com.android.mms",
            "com.truecaller", "com.oneplus.mms", "com.coloros.mms", "com.vivo.message", "com.android.messaging",
            "com.miui.smsextra", "com.motorola.messaging", "com.transsion.message", "com.realme.mms",
        )
        /** Chat / social / email / shopping apps: people type amounts there, never auto-read. */
        val NEVER_READ = setOf(
            "com.whatsapp.w4b", "org.telegram.messenger", "org.thunderdog.challegram", "com.instagram.android",
            "com.facebook.orca", "com.facebook.katana", "com.facebook.lite", "com.snapchat.android",
            "com.twitter.android", "com.discord", "com.linkedin.android", "com.google.android.gm",
            "com.microsoft.office.outlook", "com.google.android.youtube", "com.android.chrome",
            "com.reddit.frontpage", "in.mohalla.sharechat", "com.Slack", "com.microsoft.teams",
            "us.zoom.videomeetings", "com.google.android.apps.dynamite", "com.application.zomato",
            "in.swiggy.android", "com.grofers.customerapp", "com.zeptoconsumerapp", "com.myntra.android",
            "com.ubercab", "com.olacabs.customer", "com.android.vending",
        )

        fun isSmsApp(pkg: String): Boolean =
            pkg in SMS_APPS || (pkg !in NEVER_READ && Regex("""(\.mms\b|messag|\.sms\b)""").containsMatchIn(pkg))

        /** Decides which apps' notifications are looked at. Unknown apps need a strong payment signal. */
        fun shouldCheck(pkg: String, text: String): Boolean = when {
            pkg in NEVER_READ -> false
            pkg in PAYMENT_PACKAGES || isSmsApp(pkg) -> true
            else -> QuickParser.looksStrongPayment(text)
        }

        private val recentKeys = LinkedHashMap<String, Long>()

        fun handle(ctx: Context, pkg: String, n: Notification?, postTime: Long): Boolean {
            n ?: return false
            if (pkg == ctx.packageName) return false
            if (pkg in NEVER_READ) return false
            if (n.flags and Notification.FLAG_GROUP_SUMMARY != 0) return false
            val extras = n.extras ?: return false
            val title = extras.getCharSequence(Notification.EXTRA_TITLE)?.toString() ?: ""
            val text = (extras.getCharSequence(Notification.EXTRA_BIG_TEXT) ?: extras.getCharSequence(Notification.EXTRA_TEXT))?.toString() ?: ""
            val combined = "$title\n$text"
            val isSmsApp = isSmsApp(pkg)
            if (!shouldCheck(pkg, combined)) return false
            Log.i(TAG, "notification from $pkg: checking")
            Diagnostics.mark(ctx, "last_payment_notif_at", pkg)
            if (!QuickParser.looksFinancial(combined)) {
                Log.i(TAG, "notification from $pkg: not a completed payment, ignored")
                return false
            }
            val whenMillis = if (n.`when` > 0) n.`when` else postTime

            if (isSmsApp) {
                // If we already receive SMS directly, the SmsReceiver handles it.
                val hasSms = ContextCompat.checkSelfPermission(ctx, android.Manifest.permission.RECEIVE_SMS) == PackageManager.PERMISSION_GRANTED
                if (hasSms) {
                    Log.i(TAG, "notification from $pkg: SMS permission granted, SmsReceiver handles it")
                    return false
                }
                Log.i(TAG, "notification from $pkg: captured via SMS-app fallback")
                return SmsReceiver.handle(ctx, title, text, whenMillis)
            }

            // Notification updates re-post with the same content: dedupe.
            val key = QuickParser.notificationHash(pkg, title, text, whenMillis)
            synchronized(recentKeys) {
                val now = System.currentTimeMillis()
                recentKeys.entries.removeIf { now - it.value > 10 * 60_000L }
                if (recentKeys.containsKey(key)) return false
                recentKeys[key] = now
            }
            val event = EventStore.notificationEvent(pkg, title, text, whenMillis)
            EventStore.append(ctx, event)
            Diagnostics.mark(ctx, "last_captured_at", pkg)
            Log.i(TAG, "notification from $pkg: captured")
            QuickParser.parse(combined, null)?.let { q ->
                BannerManager.show(ctx, q, event.getString("hash"), sourceLabel = appLabel(pkg) ?: q.bank)
            }
            ReminderWorker.schedule(ctx)
            return true
        }

        fun appLabel(pkg: String): String? = when (pkg) {
            "com.tatadigital.tcp" -> "Tata Neu"
            "com.naviapp" -> "Navi"
            "com.bharatpe.app" -> "BharatPe"
            "money.jupiter" -> "Jupiter"
            "com.epifi.paisa" -> "Fi"
            "indwin.c3.shareapp" -> "slice"
            "com.freecharge.android" -> "Freecharge"
            "money.super.payments" -> "super.money"
            "com.mobikwik_new" -> "MobiKwik"
            "com.myairtelapp" -> "Airtel Thanks"
            "com.google.android.apps.nbu.paisa.user" -> "Google Pay"
            "com.phonepe.app" -> "PhonePe"
            "net.one97.paytm" -> "Paytm"
            "in.org.npci.upiapp" -> "BHIM"
            "com.whatsapp" -> "WhatsApp Pay"
            "com.dreamplug.androidapp" -> "CRED"
            "in.amazon.mShop.android.shopping" -> "Amazon Pay"
            else -> null
        }

        fun isEnabled(ctx: Context): Boolean {
            val flat = Settings.Secure.getString(ctx.contentResolver, "enabled_notification_listeners") ?: return false
            val me = ComponentName(ctx, PaymentNotificationListener::class.java)
            return flat.split(":").any { ComponentName.unflattenFromString(it) == me }
        }
    }
}

/** Content-free health info for the Permissions screen (timestamps + package names only). */
object Diagnostics {
    private const val PREFS = "spendsense_diag"
    fun mark(ctx: Context, key: String, pkg: String? = null) {
        val e = ctx.applicationContext.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
            .putLong(key, System.currentTimeMillis())
        if (pkg != null) e.putString("${key}_pkg", pkg)
        e.apply()
    }
    fun snapshot(ctx: Context): Map<String, Any?> {
        val p = ctx.applicationContext.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        return p.all.toMap()
    }
}
