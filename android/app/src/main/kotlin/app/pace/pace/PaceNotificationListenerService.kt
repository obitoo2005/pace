package app.pace.pace

import android.app.Notification
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import androidx.core.app.NotificationCompat
import org.json.JSONArray
import org.json.JSONObject
import java.util.Locale

/**
 * Watches ONLY user-whitelisted wallet/banking apps strictly on-device,
 * parses payment notifications with regex, queues them locally, and posts
 * a calm one-tap [Log] / [Dismiss] notification.
 */
class PaceNotificationListenerService : NotificationListenerService() {

    companion object {
        const val PREFS = "pace_capture_prefs"
        const val KEY_ENABLED = "auto_capture_enabled"
        const val KEY_PACKAGES = "watched_packages"
        const val KEY_PENDING = "pending_captures_json"
        const val KEY_AUTO_LOGGED = "auto_logged_json"
        private const val KEY_LAST_SIG = "last_sig"
        private const val KEY_LAST_TS = "last_ts"

        val DEFAULT_PAYMENT_PACKAGES = setOf(
            "com.google.android.apps.walletnfcrel", // Google Wallet
            "com.google.android.apps.nbu.paisa.user", // Google Pay
            "com.transferwise.android", // Wise
            "com.revolut.revolut", // Revolut
            "com.paypal.android.p2pmobile", // PayPal
            "com.squareup.cash", // Cash App
            "com.venmo", // Venmo
            "co.monzo.android", // Monzo
            "de.number26.android", // N26
            "com.chase.sig.android", // Chase
            "com.sadapay.app", // SadaPay
            "com.nayapay.app", // NayaPay
            "pk.com.telenor.phoenix", // Easypaisa
            "com.techlogix.mobilinkcustomer", // JazzCash
            "com.hbl.android.hblmobilebanking", // HBL
            "com.meezan.meezanbanking", // Meezan
            "com.google.android.apps.messaging", // Google Messages (bank SMS)
            "com.samsung.android.messaging" // Samsung Messages (bank SMS)
        )

        fun getWatchedPackages(context: Context): Set<String> {
            val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            return prefs.getStringSet(KEY_PACKAGES, null) ?: DEFAULT_PAYMENT_PACKAGES
        }

        fun setWatchedPackages(context: Context, packages: Set<String>) {
            context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                .edit()
                .putStringSet(KEY_PACKAGES, packages)
                .apply()
        }

        fun readJsonArray(context: Context, key: String): JSONArray {
            val raw = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                .getString(key, "[]") ?: "[]"
            return try {
                JSONArray(raw)
            } catch (_: Exception) {
                JSONArray()
            }
        }

        fun writeJsonArray(context: Context, key: String, arr: JSONArray) {
            context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                .edit()
                .putString(key, arr.toString())
                .apply()
        }
    }

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        if (sbn == null) return
        val pkg = sbn.packageName ?: return
        if (pkg == packageName) return

        val prefs = getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        if (!prefs.getBoolean(KEY_ENABLED, false)) return

        val watched = getWatchedPackages(this)
        if (!watched.contains(pkg)) return

        val extras = sbn.notification.extras ?: return
        val title = extras.getCharSequence(Notification.EXTRA_TITLE)?.toString() ?: ""
        val bigText = extras.getCharSequence(Notification.EXTRA_BIG_TEXT)?.toString()
        val text = bigText ?: extras.getCharSequence(Notification.EXTRA_TEXT)?.toString() ?: ""
        if (title.isBlank() && text.isBlank()) return

        val parsed = PaymentParser.parse(title, text) ?: return

        // Deduplicate identical notifications posted within 60 seconds.
        val sig = "$pkg|${parsed.amount}|${parsed.title.lowercase(Locale.US)}"
        val nowMs = System.currentTimeMillis()
        val lastSig = prefs.getString(KEY_LAST_SIG, "")
        val lastTs = prefs.getLong(KEY_LAST_TS, 0L)
        if (sig == lastSig && nowMs - lastTs < 60_000L) return
        prefs.edit()
            .putString(KEY_LAST_SIG, sig)
            .putLong(KEY_LAST_TS, nowMs)
            .apply()

        val appLabel = try {
            val info = packageManager.getApplicationInfo(pkg, PackageManager.GET_META_DATA)
            packageManager.getApplicationLabel(info).toString()
        } catch (_: Exception) {
            "Payment app"
        }

        val captureId = "cap_$nowMs"
        val obj = JSONObject().apply {
            put("id", captureId)
            put("packageName", pkg)
            put("appLabel", appLabel)
            put("title", parsed.title)
            put("amount", parsed.amount)
            put("isIncome", parsed.isIncome)
            put("timestampMs", nowMs)
            if (parsed.currencyHint != null) put("currencyHint", parsed.currencyHint)
            put("rawText", "$title — $text".take(200))
        }

        val pending = readJsonArray(this, KEY_PENDING)
        val trimmed = JSONArray()
        trimmed.put(obj)
        for (i in 0 until minOf(pending.length(), 29)) {
            trimmed.put(pending.get(i))
        }
        writeJsonArray(this, KEY_PENDING, trimmed)

        showCaptureNotification(captureId, parsed, appLabel)
    }

    private fun showCaptureNotification(
        captureId: String,
        parsed: ParsedPayment,
        appLabel: String
    ) {
        if (!PaceNotificationHelper.hasNotificationPermission(this)) return
        PaceNotificationHelper.ensureChannels(this)

        val amountFmt = if (parsed.amount == parsed.amount.toLong().toDouble()) {
            parsed.amount.toLong().toString()
        } else {
            String.format(Locale.US, "%.2f", parsed.amount)
        }
        val curr = parsed.currencyHint?.let { "$it " } ?: ""
        val verb = if (parsed.isIncome) "Received" else "Detected"
        val notifId = captureId.hashCode().let { if (it == 0) 9301 else kotlin.math.abs(it % 100000) + 9300 }

        val logIntent = Intent(this, CaptureActionReceiver::class.java).apply {
            action = CaptureActionReceiver.ACTION_APPROVE_CAPTURE
            putExtra(CaptureActionReceiver.EXTRA_CAPTURE_ID, captureId)
            putExtra(CaptureActionReceiver.EXTRA_NOTIF_ID, notifId)
        }
        val logPending = PendingIntent.getBroadcast(
            this,
            notifId * 2,
            logIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val dismissIntent = Intent(this, CaptureActionReceiver::class.java).apply {
            action = CaptureActionReceiver.ACTION_DISMISS_CAPTURE
            putExtra(CaptureActionReceiver.EXTRA_CAPTURE_ID, captureId)
            putExtra(CaptureActionReceiver.EXTRA_NOTIF_ID, notifId)
        }
        val dismissPending = PendingIntent.getBroadcast(
            this,
            notifId * 2 + 1,
            dismissIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val openIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
            putExtra(MainActivity.EXTRA_ACTION, "open_captures")
        }
        val openPending = PendingIntent.getActivity(
            this,
            notifId,
            openIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val notification = NotificationCompat.Builder(this, PaceNotificationHelper.CHANNEL_ALERTS)
            .setSmallIcon(R.drawable.ic_tile_pace)
            .setContentTitle("$verb $curr$amountFmt · ${parsed.title}")
            .setContentText("From $appLabel · Tap to review in Pace")
            .setContentIntent(openPending)
            .setAutoCancel(true)
            .addAction(0, "Log", logPending)
            .addAction(0, "Dismiss", dismissPending)
            .setPriority(NotificationCompat.PRIORITY_DEFAULT)
            .build()

        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        manager.notify(notifId, notification)
    }
}
