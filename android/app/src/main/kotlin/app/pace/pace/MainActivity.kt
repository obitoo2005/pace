package app.pace.pace

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {

    companion object {
        const val CHANNEL = "app.pace.budget/platform"
        const val EXTRA_ACTION = "pace_launch_action"
        const val ACTION_ADD_EXPENSE = "add_expense"
        const val WIDGET_PREFS = "pace_widget_prefs"
    }

    private var pendingAction: String? = null
    private var methodChannel: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        pendingAction = extractAction(intent)

        methodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).also { ch ->
            ch.setMethodCallHandler { call, result ->
                when (call.method) {
                    "getSdkInt" -> result.success(Build.VERSION.SDK_INT)

                    "consumeLaunchAction" -> {
                        val action = pendingAction
                        pendingAction = null
                        result.success(action)
                    }

                    "updateWidget" -> {
                        val monthLabel = call.argument<String>("monthLabel") ?: "Month"
                        val remainingText = call.argument<String>("remainingText") ?: "\$0"
                        val subtitleText = call.argument<String>("subtitleText") ?: "left this month"
                        val dailyText = call.argument<String>("dailyText") ?: ""
                        val progressPercent = call.argument<Int>("progressPercent") ?: 0
                        val isOver = call.argument<Boolean>("isOver") ?: false

                        getSharedPreferences(WIDGET_PREFS, Context.MODE_PRIVATE)
                            .edit()
                            .putString("monthLabel", monthLabel)
                            .putString("remainingText", remainingText)
                            .putString("subtitleText", subtitleText)
                            .putString("dailyText", dailyText)
                            .putInt("progressPercent", progressPercent.coerceIn(0, 100))
                            .putBoolean("isOver", isOver)
                            .apply()

                        refreshAllWidgets()
                        result.success(null)
                    }

                    else -> result.notImplemented()
                }
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val action = extractAction(intent)
        if (action != null) {
            if (methodChannel != null) {
                methodChannel?.invokeMethod("onShortcutAction", action)
            } else {
                pendingAction = action
            }
        }
    }

    private fun extractAction(intent: Intent?): String? {
        if (intent == null) return null
        val extra = intent.getStringExtra(EXTRA_ACTION)
        if (extra == ACTION_ADD_EXPENSE) return ACTION_ADD_EXPENSE
        if (intent.action == "app.pace.budget.ACTION_ADD_EXPENSE") return ACTION_ADD_EXPENSE
        return null
    }

    private fun refreshAllWidgets() {
        val manager = AppWidgetManager.getInstance(this)
        val ids = manager.getAppWidgetIds(
            ComponentName(this, PaceBudgetWidgetProvider::class.java)
        )
        if (ids.isNotEmpty()) {
            val updateIntent = Intent(this, PaceBudgetWidgetProvider::class.java).apply {
                action = AppWidgetManager.ACTION_APPWIDGET_UPDATE
                putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, ids)
            }
            sendBroadcast(updateIntent)
        }
    }
}
