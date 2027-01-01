package com.lifeos.lifeos_mobile

import android.content.Intent
import android.os.Bundle
import com.lifeos.lifeos_mobile.gym.GymNative
import com.lifeos.lifeos_mobile.spendsense.NativeChannels
import com.lifeos.lifeos_mobile.spendsense.PaymentNotificationListener
import com.lifeos.lifeos_mobile.spendsense.ShareReceiverActivity
import com.lifeos.lifeos_mobile.widgets.LifeWidgets
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine

/**
 * LifeOS. The Money space is SpendSense: the same native capture layer
 * (SMS, payment notifications, floating banner, share, Quick Settings tile)
 * talks to Flutter over the "spendsense/native" channels.
 * FlutterFragmentActivity is needed for the fingerprint lock (local_auth).
 */
class MainActivity : FlutterFragmentActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        NativeChannels.register(this, flutterEngine)
        // Gym: phone step counter, evening reminder, rest-timer buzz.
        GymNative.register(this, flutterEngine)
        // Home-screen widgets: the app sends a snapshot, the widgets draw it.
        LifeWidgets.register(this, flutterEngine)
        // Re-bind the payment notification listener if Android dropped it (e.g. after an update).
        PaymentNotificationListener.requestRebind(this)
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (savedInstanceState == null) {
            takeShared(intent)
            GymNative.takeIntent(intent)
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        takeShared(intent)
        GymNative.takeIntent(intent)
    }

    /** Screenshots shared via ShareReceiverActivity → queued for Flutter. */
    private fun takeShared(intent: Intent?) {
        if (intent?.action != ShareReceiverActivity.ACTION_SHARED_IMAGES) return
        val paths = intent.getStringArrayListExtra(ShareReceiverActivity.EXTRA_PATHS) ?: return
        NativeChannels.addSharedImages(paths)
        // The reader lives in Money, which only starts on its first visit:
        // ask LifeOS to open Money so the shared screenshot is read now.
        GymNative.requestOpen("money_share")
    }

    @Deprecated("Needed for the Google account chooser")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        @Suppress("DEPRECATION")
        super.onActivityResult(requestCode, resultCode, data)
        NativeChannels.onActivityResult(requestCode, resultCode, data)
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (!GymNative.onPermissionResult(requestCode, grantResults)) {
            NativeChannels.onPermissionResult(requestCode, grantResults)
        }
    }

    override fun onDestroy() {
        NativeChannels.unregister(this)
        super.onDestroy()
    }
}
