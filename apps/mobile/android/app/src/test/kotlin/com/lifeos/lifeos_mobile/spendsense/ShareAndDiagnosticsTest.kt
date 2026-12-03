package com.lifeos.lifeos_mobile.spendsense

import com.lifeos.lifeos_mobile.MainActivity
import com.lifeos.lifeos_mobile.R

import android.app.Application
import android.app.Notification
import android.content.ClipData
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Bundle
import androidx.test.core.app.ApplicationProvider
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import java.io.File

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34], application = Application::class)
class ShareAndDiagnosticsTest {
    private lateinit var ctx: Context

    @Before fun setUp() {
        ctx = ApplicationProvider.getApplicationContext()
        EventStore.drain(ctx)
        BannerManager.resetForTests()
    }

    // ---- Share sheet ----

    @Test fun shareReceiverAcceptsImagesInShareSheet() {
        for (action in listOf(Intent.ACTION_SEND, Intent.ACTION_SEND_MULTIPLE)) {
            val resolved = ctx.packageManager.queryIntentActivities(
                Intent(action).setType("image/png").setPackage(ctx.packageName), 0)
            assertTrue("$action should resolve", resolved.any { it.activityInfo.name == ShareReceiverActivity::class.java.name })
        }
        // Also offered for text shares (apps' own "Share" button often sends text).
        val text = ctx.packageManager.queryIntentActivities(
            Intent(Intent.ACTION_SEND).setType("text/plain").setPackage(ctx.packageName), 0)
        assertTrue(text.any { it.activityInfo.name == ShareReceiverActivity::class.java.name })
    }

    @Test fun extractsUrisFromSingleMultipleAndClipData() {
        val a = Uri.parse("content://media/external/images/1")
        val b = Uri.parse("content://media/external/images/2")
        assertEquals(listOf(a), ShareReceiverActivity.sharedUris(Intent(Intent.ACTION_SEND).putExtra(Intent.EXTRA_STREAM, a)))
        assertEquals(listOf(a, b), ShareReceiverActivity.sharedUris(
            Intent(Intent.ACTION_SEND_MULTIPLE).putParcelableArrayListExtra(Intent.EXTRA_STREAM, arrayListOf(a, b))))
        val clipOnly = Intent(Intent.ACTION_SEND).apply { clipData = ClipData.newRawUri("shot", b) }
        assertEquals(listOf(b), ShareReceiverActivity.sharedUris(clipOnly))
        assertTrue(ShareReceiverActivity.sharedUris(Intent(Intent.ACTION_VIEW)).isEmpty())
    }

    @Test fun copiesSharedImageIntoPrivateCache() {
        val src = File(ctx.filesDir, "receipt.png").apply { writeBytes(ByteArray(2048) { it.toByte() }) }
        val path = ShareReceiverActivity.copyToCache(ctx, Uri.fromFile(src))
        assertNotNull(path)
        val copy = File(path!!)
        assertTrue(copy.absolutePath.startsWith(File(ctx.cacheDir, "shared").absolutePath))
        assertEquals(2048L, copy.length())
    }

    @Test fun emptyOrMissingFilesAreRejected() {
        val empty = File(ctx.filesDir, "empty.png").apply { writeBytes(ByteArray(0)) }
        assertNull(ShareReceiverActivity.copyToCache(ctx, Uri.fromFile(empty)))
        assertNull(ShareReceiverActivity.copyToCache(ctx, Uri.fromFile(File(ctx.filesDir, "nope.png"))))
    }

