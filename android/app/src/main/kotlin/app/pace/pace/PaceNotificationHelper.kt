package app.pace.pace

import android.Manifest
import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import java.util.Calendar

object PaceNotificationHelper {
    const val CHANNEL_ALERTS = "pace_budget_alerts"
    const val CHANNEL_REMINDERS = "pace_daily_reminders"
    const val CHANNEL_COACH = "pace_smart_coach"
    const val REMINDER_NOTIFICATION_ID = 9001
    private const val REMINDER_REQUEST_CODE = 9001
    private const val MORNING_REQUEST_CODE = 9101
    private const val DIGEST_REQUEST_CODE = 9102

    fun ensureChannels(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

        val alertsChannel = NotificationChannel(
            CHANNEL_ALERTS,
            "Budget alerts",
            NotificationManager.IMPORTANCE_DEFAULT
        ).apply {
            description = "Gentle nudges when a category nears or passes its limit."
        }

        val reminderChannel = NotificationChannel(
            CHANNEL_REMINDERS,
            "Daily reminder",
            NotificationManager.IMPORTANCE_LOW
        ).apply {
            description = "Calm daily reminder to log your spending."
        }

        val coachChannel = NotificationChannel(
            CHANNEL_COACH,
            "Smart Coach",
            NotificationManager.IMPORTANCE_DEFAULT
        ).apply {
            description = "Adaptive budget pace tips, morning brief, vault unlocks, and weekly digest."
        }

        manager.createNotificationChannel(alertsChannel)
        manager.createNotificationChannel(reminderChannel)
        manager.createNotificationChannel(coachChannel)
    }

