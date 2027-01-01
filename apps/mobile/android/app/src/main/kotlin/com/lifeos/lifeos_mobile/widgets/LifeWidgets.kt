package com.lifeos.lifeos_mobile.widgets

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.text.SpannableString
import android.text.Spanned
import android.text.style.ForegroundColorSpan
import android.text.style.StrikethroughSpan
import android.view.View
import android.widget.RemoteViews
import com.lifeos.lifeos_mobile.MainActivity
import com.lifeos.lifeos_mobile.R
import com.lifeos.lifeos_mobile.gym.GymNative
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject
import java.time.LocalDate
import java.time.format.DateTimeFormatter
import java.util.Locale

/**
 * Home-screen widgets. The app writes one small snapshot (JSON) over the
 * "lifeos/widgets" channel whenever its data changes; the widgets only
 * draw it. Taps open LifeOS on the right screen through the same
 * "lifeos_open" extra a Gym reminder uses (lib/widgets/home_widgets.dart).
 *
 * The snapshot carries its date: on a new day the daily numbers show "—"
 * until LifeOS is opened, so a widget never shows yesterday as today.
 */
object LifeWidgets {
    private const val PREFS = "lifeos_widgets"
    private const val KEY = "snapshot"
    const val CHANNEL = "lifeos/widgets"

    private val providers = listOf(
        TodayWidget::class.java,
        MoneyWidget::class.java,
        UsualsWidget::class.java,
        GymWidget::class.java,
        QuickAddWidget::class.java,
    )

    fun register(context: Context, engine: FlutterEngine) {
        val app = context.applicationContext
        MethodChannel(engine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "publish" -> {
                    save(app, call.argument<String>("json"))
                    result.success(true)
                }
                "clear" -> {
                    save(app, null)
                    result.success(true)
                }
                "installed" -> result.success(installedCount(app))
                "pin" -> result.success(pin(app, call.argument<String>("kind")))
                else -> result.notImplemented()
            }
        }
    }

    fun save(context: Context, json: String?) {
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit().apply {
            if (json == null) remove(KEY) else putString(KEY, json)
        }.apply()
        refreshAll(context)
    }

    fun snapshot(context: Context): JSONObject? = try {
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getString(KEY, null)?.let { JSONObject(it) }
    } catch (_: Exception) {
        null
    }

    /** Asks the launcher to place one widget (Android 8+ launchers that support it). */
    private fun pin(context: Context, kind: String?): Boolean {
        val cls = when (kind) {
            "today" -> TodayWidget::class.java
            "money" -> MoneyWidget::class.java
            "usuals" -> UsualsWidget::class.java
            "gym" -> GymWidget::class.java
            "quick" -> QuickAddWidget::class.java
            else -> return false
        }
        val manager = AppWidgetManager.getInstance(context)
        if (!manager.isRequestPinAppWidgetSupported) return false
        return manager.requestPinAppWidget(ComponentName(context, cls), null, null)
    }

    private fun installedCount(context: Context): Int {
        val manager = AppWidgetManager.getInstance(context)
        return providers.sumOf { manager.getAppWidgetIds(ComponentName(context, it)).size }
    }

    fun refreshAll(context: Context) {
        val manager = AppWidgetManager.getInstance(context)
        for (cls in providers) {
            val ids = manager.getAppWidgetIds(ComponentName(context, cls))
            if (ids.isEmpty()) continue
            val provider = cls.getDeclaredConstructor().newInstance()
            for (id in ids) provider.render(context, manager, id)
        }
    }

    /** Opens LifeOS and asks it to show [action] (read by HomeScreen). */
    fun open(context: Context, action: String): PendingIntent {
        val intent = Intent(context, MainActivity::class.java)
            .putExtra(GymNative.EXTRA_OPEN, "widget:$action")
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        return PendingIntent.getActivity(
            context,
            action.hashCode(),
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    fun today(): String = LocalDate.now().toString()
    fun thisMonth(): String = today().substring(0, 7)
    fun dayLabel(): String =
        LocalDate.now().format(DateTimeFormatter.ofPattern("EEEE · d MMM", Locale.getDefault())).uppercase()
}

/** One widget kind: a layout and how to fill it from the snapshot. */
abstract class LifeWidget : AppWidgetProvider() {
    abstract val layout: Int

    /** [s] is null when signed out or LifeOS has not run yet; [fresh] = the snapshot is today's. */
    abstract fun fill(context: Context, v: RemoteViews, s: JSONObject?, fresh: Boolean)

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        for (id in ids) render(context, manager, id)
    }

    fun render(context: Context, manager: AppWidgetManager, id: Int) {
        val v = RemoteViews(context.packageName, layout)
        val s = LifeWidgets.snapshot(context)
        fill(context, v, s, s?.optString("date") == LifeWidgets.today())
        manager.updateAppWidget(id, v)
    }

    protected fun JSONObject?.text(key: String, fallback: String = "—"): String =
        this?.optString(key)?.takeIf { it.isNotEmpty() } ?: fallback
}

