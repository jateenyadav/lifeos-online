package com.lifeos.lifeos_mobile.spendsense

import com.lifeos.lifeos_mobile.MainActivity
import com.lifeos.lifeos_mobile.R

import android.app.Application
import android.app.Notification
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Bundle
import android.provider.Telephony
import androidx.test.core.app.ApplicationProvider
import androidx.work.ListenableWorker
import androidx.work.testing.TestListenableWorkerBuilder
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34], application = Application::class)
class NativeComponentsTest {
    private lateinit var ctx: Context

    @Before fun setUp() {
        ctx = ApplicationProvider.getApplicationContext()
        EventStore.drain(ctx)
        BannerManager.resetForTests()
    }

    // ---- Manifest registration ----

    @Test fun notificationListenerIsRegisteredWithBindPermission() {
        val info = ctx.packageManager.getServiceInfo(ComponentName(ctx, PaymentNotificationListener::class.java), 0)
        assertEquals("android.permission.BIND_NOTIFICATION_LISTENER_SERVICE", info.permission)
        assertTrue(info.exported)
        val resolved = ctx.packageManager.queryIntentServices(
            Intent("android.service.notification.NotificationListenerService").setPackage(ctx.packageName), 0)
        assertTrue(resolved.any { it.serviceInfo.name == PaymentNotificationListener::class.java.name })
    }

    @Test fun quickSettingsTileIsRegistered() {
        val info = ctx.packageManager.getServiceInfo(ComponentName(ctx, QuickTileService::class.java), PackageManager.GET_META_DATA)
        assertEquals("android.permission.BIND_QUICK_SETTINGS_TILE", info.permission)
        val resolved = ctx.packageManager.queryIntentServices(
            Intent("android.service.quicksettings.action.QS_TILE").setPackage(ctx.packageName), 0)
        assertTrue(resolved.any { it.serviceInfo.name == QuickTileService::class.java.name })
    }

    @Test fun smsReceiverIsRegisteredAndProtected() {
        val receivers = ctx.packageManager.queryBroadcastReceivers(
            Intent(Telephony.Sms.Intents.SMS_RECEIVED_ACTION).setPackage(ctx.packageName), 0)
        val r = receivers.firstOrNull { it.activityInfo.name == SmsReceiver::class.java.name }
        assertNotNull(r)
        assertEquals("android.permission.BROADCAST_SMS", r!!.activityInfo.permission)
    }

    @Test fun quickAddActivityStartsOnQuickAddRoute() {
        assertEquals("/quick-add", QuickAddActivity().initialRoute)
    }

    // ---- SMS receiver ----

    @Test fun bankSmsIsQueuedAndOtpIsNot() {
        assertTrue(SmsReceiver.handle(ctx, "VM-HDFCBK", "Rs.450.00 debited from HDFC Bank A/c XX1234 to SHARMA STORE. Ref 432109876543", 1L))
        assertFalse(SmsReceiver.handle(ctx, "VM-HDFCBK", "123456 is your OTP for txn of Rs.450.00. Do not share.", 2L))
        assertFalse(SmsReceiver.handle(ctx, "+919999999999", "Dinner at 8?", 3L))
        val events = EventStore.drain(ctx)
        assertEquals(1, events.size)
        assertEquals("sms", events[0].getString("type"))
        assertEquals(QuickParser.smsHash("VM-HDFCBK", events[0].getString("body")), events[0].getString("hash"))
        assertEquals(0, EventStore.drain(ctx).size)
    }

    @Test fun eventQueueSurvivesAcrossReads() {
        EventStore.append(ctx, EventStore.smsEvent("A", "Rs 1 debited", 1))
        EventStore.append(ctx, EventStore.categoryHint("h", 3))
        assertEquals(2, EventStore.pendingCount(ctx))
        val drained = EventStore.drain(ctx)
        assertEquals("category_hint", drained[1].getString("type"))
        assertEquals(3, drained[1].getInt("categoryId"))
    }

    // ---- Notification listener ----

