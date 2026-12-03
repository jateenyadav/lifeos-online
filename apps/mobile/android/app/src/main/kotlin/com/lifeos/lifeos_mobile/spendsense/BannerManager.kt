package com.lifeos.lifeos_mobile.spendsense

import com.lifeos.lifeos_mobile.MainActivity
import com.lifeos.lifeos_mobile.R

import android.annotation.SuppressLint
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.util.TypedValue
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.WindowManager
import android.widget.FrameLayout
import android.widget.HorizontalScrollView
import android.widget.LinearLayout
import android.widget.TextView
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import kotlin.math.abs

/**
 * Floating transaction banner drawn with WindowManager over other apps.
 * Requires the "Display over other apps" permission; when it is missing or
 * Do Not Disturb is active, a regular (DND-respecting) notification with
 * category actions is posted instead.
 */
object BannerManager {
    const val CHANNEL_ID = "spendsense_transactions"
    private val main = Handler(Looper.getMainLooper())
    private var current: View? = null
    private var dismissRunnable: Runnable? = null
    private val recent = LinkedHashMap<String, Long>()

    /** Visible for tests: decides whether a banner for this payment was shown recently. */
    fun isDuplicate(q: QuickParser.Quick, now: Long = System.currentTimeMillis()): Boolean {
        val key = "${q.amountPaise}|${q.isDebit}"
        synchronized(recent) {
            recent.entries.removeIf { now - it.value > 120_000L }
            if (recent.containsKey(key)) return true
            recent[key] = now
        }
        return false
    }

    fun resetForTests() = synchronized(recent) { recent.clear() }

    fun canDrawOverlays(ctx: Context): Boolean =
        Build.VERSION.SDK_INT < Build.VERSION_CODES.M || Settings.canDrawOverlays(ctx)

    fun dndActive(ctx: Context): Boolean {
        val nm = ctx.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val f = nm.currentInterruptionFilter
        return f != NotificationManager.INTERRUPTION_FILTER_ALL && f != NotificationManager.INTERRUPTION_FILTER_UNKNOWN
    }

    fun show(ctx: Context, q: QuickParser.Quick, hash: String, sourceLabel: String?) {
        val app = ctx.applicationContext
        if (!NativeConfig.bannerEnabled(app)) { android.util.Log.i("SpendSense", "banner off in settings"); return }
        if (isDuplicate(q)) { android.util.Log.i("SpendSense", "banner skipped: same payment shown <2 min ago"); return }
        val known = NativeConfig.categoryForMerchant(app, q.merchant)
        val useOverlay = canDrawOverlays(app) && !(NativeConfig.respectDnd(app) && dndActive(app))
        android.util.Log.i("SpendSense", if (useOverlay) "showing floating banner" else "posting notification instead of banner")
        main.post {
            try {
                if (useOverlay) showOverlay(app, q, hash, sourceLabel, known) else postNotification(app, q, hash, sourceLabel, known)
            } catch (_: Exception) {
                try { postNotification(app, q, hash, sourceLabel, known) } catch (_: Exception) {}
            }
        }
    }

