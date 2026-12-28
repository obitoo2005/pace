package app.pace.pace

import android.Manifest
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {

    companion object {
        const val CHANNEL = "app.pace.budget/platform"
        const val EXTRA_ACTION = "pace_launch_action"
        const val ACTION_ADD_EXPENSE = "add_expense"
        const val WIDGET_PREFS = "pace_widget_prefs"
        private const val REQ_POST_NOTIFICATIONS = 4021
    }

    private var pendingAction: String? = null
    private var methodChannel: MethodChannel? = null
    private var pendingPermissionResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        pendingAction = extractAction(intent)

        methodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).also { ch ->
            ch.setMethodCallHandler { call, result ->
                when (call.method) {
                    "getSdkInt" -> result.success(Build.VERSION.SDK_INT)

                    "getDynamicAccentColor" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                            try {
                                val argb = ContextCompat.getColor(
                                    this,
                                    android.R.color.system_accent1_600
                                )
                                result.success(argb)
                            } catch (_: Exception) {
                                result.success(null)
                            }
                        } else {
                            result.success(null)
                        }
                    }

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

                    "requestNotificationPermission" -> {
                        if (PaceNotificationHelper.hasNotificationPermission(this)) {
                            PaceNotificationHelper.ensureChannels(this)
                            result.success(true)
                        } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                            pendingPermissionResult?.success(false)
                            pendingPermissionResult = result
                            ActivityCompat.requestPermissions(
                                this,
                                arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                                REQ_POST_NOTIFICATIONS
                            )
                        } else {
                            result.success(true)
                        }
                    }

                    "showBudgetAlert" -> {
                        val id = call.argument<Int>("id") ?: 8001
                        val title = call.argument<String>("title") ?: "Pace"
                        val body = call.argument<String>("body") ?: ""
                        PaceNotificationHelper.showNotification(
                            context = this,
                            channelId = PaceNotificationHelper.CHANNEL_ALERTS,
                            id = id,
                            title = title,
                            body = body
                        )
                        result.success(null)
                    }

                    "scheduleDailyReminder" -> {
                        val hour = call.argument<Int>("hour") ?: 21
                        val minute = call.argument<Int>("minute") ?: 0
                        PaceNotificationHelper.scheduleDailyReminder(this, hour, minute)
                        result.success(null)
                    }

                    "cancelDailyReminder" -> {
                        PaceNotificationHelper.cancelDailyReminder(this)
                        result.success(null)
                    }

                    else -> result.notImplemented()
                }
            }
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == REQ_POST_NOTIFICATIONS) {
            val granted = PaceNotificationHelper.hasNotificationPermission(this)
            if (granted) PaceNotificationHelper.ensureChannels(this)
            pendingPermissionResult?.success(granted)
            pendingPermissionResult = null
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
