package app.pace.pace

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class DailyReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        PaceNotificationHelper.showNotification(
            context = context,
            channelId = PaceNotificationHelper.CHANNEL_REMINDERS,
            id = PaceNotificationHelper.REMINDER_NOTIFICATION_ID,
            title = "Pace",
            body = "Log today's spending in a few taps.",
            openAddExpense = true
        )
    }
}