    private fun notification(title: String, text: String, `when`: Long = 1000L): Notification {
        val n = Notification()
        n.extras = Bundle().apply {
            putCharSequence(Notification.EXTRA_TITLE, title)
            putCharSequence(Notification.EXTRA_TEXT, text)
        }
        n.`when` = `when`
        return n
    }

    @Test fun paymentNotificationIsParsedAndDuplicatesIgnored() {
        val n = notification("Payment successful", "Paid ₹450 to Sharma Grocery")
        assertTrue(PaymentNotificationListener.handle(ctx, "com.phonepe.app", n, 1000L))
        assertFalse(PaymentNotificationListener.handle(ctx, "com.phonepe.app", n, 1000L)) // re-post / update
        val events = EventStore.drain(ctx)
        assertEquals(1, events.size)
        assertEquals("notification", events[0].getString("type"))
        assertEquals("com.phonepe.app", events[0].getString("package"))
    }

    @Test fun nonPaymentAppsAndRequestsAreIgnored() {
        assertFalse(PaymentNotificationListener.handle(ctx, "com.instagram.android", notification("x", "Paid ₹450 to Y"), 1L))
        assertFalse(PaymentNotificationListener.handle(ctx, "com.google.android.apps.nbu.paisa.user",
            notification("Rahul", "is requesting ₹500"), 2L))
        assertEquals(0, EventStore.pendingCount(ctx))
    }

    @Test fun smsAppNotificationsUsedOnlyWithoutSmsPermission() {
        // Robolectric grants nothing by default -> fallback path queues it as SMS.
        val n = notification("VM-HDFCBK", "Rs.300 debited from HDFC Bank A/c XX1234 to ZOMATO. Ref 998877665544", 5L)
        assertTrue(PaymentNotificationListener.handle(ctx, "com.google.android.apps.messaging", n, 5L))
        assertEquals("sms", EventStore.drain(ctx)[0].getString("type"))
    }

    // ---- Banner ----

    @Test fun bannerDedupesSamePaymentWithinTwoMinutes() {
        val q = QuickParser.Quick(45000, true, "Sharma", "HDFC Bank", "UPI")
        assertFalse(BannerManager.isDuplicate(q, now = 0))
        assertTrue(BannerManager.isDuplicate(q, now = 60_000))
        assertFalse(BannerManager.isDuplicate(q, now = 200_000))
        assertFalse(BannerManager.isDuplicate(q.copy(amountPaise = 1), now = 200_001))
    }

    @Test fun overlayPermissionIsRespected() {
        org.robolectric.shadows.ShadowSettings.setCanDrawOverlays(false)
        assertFalse(BannerManager.canDrawOverlays(ctx))
        org.robolectric.shadows.ShadowSettings.setCanDrawOverlays(true)
        assertTrue(BannerManager.canDrawOverlays(ctx))
    }

    @Test fun bannerConfigRoundTrips() {
        NativeConfig.setBannerConfig(ctx, true, 5000, true, true, listOf(1 to "Groceries", 2 to "Food"))
        assertEquals(5000L, NativeConfig.bannerDuration(ctx))
        assertTrue(NativeConfig.hideAmounts(ctx))
        assertEquals(listOf(1 to "Groceries", 2 to "Food"), NativeConfig.categories(ctx))
        NativeConfig.setMerchantCategories(ctx, mapOf("SHARMA STORE" to "Groceries"))
        assertEquals("Groceries", NativeConfig.categoryForMerchant(ctx, "Sharma Stores"))
    }

    // ---- WorkManager ----

    @Test fun reminderWorkerSucceedsWithAndWithoutPendingEvents() = runBlocking {
        val w1 = TestListenableWorkerBuilder<ReminderWorker>(ctx).build()
        assertEquals(ListenableWorker.Result.success(), w1.doWork())
        EventStore.append(ctx, EventStore.smsEvent("A", "Rs 1 debited", 1))
        val w2 = TestListenableWorkerBuilder<ReminderWorker>(ctx).build()
        assertEquals(ListenableWorker.Result.success(), w2.doWork())
    }
}