    private fun dp(ctx: Context, v: Int) =
        TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, v.toFloat(), ctx.resources.displayMetrics).toInt()

    private fun headline(q: QuickParser.Quick, hide: Boolean) =
        "${QuickParser.formatInr(q.amountPaise, hide)} ${if (q.isDebit) "deducted" else "received"}"

    private fun subline(q: QuickParser.Quick) =
        q.merchant?.let { if (q.isDebit) "Paid to $it" else "From $it" } ?: if (q.isDebit) "Payment detected" else "Money received"

    private fun meta(q: QuickParser.Quick, source: String?) =
        listOfNotNull(q.channel, source).distinct().joinToString(" | ").ifEmpty { "Transaction" }

    @SuppressLint("ClickableViewAccessibility", "SetTextI18n")
    private fun showOverlay(ctx: Context, q: QuickParser.Quick, hash: String, source: String?, known: String?) {
        dismiss(ctx)
        val wm = ctx.getSystemService(Context.WINDOW_SERVICE) as WindowManager
        val hide = NativeConfig.hideAmounts(ctx)

        val card = LinearLayout(ctx).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(ctx, 16), dp(ctx, 12), dp(ctx, 16), dp(ctx, 12))
            background = GradientDrawable().apply {
                cornerRadius = dp(ctx, 20).toFloat()
                setColor(Color.parseColor("#F21B1F2A"))
            }
            elevation = dp(ctx, 8).toFloat()
            contentDescription = "LifeOS transaction banner"
        }
        val header = LinearLayout(ctx).apply { orientation = LinearLayout.HORIZONTAL; gravity = Gravity.CENTER_VERTICAL }
        header.addView(TextView(ctx).apply {
            text = "● LifeOS"
            setTextColor(Color.parseColor("#8AB4FF"))
            textSize = 12f
            typeface = Typeface.DEFAULT_BOLD
            layoutParams = LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f)
        })
        header.addView(TextView(ctx).apply {
            text = "✕"
            setTextColor(Color.parseColor("#B0B6C3"))
            textSize = 16f
            setPadding(dp(ctx, 12), 0, 0, 0)
            contentDescription = "Dismiss"
            setOnClickListener { dismiss(ctx) }
        })
        card.addView(header)
        card.addView(TextView(ctx).apply {
            text = headline(q, hide)
            setTextColor(if (q.isDebit) Color.WHITE else Color.parseColor("#7CE3A1"))
            textSize = 20f
            typeface = Typeface.DEFAULT_BOLD
            setPadding(0, dp(ctx, 4), 0, 0)
        })
        card.addView(TextView(ctx).apply { text = subline(q); setTextColor(Color.parseColor("#E6E9F0")); textSize = 14f })
        card.addView(TextView(ctx).apply { text = meta(q, source); setTextColor(Color.parseColor("#9AA3B2")); textSize = 12f })

        if (QuickParser.looksLikePerson(q.merchant)) {
            // Money to/from a person: offer the Khata question right away.
            card.addView(TextView(ctx).apply {
                text = if (q.isDebit) "👥 Friend? Owes me" else "👥 Friend paying me back?"
                setTextColor(Color.parseColor("#0B1220"))
                textSize = 13f
                typeface = Typeface.DEFAULT_BOLD
                setPadding(dp(ctx, 12), dp(ctx, 6), dp(ctx, 12), dp(ctx, 6))
                background = GradientDrawable().apply { cornerRadius = dp(ctx, 16).toFloat(); setColor(Color.parseColor("#7CE3A1")) }
                layoutParams = LinearLayout.LayoutParams(LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT).apply { topMargin = dp(ctx, 8) }
                contentDescription = "Money with a friend: open LifeOS to choose"
                setOnClickListener {
                    ctx.startActivity(openAppIntent(ctx))
                    dismiss(ctx)
                }
            })
        }
        if (known != null) {
            card.addView(TextView(ctx).apply {
                text = "✓ $known (remembered)"
                setTextColor(Color.parseColor("#7CE3A1"))
                textSize = 13f
                setPadding(0, dp(ctx, 8), 0, 0)
            })
        } else if (q.isDebit) {
            val cats = NativeConfig.categories(ctx)
            if (cats.isNotEmpty()) {
                val row = LinearLayout(ctx).apply { orientation = LinearLayout.HORIZONTAL; setPadding(0, dp(ctx, 8), 0, 0) }
                cats.take(4).forEach { (id, name) ->
                    row.addView(TextView(ctx).apply {
                        text = name
                        setTextColor(Color.WHITE)
                        textSize = 13f
                        setPadding(dp(ctx, 12), dp(ctx, 6), dp(ctx, 12), dp(ctx, 6))
                        background = GradientDrawable().apply { cornerRadius = dp(ctx, 16).toFloat(); setColor(Color.parseColor("#33415A")) }
                        layoutParams = LinearLayout.LayoutParams(LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT).apply { marginEnd = dp(ctx, 8) }
                        contentDescription = "Categorise as $name"
                        setOnClickListener {
                            EventStore.append(ctx, EventStore.categoryHint(hash, id))
                            text = "✓ $name"
                            main.postDelayed({ dismiss(ctx) }, 600)
                        }
                    })
                }
                card.addView(HorizontalScrollView(ctx).apply { isHorizontalScrollBarEnabled = false; addView(row) })
            }
        }

        // Tap opens the app; horizontal swipe dismisses.
        var downX = 0f
        card.setOnTouchListener { v, e ->
            when (e.action) {
                MotionEvent.ACTION_DOWN -> { downX = e.rawX; false }
                MotionEvent.ACTION_UP -> {
                    if (abs(e.rawX - downX) > dp(ctx, 80)) { dismiss(ctx); true } else { v.performClick(); false }
                }
                else -> false
            }
        }
        card.setOnClickListener {
            ctx.startActivity(openAppIntent(ctx))
            dismiss(ctx)
        }

        val container = FrameLayout(ctx).apply {
            setPadding(dp(ctx, 12), 0, dp(ctx, 12), dp(ctx, 8))
            addView(card)
        }
        val type = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
        else @Suppress("DEPRECATION") WindowManager.LayoutParams.TYPE_PHONE
        val lp = WindowManager.LayoutParams(
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.WRAP_CONTENT,
            type,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
            PixelFormat.TRANSLUCENT,
        ).apply {
            // Bottom of the screen: the payment app's own heads-up notification
            // appears at the top and would otherwise cover the banner.
            gravity = Gravity.BOTTOM
            y = dp(ctx, 72)
        }
        container.translationY = dp(ctx, 200).toFloat()
        wm.addView(container, lp)
        current = container
        container.animate().translationY(0f).setDuration(220).start()
        val r = Runnable { dismiss(ctx) }
        dismissRunnable = r
        main.postDelayed(r, NativeConfig.bannerDuration(ctx))
    }

    fun dismiss(ctx: Context) {
        dismissRunnable?.let { main.removeCallbacks(it) }
        dismissRunnable = null
        val v = current ?: return
        current = null
        try {
            (ctx.applicationContext.getSystemService(Context.WINDOW_SERVICE) as WindowManager).removeView(v)
        } catch (_: Exception) {}
    }

    fun isShowing() = current != null

    fun openAppIntent(ctx: Context): Intent =
        Intent(ctx, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)

    fun ensureChannel(ctx: Context) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val nm = ctx.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (nm.getNotificationChannel(CHANNEL_ID) == null) {
                nm.createNotificationChannel(NotificationChannel(CHANNEL_ID, "Transactions", NotificationManager.IMPORTANCE_DEFAULT).apply {
                    description = "Detected payments and reminders"
                    lockscreenVisibility = android.app.Notification.VISIBILITY_PRIVATE
                })
            }
        }
    }

    private fun postNotification(ctx: Context, q: QuickParser.Quick, hash: String, source: String?, known: String?) {
        if (Build.VERSION.SDK_INT >= 33 &&
            ContextCompat.checkSelfPermission(ctx, android.Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) return
        ensureChannel(ctx)
        val hide = NativeConfig.hideAmounts(ctx)
        val id = (hash.hashCode() and 0x7fffffff)
        val open = PendingIntent.getActivity(ctx, id, openAppIntent(ctx), PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
        val b = NotificationCompat.Builder(ctx, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_stat_spendsense)
            .setContentTitle(headline(q, hide))
            .setContentText("${subline(q)} · ${meta(q, source)}" + (known?.let { " · $it" } ?: ""))
            .setContentIntent(open)
            .setAutoCancel(true)
            .setVisibility(NotificationCompat.VISIBILITY_PRIVATE)
            .setPublicVersion(NotificationCompat.Builder(ctx, CHANNEL_ID).setSmallIcon(R.drawable.ic_stat_spendsense)
                .setContentTitle("LifeOS").setContentText("New transaction detected").build())
            .setTimeoutAfter(NativeConfig.bannerDuration(ctx) * 30)
        if (QuickParser.looksLikePerson(q.merchant)) {
            b.addAction(0, if (q.isDebit) "Friend? Owes me" else "Paying me back?", open)
        }
        if (known == null && q.isDebit) {
            NativeConfig.categories(ctx).take(if (QuickParser.looksLikePerson(q.merchant)) 2 else 3).forEach { (catId, name) ->
                val i = Intent(ctx, CategoryActionReceiver::class.java)
                    .putExtra("hash", hash).putExtra("categoryId", catId).putExtra("notificationId", id)
                val pi = PendingIntent.getBroadcast(ctx, id * 31 + catId, i, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
                b.addAction(0, name, pi)
            }
        }
        NotificationManagerCompat.from(ctx).notify(id, b.build())
    }
}