class TodayWidget : LifeWidget() {
    override val layout = R.layout.widget_today
    override fun fill(context: Context, v: RemoteViews, s: JSONObject?, fresh: Boolean) {
        v.setTextViewText(R.id.today_date, LifeWidgets.dayLabel())
        v.setOnClickPendingIntent(R.id.w_root, LifeWidgets.open(context, "today"))
        v.setOnClickPendingIntent(R.id.today_tile_usuals, LifeWidgets.open(context, "habits"))
        v.setOnClickPendingIntent(R.id.today_tile_money, LifeWidgets.open(context, "money"))
        v.setOnClickPendingIntent(R.id.today_tile_gym, LifeWidgets.open(context, "gym"))
        if (s == null) {
            v.setTextViewText(R.id.today_day, "LIFEOS")
            v.setTextViewText(R.id.today_line, "Open LifeOS to sign in")
            for (id in listOf(R.id.today_usuals, R.id.today_spent, R.id.today_gym)) v.setTextViewText(id, "—")
            return
        }
        v.setTextViewText(R.id.today_day, s.text("day", "LIFEOS"))
        v.setTextViewText(R.id.today_line, if (fresh) s.text("line", "") else "Open LifeOS to load today")
        v.setTextViewText(R.id.today_usuals, if (fresh) "${s.optInt("usualsDone")} / ${s.optInt("usualsTotal")}" else "—")
        v.setTextViewText(R.id.today_spent, if (fresh) s.text("spentToday") else "—")
        v.setTextViewText(R.id.today_gym, if (!fresh) "—" else if (s.optBoolean("gymDone")) "Done ✓" else "Not yet")
    }
}

class MoneyWidget : LifeWidget() {
    override val layout = R.layout.widget_money
    override fun fill(context: Context, v: RemoteViews, s: JSONObject?, fresh: Boolean) {
        v.setOnClickPendingIntent(R.id.w_root, LifeWidgets.open(context, "money"))
        v.setOnClickPendingIntent(R.id.money_add, LifeWidgets.open(context, "payment"))
        v.setOnClickPendingIntent(R.id.money_scan, LifeWidgets.open(context, "scan"))
        if (s == null) {
            v.setTextViewText(R.id.money_today, "—")
            v.setTextViewText(R.id.money_month, "Open LifeOS to sign in")
            v.setTextViewText(R.id.money_last, "")
            v.setTextViewText(R.id.money_updated, "")
            return
        }
        val sameMonth = s.optString("month") == LifeWidgets.thisMonth()
        v.setTextViewText(R.id.money_today, if (fresh) s.text("spentToday") else "—")
        v.setTextViewText(
            R.id.money_month,
            if (!sameMonth) "Open LifeOS to load this month"
            else listOf("${s.text("monthName", "This month")} ${s.text("spentMonth")}", s.text("topCat", ""))
                .filter { it.isNotEmpty() }.joinToString(" · "),
        )
        v.setTextViewText(R.id.money_last, s.optString("last").let { if (it.isEmpty()) "" else "Last: $it" })
        v.setTextViewText(R.id.money_updated, if (fresh) s.text("updated", "") else "")
    }
}

class UsualsWidget : LifeWidget() {
    override val layout = R.layout.widget_usuals
    private val rows = listOf(R.id.usual_1, R.id.usual_2, R.id.usual_3, R.id.usual_4, R.id.usual_5, R.id.usual_6)

