package com.lifeos.lifeos_mobile.spendsense

import com.lifeos.lifeos_mobile.MainActivity
import com.lifeos.lifeos_mobile.R

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.provider.Telephony

/**
 * Receives incoming SMS. Only messages that look like completed money
 * movements are queued (personal SMS are never stored). Works while the app
 * is in the background or its process was killed by the system, but NOT
 * after a user "Force stop" (Android blocks all broadcasts until next launch).
 */
class SmsReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Telephony.Sms.Intents.SMS_RECEIVED_ACTION) return
        val messages = try {
            Telephony.Sms.Intents.getMessagesFromIntent(intent)
        } catch (_: Exception) { null } ?: return
        if (messages.isEmpty()) return
        // Concatenate multipart messages per sender.
        val bySender = LinkedHashMap<String, StringBuilder>()
        var ts = System.currentTimeMillis()
        for (m in messages) {
            if (m == null) continue
            val sender = m.displayOriginatingAddress ?: m.originatingAddress ?: continue
            bySender.getOrPut(sender) { StringBuilder() }.append(m.displayMessageBody ?: m.messageBody ?: "")
            if (m.timestampMillis > 0) ts = m.timestampMillis
        }
        for ((sender, sb) in bySender) {
            handle(context, sender, sb.toString(), ts)
        }
    }

    companion object {
        /** Shared by the receiver and tests. Returns true when queued. */
        fun handle(context: Context, sender: String, body: String, timestamp: Long): Boolean {
            if (!NativeConfig.captureEnabled(context)) return false
            val payment = QuickParser.looksFinancial(body)
            // Card statements / due reminders are not payments but keep card bills up to date.
            if (!payment && !QuickParser.looksCardBill(body)) return false
            val event = EventStore.smsEvent(sender, body, timestamp)
            EventStore.append(context, event)
            Diagnostics.mark(context, "last_captured_at", "sms")
            if (payment) QuickParser.parse(body, sender)?.let { q ->
                BannerManager.show(context, q, event.getString("hash"), sourceLabel = q.bank)
            }
            ReminderWorker.schedule(context)
            return true
        }
    }
}
