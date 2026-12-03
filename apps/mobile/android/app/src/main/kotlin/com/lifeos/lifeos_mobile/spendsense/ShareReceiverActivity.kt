package com.lifeos.lifeos_mobile.spendsense

import com.lifeos.lifeos_mobile.MainActivity
import com.lifeos.lifeos_mobile.R

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Parcelable
import android.util.Log
import android.widget.Toast
import java.io.File

/**
 * Invisible entry point for "Share → SpendSense" with payment screenshots.
 * Apps' own "Share" buttons often send a picture (a banner or card) plus the
 * receipt as text; the text is saved next to the images as a .txt file so
 * Flutter reads both.
 *
 * Copies the shared image(s) into the app's private cache (the read grant on
 * the content:// URI only lasts while this activity is alive), then hands the
 * file paths to the single MainActivity, which opens the screenshot reader.
 * Images stay on the phone; text is read with on-device ML Kit.
 */
class ShareReceiverActivity : Activity() {

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val uris = sharedUris(intent)
        val text = sharedText(intent)
        if (uris.isEmpty() && text == null) {
            Toast.makeText(this, "Share an image of a payment to read it", Toast.LENGTH_SHORT).show()
            finish()
            return
        }
        Thread {
            val paths = ArrayList(uris.take(MAX_IMAGES).mapNotNull { copyToCache(this, it) })
            if (text != null) writeText(this, text)?.let { paths.add(it) }
            runOnUiThread {
                if (paths.isEmpty()) {
                    Toast.makeText(this, "Could not open the shared image", Toast.LENGTH_SHORT).show()
                } else {
                    startActivity(
                        Intent(this, MainActivity::class.java)
                            .setAction(ACTION_SHARED_IMAGES)
                            .putStringArrayListExtra(EXTRA_PATHS, ArrayList(paths))
                            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP),
                    )
                }
                finish()
            }
        }.start()
    }

    companion object {
        const val ACTION_SHARED_IMAGES = "com.lifeos.lifeos_mobile.spendsense.SHARED_IMAGES"
        const val EXTRA_PATHS = "shared_paths"
        private const val MAX_IMAGES = 10
        private const val MAX_BYTES = 25L * 1024 * 1024
        private const val MAX_TEXT = 20_000

        /** Subject + text sent with the share, or null when there is none. */
        fun sharedText(intent: Intent?): String? {
            intent ?: return null
            val subject = intent.getCharSequenceExtra(Intent.EXTRA_SUBJECT)?.toString()?.trim().orEmpty()
            val body = intent.getCharSequenceExtra(Intent.EXTRA_TEXT)?.toString()?.trim().orEmpty()
            val joined = when {
                subject.isEmpty() -> body
                body.isEmpty() || body.contains(subject) -> if (body.isEmpty()) subject else body
                else -> "$subject\n$body"
            }
            return joined.takeIf { it.isNotBlank() }?.take(MAX_TEXT)
        }

        /** Saves shared text as cache/shared/text-*.txt (never logged). */
        fun writeText(ctx: Context, text: String): String? = try {
            val dir = File(ctx.cacheDir, "shared").apply { mkdirs() }
            val out = File(dir, "text-${System.nanoTime()}.txt")
            out.writeText(text)
            out.absolutePath
        } catch (e: Exception) {
            Log.w("SpendSense", "shared text save failed: ${e.javaClass.simpleName}")
            null
        }

        fun sharedUris(intent: Intent?): List<Uri> {
            intent ?: return emptyList()
            val out = ArrayList<Uri>()
            when (intent.action) {
                Intent.ACTION_SEND -> streamExtra(intent)?.let { out.add(it) }
                Intent.ACTION_SEND_MULTIPLE -> out.addAll(streamListExtra(intent))
            }
            if (out.isEmpty()) {
                val clip = intent.clipData
                if (clip != null) for (i in 0 until clip.itemCount) clip.getItemAt(i).uri?.let { out.add(it) }
            }
            return out.distinct()
        }

        @Suppress("DEPRECATION")
        private fun streamExtra(intent: Intent): Uri? =
            if (Build.VERSION.SDK_INT >= 33) intent.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java)
            else intent.getParcelableExtra<Parcelable>(Intent.EXTRA_STREAM) as? Uri

        @Suppress("DEPRECATION")
        private fun streamListExtra(intent: Intent): List<Uri> =
            if (Build.VERSION.SDK_INT >= 33) intent.getParcelableArrayListExtra(Intent.EXTRA_STREAM, Uri::class.java) ?: emptyList()
            else intent.getParcelableArrayListExtra<Parcelable>(Intent.EXTRA_STREAM)?.mapNotNull { it as? Uri } ?: emptyList()

        /** Copies one shared image into cache/shared/. Old copies are cleaned up first. */
        fun copyToCache(ctx: Context, uri: Uri): String? {
            return try {
                val dir = File(ctx.cacheDir, "shared").apply { mkdirs() }
                val cutoff = System.currentTimeMillis() - 24 * 3600_000L
                dir.listFiles()?.forEach { if (it.lastModified() < cutoff) it.delete() }
                val type = ctx.contentResolver.getType(uri) ?: ""
                if (type.isNotEmpty() && !type.startsWith("image/")) return null
                val ext = when {
                    type.endsWith("png") -> "png"
                    type.endsWith("webp") -> "webp"
                    else -> "jpg"
                }
                val out = File(dir, "shot-${System.nanoTime()}.$ext")
                var total = 0L
                ctx.contentResolver.openInputStream(uri)?.use { input ->
                    out.outputStream().use { o ->
                        val buf = ByteArray(64 * 1024)
                        while (true) {
                            val n = input.read(buf)
                            if (n < 0) break
                            total += n
                            if (total > MAX_BYTES) throw IllegalStateException("too large")
                            o.write(buf, 0, n)
                        }
                    }
                } ?: return null
                if (total == 0L) { out.delete(); return null }
                out.absolutePath
            } catch (e: Exception) {
                Log.w("SpendSense", "shared image copy failed: ${e.javaClass.simpleName}")
                null
            }
        }
    }
}
