package app.pace.pace

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * Handles scheduled offline Smart Coach notifications:
 * Morning Safe-to-Spend Brief, Weekly Sunday Digest, and
 * one-shot Cooling-Off Vault unlock reminders.
 */
class PaceCoachReceiver : BroadcastReceiver() {

    companion object {
        const val EXTRA_TYPE = "coach_type"
        const val EXTRA_TITLE = "coach_title"
        const val EXTRA_BODY = "coach_body"
        const val EXTRA_NOTIF_ID = "coach_notif_id"

        const val TYPE_MORNING = "morning"
        const val TYPE_DIGEST = "digest"
        const val TYPE_VAULT = "vault"
    }

    override fun onReceive(context: Context, intent: Intent?) {
        val type = intent?.getStringExtra(EXTRA_TYPE) ?: return
        when (type) {
            TYPE_MORNING -> {
                val prefs = context.getSharedPreferences(MainActivity.WIDGET_PREFS, Context.MODE_PRIVATE)
                val daily = prefs.getString("dailyText", "") ?: ""
                val remaining = prefs.getString("remainingText", "") ?: ""
                val isOver = prefs.getBoolean("isOver", false)
                val body = when {
                    daily.isNotEmpty() -> if (isOver) "Over budget · $daily" else "Morning — $daily"
                    remaining.isNotEmpty() -> "Morning — $remaining left this cycle."
                    else -> "Morning — check today's safe-to-spend pace."
                }
                PaceNotificationHelper.showNotification(
                    context = context,
                    channelId = PaceNotificationHelper.CHANNEL_COACH,
                    id = 9101,
                    title = "Pace Morning Brief",
                    body = body
                )
            }

            TYPE_DIGEST -> {
                val prefs = context.getSharedPreferences(MainActivity.WIDGET_PREFS, Context.MODE_PRIVATE)
                val remaining = prefs.getString("remainingText", "") ?: ""
                val subtitle = prefs.getString("subtitleText", "left this month") ?: ""
                val body = if (remaining.isNotEmpty()) {
                    "$remaining $subtitle — tap to review your weekly wrap and tips."
                } else {
                    "Your calm Sunday spending wrap is ready inside Pace."
                }
                PaceNotificationHelper.showNotification(
                    context = context,
                    channelId = PaceNotificationHelper.CHANNEL_COACH,
                    id = 9102,
                    title = "Weekly Pace Digest",
                    body = body
                )
            }

            TYPE_VAULT -> {
                val title = intent.getStringExtra(EXTRA_TITLE) ?: "Cooling-Off ready"
                val body = intent.getStringExtra(EXTRA_BODY)
                    ?: "48h pause finished — skip it to bank the savings?"
                val notifId = intent.getIntExtra(EXTRA_NOTIF_ID, 9200)
                PaceNotificationHelper.showNotification(
                    context = context,
                    channelId = PaceNotificationHelper.CHANNEL_COACH,
                    id = notifId,
                    title = title,
                    body = body,
                    launchAction = "open_vault"
                )
            }
        }
    }
}
