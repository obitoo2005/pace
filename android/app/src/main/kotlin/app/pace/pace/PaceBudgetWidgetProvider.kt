package app.pace.pace

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.view.View
import android.widget.RemoteViews

class PaceBudgetWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (appWidgetId in appWidgetIds) {
            updateAppWidget(context, appWidgetManager, appWidgetId)
        }
    }

    companion object {
        fun updateAppWidget(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetId: Int
        ) {
            val prefs = context.getSharedPreferences(MainActivity.WIDGET_PREFS, Context.MODE_PRIVATE)
            val monthLabel = prefs.getString("monthLabel", "Pace") ?: "Pace"
            val remainingText = prefs.getString("remainingText", "—") ?: "—"
            val subtitleText = prefs.getString("subtitleText", "Open to start budgeting") ?: ""
            val dailyText = prefs.getString("dailyText", "") ?: ""
            val progressPercent = prefs.getInt("progressPercent", 0).coerceIn(0, 100)
            val isOver = prefs.getBoolean("isOver", false)

            val views = RemoteViews(context.packageName, R.layout.pace_widget)
            views.setTextViewText(R.id.widget_month, monthLabel.uppercase())
            views.setTextViewText(R.id.widget_remaining, remainingText)
            views.setTextViewText(R.id.widget_subtitle, subtitleText)
            views.setTextViewText(R.id.widget_daily, dailyText)
            views.setViewVisibility(R.id.widget_daily, if (dailyText.isNotEmpty()) View.VISIBLE else View.GONE)

            views.setViewVisibility(R.id.widget_progress, if (isOver) View.GONE else View.VISIBLE)
            views.setViewVisibility(R.id.widget_progress_over, if (isOver) View.VISIBLE else View.GONE)
            views.setProgressBar(R.id.widget_progress, 100, progressPercent, false)
            views.setProgressBar(R.id.widget_progress_over, 100, 100, false)

            val openIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
            }
            val openPending = PendingIntent.getActivity(
                context,
                appWidgetId * 2,
                openIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.widget_root, openPending)

            val addIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
                putExtra(MainActivity.EXTRA_ACTION, MainActivity.ACTION_ADD_EXPENSE)
            }
            val addPending = PendingIntent.getActivity(
                context,
                appWidgetId * 2 + 1,
                addIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.widget_add_btn, addPending)

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
