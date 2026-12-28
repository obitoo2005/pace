package app.pace.pace

import android.app.NotificationManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.widget.Toast
import org.json.JSONArray
import org.json.JSONObject

/**
 * Handles one-tap notification actions ([Log] / [Dismiss] on auto-captured
 * payments) and instant home-screen widget preset quick-log taps without
 * needing to wake the Flutter engine.
 */
class CaptureActionReceiver : BroadcastReceiver() {

    companion object {
        const val ACTION_APPROVE_CAPTURE = "app.pace.budget.ACTION_APPROVE_CAPTURE"
        const val ACTION_DISMISS_CAPTURE = "app.pace.budget.ACTION_DISMISS_CAPTURE"
        const val ACTION_WIDGET_QUICK_LOG = "app.pace.budget.ACTION_WIDGET_QUICK_LOG"

        const val EXTRA_CAPTURE_ID = "capture_id"
        const val EXTRA_NOTIF_ID = "notif_id"
        const val EXTRA_PRESET_TITLE = "preset_title"
        const val EXTRA_PRESET_AMOUNT = "preset_amount"
        const val EXTRA_PRESET_CAT_ID = "preset_cat_id"
        const val EXTRA_PRESET_DISPLAY = "preset_display"
    }

    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            ACTION_APPROVE_CAPTURE -> {
                val id = intent.getStringExtra(EXTRA_CAPTURE_ID) ?: return
                val notifId = intent.getIntExtra(EXTRA_NOTIF_ID, -1)
                moveCaptureToAutoLogged(context, id)
                cancelNotif(context, notifId)
                Toast.makeText(context, "Logged in Pace", Toast.LENGTH_SHORT).show()
            }

            ACTION_DISMISS_CAPTURE -> {
                val id = intent.getStringExtra(EXTRA_CAPTURE_ID) ?: return
                val notifId = intent.getIntExtra(EXTRA_NOTIF_ID, -1)
                removeCapture(context, id)
                cancelNotif(context, notifId)
            }

            ACTION_WIDGET_QUICK_LOG -> {
                val title = intent.getStringExtra(EXTRA_PRESET_TITLE) ?: return
                val amount = intent.getDoubleExtra(EXTRA_PRESET_AMOUNT, 0.0)
                val catId = intent.getStringExtra(EXTRA_PRESET_CAT_ID)
                val display = intent.getStringExtra(EXTRA_PRESET_DISPLAY) ?: title
                if (amount <= 0.0) return

                val nowMs = System.currentTimeMillis()
                val obj = JSONObject().apply {
                    put("id", "wlog_$nowMs")
                    put("packageName", context.packageName)
                    put("appLabel", "Widget")
                    put("title", title)
                    put("amount", amount)
                    put("isIncome", false)
                    put("timestampMs", nowMs)
                    if (!catId.isNullOrBlank()) put("categoryId", catId)
                    put("rawText", "Quick-logged from widget")
                }

                val existing = PaceNotificationListenerService.readJsonArray(
                    context,
                    PaceNotificationListenerService.KEY_AUTO_LOGGED
                )
                existing.put(obj)
                PaceNotificationListenerService.writeJsonArray(
                    context,
                    PaceNotificationListenerService.KEY_AUTO_LOGGED,
                    existing
                )
                Toast.makeText(context, "Logged $display", Toast.LENGTH_SHORT).show()
            }
        }
    }

    private fun moveCaptureToAutoLogged(context: Context, captureId: String) {
        val pending = PaceNotificationListenerService.readJsonArray(
            context,
            PaceNotificationListenerService.KEY_PENDING
        )
        val remaining = JSONArray()
        var found: JSONObject? = null
        for (i in 0 until pending.length()) {
            val item = pending.optJSONObject(i) ?: continue
            if (item.optString("id") == captureId) {
                found = item
            } else {
                remaining.put(item)
            }
        }
        PaceNotificationListenerService.writeJsonArray(
            context,
            PaceNotificationListenerService.KEY_PENDING,
            remaining
        )
        if (found != null) {
            val logged = PaceNotificationListenerService.readJsonArray(
                context,
                PaceNotificationListenerService.KEY_AUTO_LOGGED
            )
            logged.put(found)
            PaceNotificationListenerService.writeJsonArray(
                context,
                PaceNotificationListenerService.KEY_AUTO_LOGGED,
                logged
            )
        }
    }

    private fun removeCapture(context: Context, captureId: String) {
        val pending = PaceNotificationListenerService.readJsonArray(
            context,
            PaceNotificationListenerService.KEY_PENDING
        )
        val remaining = JSONArray()
        for (i in 0 until pending.length()) {
            val item = pending.optJSONObject(i) ?: continue
            if (item.optString("id") != captureId) {
                remaining.put(item)
            }
        }
        PaceNotificationListenerService.writeJsonArray(
            context,
            PaceNotificationListenerService.KEY_PENDING,
            remaining
        )
    }

    private fun cancelNotif(context: Context, notifId: Int) {
        if (notifId > 0) {
            val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            manager.cancel(notifId)
        }
    }
}