    override fun fill(context: Context, v: RemoteViews, s: JSONObject?, fresh: Boolean) {
        v.setOnClickPendingIntent(R.id.w_root, LifeWidgets.open(context, "habits"))
        val items = if (fresh) s?.optJSONArray("usuals") else null
        val done = if (fresh) s?.optInt("usualsDone") ?: 0 else 0
        val total = if (fresh) s?.optInt("usualsTotal") ?: 0 else 0
        v.setTextViewText(R.id.usuals_count, if (fresh) "$done / $total" else "")
        v.setProgressBar(R.id.usuals_bar, 100, if (total == 0) 0 else done * 100 / total, false)
        for ((i, id) in rows.withIndex()) {
            val item = items?.optJSONObject(i)
            if (item == null) {
                v.setViewVisibility(id, View.GONE)
                continue
            }
            v.setViewVisibility(id, View.VISIBLE)
            val isDone = item.optBoolean("d")
            val line = SpannableString((if (isDone) "✓  " else "○  ") + item.optString("t"))
            if (isDone) {
                line.setSpan(ForegroundColorSpan(Color.parseColor("#8A8A8A")), 0, line.length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
                line.setSpan(StrikethroughSpan(), 3, line.length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
            } else {
                line.setSpan(ForegroundColorSpan(Color.parseColor("#FFB020")), 0, 1, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
            }
            v.setTextViewText(id, line)
        }
        val emptyText = when {
            s == null -> "Open LifeOS to sign in"
            !fresh -> "Open LifeOS to load today"
            total == 0 -> "Nothing due today. Enjoy it."
            else -> null
        }
        v.setViewVisibility(R.id.usuals_empty, if (emptyText == null) View.GONE else View.VISIBLE)
        if (emptyText != null) v.setTextViewText(R.id.usuals_empty, emptyText)
        val more = if (fresh) (s?.optInt("usualsMore") ?: 0) else 0
        val reminders = if (fresh) (s?.optInt("remindersDue") ?: 0) else 0
        v.setTextViewText(
            R.id.usuals_footer,
            listOfNotNull(
                if (more > 0) "+$more more" else null,
                when (reminders) { 0 -> null; 1 -> "1 reminder due"; else -> "$reminders reminders due" },
                if (total > 0) "Tap to tick off" else null,
            ).joinToString(" · "),
        )
    }
}

class GymWidget : LifeWidget() {
    override val layout = R.layout.widget_gym
    override fun fill(context: Context, v: RemoteViews, s: JSONObject?, fresh: Boolean) {
        v.setOnClickPendingIntent(R.id.w_root, LifeWidgets.open(context, "gym"))
        v.setOnClickPendingIntent(R.id.gym_start, LifeWidgets.open(context, "gym_start"))
        if (s == null) {
            v.setTextViewText(R.id.gym_status, "—")
            v.setTextViewText(R.id.gym_streak, "Open LifeOS to sign in")
            v.setTextViewText(R.id.gym_week, "")
            return
        }
        val done = fresh && s.optBoolean("gymDone")
        v.setTextViewText(R.id.gym_status, if (!fresh) "—" else if (done) "Done ✓" else "Not yet")
        val streak = s.optInt("gymStreak")
        v.setTextViewText(
            R.id.gym_streak,
            if (streak > 0) "🔥 $streak-week streak" else if (fresh) s.text("gymNudge", "Start a streak today") else "Open LifeOS to load today",
        )
        v.setTextViewText(R.id.gym_week, listOf(s.text("gymWeek", ""), if (fresh) s.text("steps", "") else "")
            .filter { it.isNotEmpty() }.joinToString(" · "))
        v.setTextViewText(R.id.gym_start, if (done) "Open Gym" else "Start workout")
    }
}

class QuickAddWidget : LifeWidget() {
    override val layout = R.layout.widget_quick
    override fun fill(context: Context, v: RemoteViews, s: JSONObject?, fresh: Boolean) {
        v.setOnClickPendingIntent(R.id.quick_payment, LifeWidgets.open(context, "payment"))
        v.setOnClickPendingIntent(R.id.quick_note, LifeWidgets.open(context, "note"))
        v.setOnClickPendingIntent(R.id.quick_usual, LifeWidgets.open(context, "usual"))
        v.setOnClickPendingIntent(R.id.quick_workout, LifeWidgets.open(context, "workout"))
    }
}
