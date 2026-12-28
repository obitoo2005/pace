package app.pace.pace

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.Path
import android.graphics.Shader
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

            val sparkRaw = prefs.getString("sparklineCsv", "") ?: ""
            val sparkValues = sparkRaw.split(',')
                .mapNotNull { it.trim().toFloatOrNull() }
            if (sparkValues.size >= 2) {
                val bmp = renderSparkline(sparkValues, isOver)
                views.setImageViewBitmap(R.id.widget_sparkline, bmp)
                views.setViewVisibility(R.id.widget_sparkline, View.VISIBLE)
            } else {
                views.setViewVisibility(R.id.widget_sparkline, View.GONE)
            }

            val p1Title = prefs.getString("preset1Title", "") ?: ""
            val p1Amount = prefs.getFloat("preset1Amount", 0f).toDouble()
            val p1Cat = prefs.getString("preset1CatId", "") ?: ""
            val p1Display = prefs.getString("preset1Display", "") ?: ""

            val p2Title = prefs.getString("preset2Title", "") ?: ""
            val p2Amount = prefs.getFloat("preset2Amount", 0f).toDouble()
            val p2Cat = prefs.getString("preset2CatId", "") ?: ""
            val p2Display = prefs.getString("preset2Display", "") ?: ""

            val hasP1 = p1Title.isNotEmpty() && p1Amount > 0 && p1Display.isNotEmpty()
            val hasP2 = p2Title.isNotEmpty() && p2Amount > 0 && p2Display.isNotEmpty()
            views.setViewVisibility(
                R.id.widget_presets_row,
                if (hasP1 || hasP2) View.VISIBLE else View.GONE
            )

            if (hasP1) {
                views.setViewVisibility(R.id.widget_preset_1, View.VISIBLE)
                views.setTextViewText(R.id.widget_preset_1, "+ $p1Display")
                val intent = Intent(context, CaptureActionReceiver::class.java).apply {
                    action = CaptureActionReceiver.ACTION_WIDGET_QUICK_LOG
                    putExtra(CaptureActionReceiver.EXTRA_PRESET_TITLE, p1Title)
                    putExtra(CaptureActionReceiver.EXTRA_PRESET_AMOUNT, p1Amount)
                    putExtra(CaptureActionReceiver.EXTRA_PRESET_CAT_ID, p1Cat)
                    putExtra(CaptureActionReceiver.EXTRA_PRESET_DISPLAY, p1Display)
                }
                val pending = PendingIntent.getBroadcast(
                    context,
                    appWidgetId * 10 + 3,
                    intent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
                views.setOnClickPendingIntent(R.id.widget_preset_1, pending)
            } else {
                views.setViewVisibility(R.id.widget_preset_1, View.GONE)
            }

            if (hasP2) {
                views.setViewVisibility(R.id.widget_preset_2, View.VISIBLE)
                views.setTextViewText(R.id.widget_preset_2, "+ $p2Display")
                val intent = Intent(context, CaptureActionReceiver::class.java).apply {
                    action = CaptureActionReceiver.ACTION_WIDGET_QUICK_LOG
                    putExtra(CaptureActionReceiver.EXTRA_PRESET_TITLE, p2Title)
                    putExtra(CaptureActionReceiver.EXTRA_PRESET_AMOUNT, p2Amount)
                    putExtra(CaptureActionReceiver.EXTRA_PRESET_CAT_ID, p2Cat)
                    putExtra(CaptureActionReceiver.EXTRA_PRESET_DISPLAY, p2Display)
                }
                val pending = PendingIntent.getBroadcast(
                    context,
                    appWidgetId * 10 + 4,
                    intent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
                views.setOnClickPendingIntent(R.id.widget_preset_2, pending)
            } else {
                views.setViewVisibility(R.id.widget_preset_2, View.GONE)
            }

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

        private fun renderSparkline(values: List<Float>, isOver: Boolean): Bitmap {
            val w = 360
            val h = 72
            val bmp = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
            val canvas = Canvas(bmp)
            val maxV = (values.maxOrNull() ?: 1f).coerceAtLeast(1f)
            val padY = 10f
            val accent = if (isOver) Color.parseColor("#D67A72") else Color.parseColor("#7FB096")

            val linePath = Path()
            val fillPath = Path()
            values.forEachIndexed { idx, v ->
                val x = (idx.toFloat() / (values.size - 1).coerceAtLeast(1)) * (w - 14f) + 7f
                val y = (h - padY) - ((v / maxV).coerceIn(0f, 1f) * (h - padY * 2))
                if (idx == 0) {
                    linePath.moveTo(x, y)
                    fillPath.moveTo(x, h.toFloat())
                    fillPath.lineTo(x, y)
                } else {
                    linePath.lineTo(x, y)
                    fillPath.lineTo(x, y)
                }
            }
            fillPath.lineTo(w - 7f, h.toFloat())
            fillPath.close()

            val fillPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                shader = LinearGradient(
                    0f, 0f, 0f, h.toFloat(),
                    Color.argb(68, Color.red(accent), Color.green(accent), Color.blue(accent)),
                    Color.argb(0, Color.red(accent), Color.green(accent), Color.blue(accent)),
                    Shader.TileMode.CLAMP
                )
            }
            canvas.drawPath(fillPath, fillPaint)

            val strokePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = accent
                strokeWidth = 4.2f
                style = Paint.Style.STROKE
                strokeCap = Paint.Cap.ROUND
                strokeJoin = Paint.Join.ROUND
            }
            canvas.drawPath(linePath, strokePaint)

            val lastX = w - 7f
            val lastY = (h - padY) - ((values.last() / maxV).coerceIn(0f, 1f) * (h - padY * 2))
            val dotPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = accent }
            canvas.drawCircle(lastX, lastY, 6f, dotPaint)
            return bmp
        }
    }
}