    fun hasNotificationPermission(context: Context): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) return true
        return ContextCompat.checkSelfPermission(
            context,
            Manifest.permission.POST_NOTIFICATIONS
        ) == PackageManager.PERMISSION_GRANTED
    }

    fun showNotification(
        context: Context,
        channelId: String,
        id: Int,
        title: String,
        body: String,
        openAddExpense: Boolean = false,
        launchAction: String? = null
    ) {
        if (!hasNotificationPermission(context)) return
        ensureChannels(context)

        val intent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            if (launchAction != null) {
                putExtra(MainActivity.EXTRA_ACTION, launchAction)
            } else if (openAddExpense) {
                putExtra(MainActivity.EXTRA_ACTION, MainActivity.ACTION_ADD_EXPENSE)
            }
        }
        val pendingFlags = PendingIntent.FLAG_UPDATE_CURRENT or
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0
        val contentIntent = PendingIntent.getActivity(context, id, intent, pendingFlags)

        val notification = NotificationCompat.Builder(context, channelId)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setAutoCancel(true)
            .setContentIntent(contentIntent)
            .setPriority(
                if (channelId == CHANNEL_ALERTS) NotificationCompat.PRIORITY_DEFAULT
                else NotificationCompat.PRIORITY_LOW
            )
            .build()

        try {
            NotificationManagerCompat.from(context).notify(id, notification)
        } catch (_: SecurityException) {
            // Permission revoked mid-flight; ignore cleanly.
        }
    }

    fun scheduleDailyReminder(context: Context, hour: Int, minute: Int) {
        ensureChannels(context)
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val pending = reminderPendingIntent(context)

        val calendar = Calendar.getInstance().apply {
            set(Calendar.HOUR_OF_DAY, hour.coerceIn(0, 23))
            set(Calendar.MINUTE, minute.coerceIn(0, 59))
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
            if (timeInMillis <= System.currentTimeMillis()) {
                add(Calendar.DAY_OF_YEAR, 1)
            }
        }

        alarmManager.setInexactRepeating(
            AlarmManager.RTC_WAKEUP,
            calendar.timeInMillis,
            AlarmManager.INTERVAL_DAY,
            pending
        )
    }

    fun cancelDailyReminder(context: Context) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        alarmManager.cancel(reminderPendingIntent(context))
    }

    fun scheduleMorningBrief(context: Context, hour: Int, minute: Int) {
        ensureChannels(context)
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(context, PaceCoachReceiver::class.java).apply {
            putExtra(PaceCoachReceiver.EXTRA_TYPE, PaceCoachReceiver.TYPE_MORNING)
        }
        val flags = PendingIntent.FLAG_UPDATE_CURRENT or
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0
        val pending = PendingIntent.getBroadcast(context, MORNING_REQUEST_CODE, intent, flags)
        val calendar = Calendar.getInstance().apply {
            set(Calendar.HOUR_OF_DAY, hour.coerceIn(0, 23))
            set(Calendar.MINUTE, minute.coerceIn(0, 59))
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
            if (timeInMillis <= System.currentTimeMillis()) {
                add(Calendar.DAY_OF_YEAR, 1)
            }
        }
        alarmManager.setInexactRepeating(
            AlarmManager.RTC_WAKEUP,
            calendar.timeInMillis,
            AlarmManager.INTERVAL_DAY,
            pending
        )
    }

    fun cancelMorningBrief(context: Context) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(context, PaceCoachReceiver::class.java).apply {
            putExtra(PaceCoachReceiver.EXTRA_TYPE, PaceCoachReceiver.TYPE_MORNING)
        }
        val flags = PendingIntent.FLAG_UPDATE_CURRENT or
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0
        alarmManager.cancel(PendingIntent.getBroadcast(context, MORNING_REQUEST_CODE, intent, flags))
    }

    fun scheduleWeeklyDigest(context: Context, hour: Int = 18, minute: Int = 0) {
        ensureChannels(context)
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(context, PaceCoachReceiver::class.java).apply {
            putExtra(PaceCoachReceiver.EXTRA_TYPE, PaceCoachReceiver.TYPE_DIGEST)
        }
        val flags = PendingIntent.FLAG_UPDATE_CURRENT or
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0
        val pending = PendingIntent.getBroadcast(context, DIGEST_REQUEST_CODE, intent, flags)
        val calendar = Calendar.getInstance().apply {
            set(Calendar.DAY_OF_WEEK, Calendar.SUNDAY)
            set(Calendar.HOUR_OF_DAY, hour.coerceIn(0, 23))
            set(Calendar.MINUTE, minute.coerceIn(0, 59))
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
            if (timeInMillis <= System.currentTimeMillis()) {
                add(Calendar.WEEK_OF_YEAR, 1)
            }
        }
        alarmManager.setInexactRepeating(
            AlarmManager.RTC_WAKEUP,
            calendar.timeInMillis,
            AlarmManager.INTERVAL_DAY * 7L,
            pending
        )
    }

    fun cancelWeeklyDigest(context: Context) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(context, PaceCoachReceiver::class.java).apply {
            putExtra(PaceCoachReceiver.EXTRA_TYPE, PaceCoachReceiver.TYPE_DIGEST)
        }
        val flags = PendingIntent.FLAG_UPDATE_CURRENT or
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0
        alarmManager.cancel(PendingIntent.getBroadcast(context, DIGEST_REQUEST_CODE, intent, flags))
    }

    fun scheduleVaultUnlock(
        context: Context,
        requestCode: Int,
        triggerAtMs: Long,
        title: String,
        body: String
    ) {
        if (triggerAtMs <= System.currentTimeMillis()) return
        ensureChannels(context)
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(context, PaceCoachReceiver::class.java).apply {
            putExtra(PaceCoachReceiver.EXTRA_TYPE, PaceCoachReceiver.TYPE_VAULT)
            putExtra(PaceCoachReceiver.EXTRA_TITLE, title)
            putExtra(PaceCoachReceiver.EXTRA_BODY, body)
            putExtra(PaceCoachReceiver.EXTRA_NOTIF_ID, 9200 + (requestCode and 0x3FF))
        }
        val flags = PendingIntent.FLAG_UPDATE_CURRENT or
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0
        val pending = PendingIntent.getBroadcast(context, requestCode, intent, flags)
        alarmManager.set(AlarmManager.RTC_WAKEUP, triggerAtMs, pending)
    }

    fun cancelVaultUnlock(context: Context, requestCode: Int) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(context, PaceCoachReceiver::class.java).apply {
            putExtra(PaceCoachReceiver.EXTRA_TYPE, PaceCoachReceiver.TYPE_VAULT)
        }
        val flags = PendingIntent.FLAG_UPDATE_CURRENT or
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0
        alarmManager.cancel(PendingIntent.getBroadcast(context, requestCode, intent, flags))
    }

    private fun reminderPendingIntent(context: Context): PendingIntent {
        val intent = Intent(context, DailyReminderReceiver::class.java)
        val flags = PendingIntent.FLAG_UPDATE_CURRENT or
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0
        return PendingIntent.getBroadcast(context, REMINDER_REQUEST_CODE, intent, flags)
    }
}