    @Test fun shareReceiverForwardsPathsToMainActivity() {
        val src = File(ctx.filesDir, "r2.png").apply { writeBytes(ByteArray(512) { 7 }) }
        val controller = Robolectric.buildActivity(ShareReceiverActivity::class.java,
            Intent(Intent.ACTION_SEND).setType("image/png").putExtra(Intent.EXTRA_STREAM, Uri.fromFile(src)))
        val activity = controller.create().get()
        // The copy runs on a worker thread; wait for it, then run the UI post.
        val deadline = System.currentTimeMillis() + 5000
        var next: Intent? = null
        while (next == null && System.currentTimeMillis() < deadline) {
            shadowOf(android.os.Looper.getMainLooper()).idle()
            next = shadowOf(activity).nextStartedActivity
            if (next == null) Thread.sleep(20)
        }
        assertNotNull("MainActivity should be started", next)
        assertEquals(MainActivity::class.java.name, next!!.component?.className)
        assertEquals(ShareReceiverActivity.ACTION_SHARED_IMAGES, next.action)
        val paths = next.getStringArrayListExtra(ShareReceiverActivity.EXTRA_PATHS)!!
        assertEquals(1, paths.size)
        assertEquals(512L, File(paths[0]).length())
        assertTrue(activity.isFinishing)
    }

    @Test fun sharedTextJoinsSubjectAndText() {
        fun t(subject: String?, text: String?) = ShareReceiverActivity.sharedText(Intent(Intent.ACTION_SEND).apply {
            subject?.let { putExtra(Intent.EXTRA_SUBJECT, it) }
            text?.let { putExtra(Intent.EXTRA_TEXT, it) }
        })
        assertNull(t(null, null))
        assertNull(t("  ", ""))
        assertEquals("Paid ₹160 to AJOY SEN", t(null, "Paid ₹160 to AJOY SEN"))
        assertEquals("Payment receipt\nPaid ₹160", t("Payment receipt", "Paid ₹160"))
        assertEquals("Paid ₹160 receipt", t("Paid ₹160", "Paid ₹160 receipt"))
        assertEquals("Only subject", t("Only subject", null))
        assertEquals(20_000, t(null, "x".repeat(50_000))!!.length)
    }

    private fun waitForStart(activity: android.app.Activity): Intent? {
        val deadline = System.currentTimeMillis() + 5000
        var next: Intent? = null
        while (next == null && System.currentTimeMillis() < deadline) {
            shadowOf(android.os.Looper.getMainLooper()).idle()
            next = shadowOf(activity).nextStartedActivity
            if (next == null) Thread.sleep(20)
        }
        return next
    }

    @Test fun imagePlusTextShareForwardsBothToMainActivity() {
        val src = File(ctx.filesDir, "banner.png").apply { writeBytes(ByteArray(300) { 3 }) }
        val activity = Robolectric.buildActivity(ShareReceiverActivity::class.java,
            Intent(Intent.ACTION_SEND).setType("image/png")
                .putExtra(Intent.EXTRA_STREAM, Uri.fromFile(src))
                .putExtra(Intent.EXTRA_TEXT, "Paid ₹160 to AJOY SEN. UPI Ref 668878203763")).create().get()
        val next = waitForStart(activity)
        assertNotNull(next)
        val paths = next!!.getStringArrayListExtra(ShareReceiverActivity.EXTRA_PATHS)!!
        assertEquals(2, paths.size)
        assertTrue(!paths[0].endsWith(".txt")) // image copy (file:// has no type, saved as .jpg)
        assertTrue(paths[1].endsWith(".txt"))
        assertEquals("Paid ₹160 to AJOY SEN. UPI Ref 668878203763", File(paths[1]).readText())
        assertTrue(paths[1].startsWith(File(ctx.cacheDir, "shared").absolutePath))
    }

    @Test fun textOnlyShareIsForwarded() {
        val activity = Robolectric.buildActivity(ShareReceiverActivity::class.java,
            Intent(Intent.ACTION_SEND).setType("text/plain").putExtra(Intent.EXTRA_TEXT, "Paid ₹50 to CHAI")).create().get()
        val paths = waitForStart(activity)!!.getStringArrayListExtra(ShareReceiverActivity.EXTRA_PATHS)!!
        assertEquals(1, paths.size)
        assertEquals("Paid ₹50 to CHAI", File(paths[0]).readText())
    }

