package com.lifeos.lifeos_mobile.spendsense

import com.lifeos.lifeos_mobile.MainActivity
import com.lifeos.lifeos_mobile.R

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject
import java.io.File

/**
 * Durable on-device queue of captured events (SMS, notifications, banner
 * category taps). The SMS receiver and notification listener write here even
 * when Flutter is not running; Flutter drains it on start/resume. Stored in
 * app-private storage only; never logged.
 */
object EventStore {
    private const val FILE = "pending_events.jsonl"
    private const val MAX_EVENTS = 2000
    private val lock = Any()

    private fun file(ctx: Context) = File(ctx.applicationContext.filesDir, FILE)

    fun append(ctx: Context, event: JSONObject) {
        synchronized(lock) {
            val f = file(ctx)
            val lines = if (f.exists()) f.readLines().filter { it.isNotBlank() }.toMutableList() else mutableListOf()
            lines.add(event.toString())
            // Bound the queue; oldest events drop first if the app is never opened.
            val trimmed = if (lines.size > MAX_EVENTS) lines.takeLast(MAX_EVENTS) else lines
            f.writeText(trimmed.joinToString("\n") + "\n")
        }
        EventBus.notifyAvailable()
    }

    fun drain(ctx: Context): List<JSONObject> {
        synchronized(lock) {
            val f = file(ctx)
            if (!f.exists()) return emptyList()
            val out = f.readLines().filter { it.isNotBlank() }.mapNotNull {
                try { JSONObject(it) } catch (_: Exception) { null }
            }
            f.delete()
            return out
        }
    }

    fun pendingCount(ctx: Context): Int = synchronized(lock) {
        val f = file(ctx)
        if (!f.exists()) 0 else f.readLines().count { it.isNotBlank() }
    }

    fun oldestTimestamp(ctx: Context): Long? = synchronized(lock) {
        val f = file(ctx)
        if (!f.exists()) return null
        f.readLines().firstOrNull { it.isNotBlank() }?.let {
            try { JSONObject(it).optLong("capturedAt", 0L).takeIf { t -> t > 0 } } catch (_: Exception) { null }
        }
    }

    fun smsEvent(sender: String, body: String, timestamp: Long): JSONObject = JSONObject()
        .put("type", "sms").put("sender", sender).put("body", body).put("timestamp", timestamp)
        .put("hash", QuickParser.smsHash(sender, body)).put("capturedAt", System.currentTimeMillis())

    fun notificationEvent(pkg: String, title: String, text: String, whenMillis: Long): JSONObject = JSONObject()
        .put("type", "notification").put("package", pkg).put("title", title).put("text", text)
        .put("timestamp", whenMillis).put("hash", QuickParser.notificationHash(pkg, title, text, whenMillis))
        .put("capturedAt", System.currentTimeMillis())

    fun categoryHint(hash: String, categoryId: Int): JSONObject = JSONObject()
        .put("type", "category_hint").put("hash", hash).put("categoryId", categoryId)
        .put("capturedAt", System.currentTimeMillis())

    fun toMap(o: JSONObject): Map<String, Any?> {
        val m = HashMap<String, Any?>()
        for (k in o.keys()) {
            val v = o.get(k)
            m[k] = when (v) {
                JSONObject.NULL -> null
                is JSONArray -> (0 until v.length()).map { v.get(it) }
                else -> v
            }
        }
        return m
    }
}

/** Configuration pushed from Flutter (banner prefs, categories, merchant memory). */
object NativeConfig {
    private const val PREFS = "spendsense_native"

    private fun prefs(ctx: Context) = ctx.applicationContext.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    fun setBannerConfig(ctx: Context, enabled: Boolean, durationMs: Long, respectDnd: Boolean, hideAmounts: Boolean, categories: List<Pair<Int, String>>) {
        val arr = JSONArray()
        categories.forEach { arr.put(JSONObject().put("id", it.first).put("name", it.second)) }
        prefs(ctx).edit()
            .putBoolean("banner_enabled", enabled)
            .putLong("banner_duration", durationMs)
            .putBoolean("respect_dnd", respectDnd)
            .putBoolean("hide_amounts", hideAmounts)
            .putString("categories", arr.toString())
            .apply()
    }

    fun bannerEnabled(ctx: Context) = prefs(ctx).getBoolean("banner_enabled", true)

    /**
     * False when the partner app (SpendSense / LifeOS) on this phone reads
     * payments instead; Drive sync then brings them here. Default: on.
     */
    fun setCaptureEnabled(ctx: Context, enabled: Boolean) {
        prefs(ctx).edit().putBoolean("capture_enabled", enabled).apply()
    }

    fun captureEnabled(ctx: Context) = prefs(ctx).getBoolean("capture_enabled", true)
    fun bannerDuration(ctx: Context) = prefs(ctx).getLong("banner_duration", 8000L).coerceIn(3000L, 60000L)
    fun respectDnd(ctx: Context) = prefs(ctx).getBoolean("respect_dnd", true)
    fun hideAmounts(ctx: Context) = prefs(ctx).getBoolean("hide_amounts", false)

    fun categories(ctx: Context): List<Pair<Int, String>> {
        val s = prefs(ctx).getString("categories", null) ?: return emptyList()
        return try {
            val arr = JSONArray(s)
            (0 until arr.length()).map { arr.getJSONObject(it).let { o -> o.getInt("id") to o.getString("name") } }
        } catch (_: Exception) { emptyList() }
    }

    fun setMerchantCategories(ctx: Context, map: Map<String, String>) {
        File(ctx.applicationContext.filesDir, "merchant_categories.json").writeText(JSONObject(map).toString())
    }

    fun categoryForMerchant(ctx: Context, merchant: String?): String? {
        if (merchant.isNullOrBlank()) return null
        val f = File(ctx.applicationContext.filesDir, "merchant_categories.json")
        if (!f.exists()) return null
        return try {
            val o = JSONObject(f.readText())
            val key = QuickParser.merchantKey(merchant)
            if (o.has(key)) o.getString(key) else null
        } catch (_: Exception) { null }
    }
}

/** Bridges "new events" signals to Flutter when an engine is attached. */
object EventBus {
    @Volatile var listener: (() -> Unit)? = null
    fun notifyAvailable() {
        val l = listener ?: return
        android.os.Handler(android.os.Looper.getMainLooper()).post { l() }
    }
}
