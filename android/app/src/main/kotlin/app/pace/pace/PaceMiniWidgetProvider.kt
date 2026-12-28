package app.pace.pace

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.widget.RemoteViews
import kotlin.math.cos
import kotlin.math.roundToInt
import kotlin.math.sin

/**
 * Compact 2x1 obsidian dot-matrix companion widget matching launcher icon 05
 * (12-dot pace ring + remaining amount + one-tap + logger).
 */
class PaceMiniWidgetProvider : AppWidgetProvider() {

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
            val remaining = prefs.getString("remainingText", "—") ?: "—"
            val isOver = prefs.getBoolean("isOver", false)
            val pct = prefs.getInt("progressPercent", 0).coerceIn(0, 100)

            val views = RemoteViews(context.packageName, R.layout.pace_mini_widget)
            views.setTextViewText(R.id.mini_widget_amount, remaining)
            views.setTextViewText(
                R.id.mini_widget_label,
                if (isOver) "over budget" else "left · $pct%"
            )
            views.setImageViewBitmap(R.id.mini_widget_ring, renderDotRing(pct, isOver))

            val openIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
            }
            val openPending = PendingIntent.getActivity(
                context,
                appWidgetId * 10 + 1,
                openIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.mini_widget_root, openPending)

            val addIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
                putExtra(MainActivity.EXTRA_ACTION, MainActivity.ACTION_ADD_EXPENSE)
            }
            val addPending = PendingIntent.getActivity(
                context,
                appWidgetId * 10 + 2,
                addIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.mini_widget_add, addPending)

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }

        private fun renderDotRing(percent: Int, isOver: Boolean): Bitmap {
            val size = 128
            val bmp = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
            val canvas = Canvas(bmp)
            val cx = size / 2f
            val cy = size / 2f
            val radius = size * 0.36f
            val litCount = ((percent / 100f) * 12f).roundToInt().coerceIn(0, 12)
            val activeColor = if (isOver) Color.parseColor("#D67A72") else Color.parseColor("#7FB096")
            val dimColor = Color.parseColor("#2A312D")
            val ivoryColor = Color.parseColor("#F4F1EA")
            val paint = Paint(Paint.ANTI_ALIAS_FLAG)

            for (i in 0 until 12) {
                val angle = Math.toRadians(-90.0 + i * 30.0)
                val x = cx + (radius * cos(angle)).toFloat()
                val y = cy + (radius * sin(angle)).toFloat()
                if (i == litCount.coerceAtMost(11) && litCount > 0) {
                    paint.color = ivoryColor
                    canvas.drawCircle(x, y, 7.6f, paint)
                } else if (i < litCount) {
                    paint.color = activeColor
                    canvas.drawCircle(x, y, 5.8f, paint)
                } else {
                    paint.color = dimColor
                    canvas.drawCircle(x, y, 5.0f, paint)
                }
            }
            return bmp
        }
    }
}