    // ---- Notification listener health (no message content stored) ----

    private fun notification(title: String, text: String) = Notification().apply {
        extras = Bundle().apply {
            putCharSequence(Notification.EXTRA_TITLE, title)
            putCharSequence(Notification.EXTRA_TEXT, text)
        }
    }

    @Test fun diagnosticsRecordTimesAndPackageOnly() {
        val ok = PaymentNotificationListener.handle(ctx, "com.phonepe.app",
            notification("Paid ₹120", "₹120 paid to Dosa Corner successfully. UPI Ref 431000111222"), System.currentTimeMillis())
        assertTrue(ok)
        val d = Diagnostics.snapshot(ctx)
        assertTrue((d["last_payment_notif_at"] as Long) > 0)
        assertTrue((d["last_captured_at"] as Long) > 0)
        assertEquals("com.phonepe.app", d["last_captured_at_pkg"])
        // Nothing resembling the notification text is stored.
        assertTrue(d.values.none { it.toString().contains("Dosa") || it.toString().contains("paid") })
    }

    @Test fun nonPaymentAppsLeaveNoTrace() {
        val before = Diagnostics.snapshot(ctx)["last_payment_notif_at"]
        PaymentNotificationListener.handle(ctx, "com.instagram.android",
            notification("₹500 sale", "₹500 debited"), System.currentTimeMillis())
        assertEquals(before, Diagnostics.snapshot(ctx)["last_payment_notif_at"])
    }

    @Test fun rebindIsSafeWithoutAccess() {
        // Access not granted in tests: must be a no-op, not a crash.
        PaymentNotificationListener.requestRebind(ctx)
    }

    // ---- Any payment app (not only a fixed list) ----

    @Test fun tataNeuAndOtherNewAppsAreRead() {
        for (pkg in listOf("com.tatadigital.tcp", "com.naviapp", "com.bharatpe.app", "money.jupiter")) {
            val ok = PaymentNotificationListener.handle(ctx, pkg,
                notification("Payment successful", "Successfully paid ₹259 to Maiz Mexican Kitchen"), System.currentTimeMillis() + pkg.length)
            assertTrue("$pkg should be captured", ok)
        }
    }

    @Test fun unknownAppNeedsStrongPaymentWording() {
        // An app we have never heard of: captured only for a clear completed payment.
        assertTrue(PaymentNotificationListener.handle(ctx, "com.example.newbank",
            notification("Debit alert", "₹1,200 debited from A/c XX1234 to Rahul. UPI Ref 431200011122"), System.currentTimeMillis()))
        assertTrue(!PaymentNotificationListener.handle(ctx, "com.example.shop",
            notification("Sale!", "Flat ₹500 off, offer ends tonight"), System.currentTimeMillis()))
        assertTrue(!PaymentNotificationListener.handle(ctx, "com.example.game",
            notification("You won", "You paid ₹0 and won a voucher"), System.currentTimeMillis()))
    }

    @Test fun chatAppsAreNeverRead() {
        for (pkg in listOf("org.telegram.messenger", "com.google.android.gm", "com.whatsapp.w4b")) {
            assertTrue(!PaymentNotificationListener.handle(ctx, pkg,
                notification("Rahul", "I paid ₹500 to the shop, UPI ref 431200011122"), System.currentTimeMillis()))
        }
    }

    @Test fun oemSmsAppsAreRecognised() {
        assertTrue(PaymentNotificationListener.isSmsApp("com.truecaller"))
        assertTrue(PaymentNotificationListener.isSmsApp("com.oneplus.mms"))
        assertTrue(PaymentNotificationListener.isSmsApp("com.someoem.messaging"))
        assertTrue(!PaymentNotificationListener.isSmsApp("com.phonepe.app"))
    }
}
