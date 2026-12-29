package app.pace.pace

import android.Manifest
import android.app.Activity
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.location.Location
import android.location.LocationManager
import android.net.Uri
import android.nfc.NdefMessage
import android.nfc.NdefRecord
import android.nfc.NfcAdapter
import android.nfc.Tag
import android.nfc.tech.Ndef
import android.nfc.tech.NdefFormatable
import android.app.PendingIntent
import android.os.Build
import android.provider.Settings
import android.speech.RecognizerIntent
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import java.io.File
import java.io.FileOutputStream
import kotlin.math.sqrt

class MainActivity : FlutterFragmentActivity(), SensorEventListener {

    companion object {
        const val CHANNEL = "app.pace.budget/platform"
        const val EXTRA_ACTION = "pace_launch_action"
        const val ACTION_ADD_EXPENSE = "add_expense"
        const val WIDGET_PREFS = "pace_widget_prefs"
        private const val REQ_POST_NOTIFICATIONS = 4021
        private const val REQ_VOICE_INPUT = 4022
        private const val REQ_COARSE_LOCATION = 4023
        private const val SHAKE_THRESHOLD = 14.2f
        private const val SHAKE_COOLDOWN_MS = 1200L
        private val ICON_ALIASES = listOf(
            "app.pace.pace.LauncherDotRing",
            "app.pace.pace.LauncherObsidianRing",
            "app.pace.pace.LauncherPebble",
            "app.pace.pace.LauncherPLoop",
            "app.pace.pace.LauncherMoonSlice",
        )
    }

    private var pendingAction: String? = null
    private var pendingPayload: String? = null
    private var methodChannel: MethodChannel? = null
    private var pendingPermissionResult: MethodChannel.Result? = null
    private var pendingLocationResult: MethodChannel.Result? = null
    private var pendingVoiceResult: MethodChannel.Result? = null

    private var sensorManager: SensorManager? = null
    private var accelerometer: Sensor? = null
    private var lastShakeMs = 0L

    private var nfcAdapter: NfcAdapter? = null
    private var pendingNfcWriteUri: String? = null
    private var pendingNfcWriteResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        handleIncomingIntent(intent, emitLive = false)

        sensorManager = getSystemService(Context.SENSOR_SERVICE) as? SensorManager
        accelerometer = sensorManager?.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
        nfcAdapter = NfcAdapter.getDefaultAdapter(this)

        methodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).also { ch ->
            ch.setMethodCallHandler { call, result ->
                when (call.method) {
                    "getAppVersion" -> result.success(packageManager.getPackageInfo(packageName, 0).versionName)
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
                        val payload = pendingPayload
                        pendingAction = null
                        pendingPayload = null
                        if (action != null) {
                            result.success(mapOf("action" to action, "payload" to payload))
                        } else {
                            result.success(null)
                        }
                    }

                    "updateWidget" -> {
                        val monthLabel = call.argument<String>("monthLabel") ?: "Month"
                        val remainingText = call.argument<String>("remainingText") ?: "\$0"
                        val subtitleText = call.argument<String>("subtitleText") ?: "left this month"
                        val dailyText = call.argument<String>("dailyText") ?: ""
                        val progressPercent = call.argument<Int>("progressPercent") ?: 0
                        val isOver = call.argument<Boolean>("isOver") ?: false

                        val edit = getSharedPreferences(WIDGET_PREFS, Context.MODE_PRIVATE)
                            .edit()
                            .putString("monthLabel", monthLabel)
                            .putString("remainingText", remainingText)
                            .putString("subtitleText", subtitleText)
                            .putString("dailyText", dailyText)
                            .putInt("progressPercent", progressPercent.coerceIn(0, 100))
                            .putBoolean("isOver", isOver)

                        edit.putString("preset1Title", call.argument<String>("preset1Title") ?: "")
                        edit.putFloat("preset1Amount", (call.argument<Double>("preset1Amount") ?: 0.0).toFloat())
                        edit.putString("preset1CatId", call.argument<String>("preset1CatId") ?: "")
                        edit.putString("preset1Display", call.argument<String>("preset1Display") ?: "")

                        edit.putString("preset2Title", call.argument<String>("preset2Title") ?: "")
                        edit.putFloat("preset2Amount", (call.argument<Double>("preset2Amount") ?: 0.0).toFloat())
                        edit.putString("preset2CatId", call.argument<String>("preset2CatId") ?: "")
                        edit.putString("preset2Display", call.argument<String>("preset2Display") ?: "")
                        edit.putString("sparklineCsv", call.argument<String>("sparklineCsv") ?: "")

                        edit.apply()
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

                    "scheduleMorningBrief" -> {
                        val hour = call.argument<Int>("hour") ?: 8
                        val minute = call.argument<Int>("minute") ?: 30
                        PaceNotificationHelper.scheduleMorningBrief(this, hour, minute)
                        result.success(null)
                    }

                    "cancelMorningBrief" -> {
                        PaceNotificationHelper.cancelMorningBrief(this)
                        result.success(null)
                    }

                    "scheduleWeeklyDigest" -> {
                        val hour = call.argument<Int>("hour") ?: 18
                        val minute = call.argument<Int>("minute") ?: 0
                        PaceNotificationHelper.scheduleWeeklyDigest(this, hour, minute)
                        result.success(null)
                    }

                    "cancelWeeklyDigest" -> {
                        PaceNotificationHelper.cancelWeeklyDigest(this)
                        result.success(null)
                    }

                    "scheduleVaultUnlock" -> {
                        val id = call.argument<Int>("id") ?: 9201
                        val triggerAtMs = call.argument<Long>("triggerAtMs") ?: 0L
                        val title = call.argument<String>("title") ?: "Cooling-Off ready"
                        val body = call.argument<String>("body") ?: "48h check-in complete — skip to save?"
                        PaceNotificationHelper.scheduleVaultUnlock(this, id, triggerAtMs, title, body)
                        result.success(null)
                    }

                    "cancelVaultUnlock" -> {
                        val id = call.argument<Int>("id") ?: 9201
                        PaceNotificationHelper.cancelVaultUnlock(this, id)
                        result.success(null)
                    }

                    "updateLivePulse" -> {
                        val title = call.argument<String>("title") ?: "Pace"
                        val subtitle = call.argument<String>("subtitle") ?: ""
                        val pct = call.argument<Int>("progressPercent") ?: 0
                        PaceLivePulseHelper.showOrUpdate(this, title, subtitle, pct)
                        result.success(null)
                    }

                    "cancelLivePulse" -> {
                        PaceLivePulseHelper.cancel(this)
                        result.success(null)
                    }

                    "prepareNfcTagWrite" -> {
                        val uri = call.argument<String>("uri")
                        if (nfcAdapter == null || !nfcAdapter!!.isEnabled) {
                            result.error("NFC_OFF", "Enable NFC on your phone first", null)
                        } else if (uri.isNullOrBlank()) {
                            result.error("NFC_BAD_URI", "Missing tag URI", null)
                        } else {
                            pendingNfcWriteResult?.success(false)
                            pendingNfcWriteUri = uri
                            pendingNfcWriteResult = result
                        }
                    }

                    "cancelNfcTagWrite" -> {
                        pendingNfcWriteUri = null
                        pendingNfcWriteResult?.success(false)
                        pendingNfcWriteResult = null
                        result.success(null)
                    }

                    "isNfcAvailable" -> {
                        result.success(nfcAdapter != null && nfcAdapter!!.isEnabled)
                    }

                    "startLanSyncHost" -> {
                        val localJson = call.argument<String>("localJson") ?: "{}"
                        try {
                            val info = PaceLanSyncServer.startHost(localJson) { clientJson ->
                                runOnUiThread {
                                    methodChannel?.invokeMethod("onLanSyncReceived", clientJson)
                                }
                            }
                            result.success(info)
                        } catch (e: Exception) {
                            result.error("SYNC_ERROR", e.message ?: "Could not start Wi-Fi sync", null)
                        }
                    }

                    "stopLanSyncHost" -> {
                        PaceLanSyncServer.stopHost()
                        result.success(null)
                    }

                    "connectLanSyncClient" -> {
                        val uri = call.argument<String>("pairingUri") ?: ""
                        val localJson = call.argument<String>("localJson") ?: "{}"
                        Thread {
                            try {
                                val remoteJson = PaceLanSyncServer.connectClient(uri, localJson)
                                runOnUiThread { result.success(remoteJson) }
                            } catch (e: Exception) {
                                runOnUiThread {
                                    result.error("SYNC_ERROR", e.message ?: "Could not connect over Wi-Fi", null)
                                }
                            }
                        }.start()
                    }

                    "extractReceiptText" -> {
                        val path = call.argument<String>("path")
                        if (path.isNullOrBlank()) {
                            result.success("")
                        } else {
                            ReceiptOcrHelper.extractText(
                                context = this,
                                imagePath = path,
                                onSuccess = { text -> result.success(text) },
                                onError = { err -> result.error("OCR_ERROR", err, null) }
                            )
                        }
                    }

                    "startVoiceInput" -> {
                        try {
                            val prompt = call.argument<String>("prompt") ?: "Say your expense"
                            val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
                                putExtra(
                                    RecognizerIntent.EXTRA_LANGUAGE_MODEL,
                                    RecognizerIntent.LANGUAGE_MODEL_FREE_FORM
                                )
                                putExtra(RecognizerIntent.EXTRA_PROMPT, prompt)
                            }
                            pendingVoiceResult?.success(null)
                            pendingVoiceResult = result
                            @Suppress("DEPRECATION")
                            startActivityForResult(intent, REQ_VOICE_INPUT)
                        } catch (e: Exception) {
                            result.error("VOICE_UNAVAILABLE", e.message ?: "Voice input unavailable", null)
                        }
                    }

                    "encryptBackup" -> {
                        val data = call.argument<String>("data") ?: ""
                        val password = call.argument<String>("password") ?: ""
                        if (password.isEmpty()) {
                            result.error("CRYPTO_ERROR", "Password required", null)
                        } else {
                            Thread {
                                try {
                                    val encrypted = PaceCryptoHelper.encrypt(data, password)
                                    runOnUiThread { result.success(encrypted) }
                                } catch (e: Exception) {
                                    runOnUiThread { result.error("CRYPTO_ERROR", e.message, null) }
                                }
                            }.start()
                        }
                    }

                    "decryptBackup" -> {
                        val data = call.argument<String>("data") ?: ""
                        val password = call.argument<String>("password") ?: ""
                        Thread {
                            try {
                                val plain = PaceCryptoHelper.decrypt(data, password)
                                runOnUiThread { result.success(plain) }
                            } catch (e: Exception) {
                                runOnUiThread { result.error("CRYPTO_ERROR", e.message ?: "Wrong password or invalid file", null) }
                            }
                        }.start()
                    }

                    "isNotificationListenerEnabled" -> {
                        result.success(isNotifListenerEnabled())
                    }

                    "openNotificationListenerSettings" -> {
                        try {
                            startActivity(Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS))
                        } catch (_: Exception) {
                            // Ignore if settings activity unavailable
                        }
                        result.success(null)
                    }

                    "setAutoCaptureEnabled" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: false
                        getSharedPreferences(PaceNotificationListenerService.PREFS, Context.MODE_PRIVATE)
                            .edit()
                            .putBoolean(PaceNotificationListenerService.KEY_ENABLED, enabled)
                            .apply()
                        result.success(null)
                    }

                    "getWatchedPackages" -> {
                        result.success(PaceNotificationListenerService.getWatchedPackages(this).toList())
                    }

                    "setWatchedPackages" -> {
                        val list = call.argument<List<String>>("packages") ?: emptyList()
                        PaceNotificationListenerService.setWatchedPackages(this, list.toSet())
                        result.success(null)
                    }

                    "getPendingCaptures" -> {
                        val arr = PaceNotificationListenerService.readJsonArray(
                            this,
                            PaceNotificationListenerService.KEY_PENDING
                        )
                        result.success(arr.toString())
                    }

                    "dismissCapture" -> {
                        val id = call.argument<String>("id") ?: ""
                        val arr = PaceNotificationListenerService.readJsonArray(
                            this,
                            PaceNotificationListenerService.KEY_PENDING
                        )
                        val remaining = JSONArray()
                        for (i in 0 until arr.length()) {
                            val item = arr.optJSONObject(i) ?: continue
                            if (item.optString("id") != id) remaining.put(item)
                        }
                        PaceNotificationListenerService.writeJsonArray(
                            this,
                            PaceNotificationListenerService.KEY_PENDING,
                            remaining
                        )
                        result.success(null)
                    }

                    "consumeAutoLoggedPayments" -> {
                        val arr = PaceNotificationListenerService.readJsonArray(
                            this,
                            PaceNotificationListenerService.KEY_AUTO_LOGGED
                        )
                        PaceNotificationListenerService.writeJsonArray(
                            this,
                            PaceNotificationListenerService.KEY_AUTO_LOGGED,
                            JSONArray()
                        )
                        result.success(arr.toString())
                    }

                    "setAppIcon" -> {
                        val targetAlias = call.argument<String>("aliasClass") ?: ""
                        if (!ICON_ALIASES.contains(targetAlias)) {
                            result.success(false)
                        } else {
                            try {
                                val pm = packageManager
                                for (alias in ICON_ALIASES) {
                                    val state = if (alias == targetAlias) {
                                        PackageManager.COMPONENT_ENABLED_STATE_ENABLED
                                    } else {
                                        PackageManager.COMPONENT_ENABLED_STATE_DISABLED
                                    }
                                    pm.setComponentEnabledSetting(
                                        ComponentName(this, alias),
                                        state,
                                        PackageManager.DONT_KILL_APP
                                    )
                                }
                                result.success(true)
                            } catch (_: Exception) {
                                result.success(false)
                            }
                        }
                    }

                    "getLastKnownLocation" -> {
                        val requestIfMissing = call.argument<Boolean>("request") ?: false
                        val granted = ContextCompat.checkSelfPermission(
                            this,
                            Manifest.permission.ACCESS_COARSE_LOCATION
                        ) == PackageManager.PERMISSION_GRANTED
                        if (granted) {
                            result.success(readLastKnownLocationMap())
                        } else if (requestIfMissing) {
                            pendingLocationResult?.success(null)
                            pendingLocationResult = result
                            ActivityCompat.requestPermissions(
                                this,
                                arrayOf(Manifest.permission.ACCESS_COARSE_LOCATION),
                                REQ_COARSE_LOCATION
                            )
                        } else {
                            result.success(null)
                        }
                    }

                    "getInstalledApps" -> {
                        try {
                            val pm = packageManager
                            val mainIntent = Intent(Intent.ACTION_MAIN).apply {
                                addCategory(Intent.CATEGORY_LAUNCHER)
                            }
                            val apps = pm.queryIntentActivities(mainIntent, PackageManager.GET_META_DATA)
                                .mapNotNull { ri ->
                                    val pkg = ri.activityInfo?.packageName ?: return@mapNotNull null
                                    if (pkg == packageName) return@mapNotNull null
                                    val label = ri.loadLabel(pm).toString()
                                    mapOf("packageName" to pkg, "label" to label)
                                }
                                .distinctBy { it["packageName"] }
                                .sortedBy { (it["label"] as String).lowercase() }
                            result.success(apps)
                        } catch (_: Exception) {
                            result.success(emptyList<Map<String, String>>())
                        }
                    }

                    else -> result.notImplemented()
                }
            }
        }
    }

    override fun onResume() {
        super.onResume()
        accelerometer?.let {
            sensorManager?.registerListener(this, it, SensorManager.SENSOR_DELAY_UI)
        }
        nfcAdapter?.let { adapter ->
            try {
                val nfcIntent = Intent(this, javaClass).addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP)
                val pi = PendingIntent.getActivity(
                    this,
                    9601,
                    nfcIntent,
                    PendingIntent.FLAG_MUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
                )
                adapter.enableForegroundDispatch(this, pi, null, null)
            } catch (_: Exception) {}
        }
    }

    override fun onPause() {
        sensorManager?.unregisterListener(this)
        try {
            nfcAdapter?.disableForegroundDispatch(this)
        } catch (_: Exception) {}
        super.onPause()
    }

    override fun onDestroy() {
        PaceLanSyncServer.stopHost()
        super.onDestroy()
    }

    override fun onSensorChanged(event: SensorEvent?) {
        if (event == null || event.sensor.type != Sensor.TYPE_ACCELEROMETER) return
        val x = event.values[0]
        val y = event.values[1]
        val z = event.values[2]
        val gForce = sqrt(x * x + y * y + z * z)
        if (gForce > SHAKE_THRESHOLD) {
            val nowMs = System.currentTimeMillis()
            if (nowMs - lastShakeMs > SHAKE_COOLDOWN_MS) {
                lastShakeMs = nowMs
                methodChannel?.invokeMethod("onShake", null)
            }
        }
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) = Unit

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == REQ_VOICE_INPUT) {
            val text = if (resultCode == Activity.RESULT_OK) {
                data?.getStringArrayListExtra(RecognizerIntent.EXTRA_RESULTS)?.firstOrNull()
            } else {
                null
            }
            pendingVoiceResult?.success(text)
            pendingVoiceResult = null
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
        } else if (requestCode == REQ_COARSE_LOCATION) {
            val granted = grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED
            pendingLocationResult?.success(if (granted) readLastKnownLocationMap() else null)
            pendingLocationResult = null
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        handleIncomingIntent(intent, emitLive = true)
    }

    private fun handleIncomingIntent(intent: Intent?, emitLive: Boolean) {
        if (intent == null) return

        // If user armed NFC Tag Writer, write URI to the tapped tag first
        val writeUri = pendingNfcWriteUri
        if (writeUri != null &&
            (intent.action == NfcAdapter.ACTION_TAG_DISCOVERED ||
                intent.action == NfcAdapter.ACTION_NDEF_DISCOVERED ||
                intent.action == NfcAdapter.ACTION_TECH_DISCOVERED)
        ) {
            @Suppress("DEPRECATION")
            val tag = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                intent.getParcelableExtra(NfcAdapter.EXTRA_TAG, Tag::class.java)
            } else {
                intent.getParcelableExtra(NfcAdapter.EXTRA_TAG)
            }
            if (tag != null) {
                val ok = writeNdefUriToTag(tag, writeUri)
                pendingNfcWriteUri = null
                pendingNfcWriteResult?.success(ok)
                pendingNfcWriteResult = null
                return
            }
        }

        // Handle NFC tag / deep-link instant expense log (`pace://log?title=...&amount=...`)
        val dataUri = intent.data
        if (dataUri != null && dataUri.scheme == "pace" && dataUri.host == "log") {
            emitOrQueue("nfc_log", dataUri.toString(), emitLive)
            return
        }

        // Handle Android Share-Sheet payments (image or text)
        if (intent.action == Intent.ACTION_SEND) {
            val type = intent.type ?: ""
            if (type.startsWith("image/")) {
                @Suppress("DEPRECATION")
                val uri = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                    intent.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java)
                } else {
                    intent.getParcelableExtra(Intent.EXTRA_STREAM)
                }
                if (uri != null) {
                    val savedPath = copySharedUriToReceipts(uri)
                    if (savedPath != null) {
                        emitOrQueue("shared_receipt", savedPath, emitLive)
                        return
                    }
                }
            } else if (type.startsWith("text/")) {
                val sharedText = intent.getStringExtra(Intent.EXTRA_TEXT)
                if (!sharedText.isNullOrBlank()) {
                    emitOrQueue("shared_text", sharedText, emitLive)
                    return
                }
            }
        }

        val extra = intent.getStringExtra(EXTRA_ACTION)
        if (extra == ACTION_ADD_EXPENSE || intent.action == "app.pace.budget.ACTION_ADD_EXPENSE") {
            emitOrQueue(ACTION_ADD_EXPENSE, null, emitLive)
        } else if (extra == "open_captures") {
            emitOrQueue("open_captures", null, emitLive)
        } else if (extra == "open_vault") {
            emitOrQueue("open_vault", null, emitLive)
        } else if (extra == "scan_receipt") {
            emitOrQueue("scan_receipt", null, emitLive)
        }
    }

    private fun writeNdefUriToTag(tag: Tag, uriString: String): Boolean {
        return try {
            val record = NdefRecord.createUri(uriString)
            val message = NdefMessage(arrayOf(record))
            val ndef = Ndef.get(tag)
            if (ndef != null) {
                ndef.connect()
                if (!ndef.isWritable) {
                    ndef.close()
                    return false
                }
                ndef.writeNdefMessage(message)
                ndef.close()
                true
            } else {
                val format = NdefFormatable.get(tag) ?: return false
                format.connect()
                format.format(message)
                format.close()
                true
            }
        } catch (_: Exception) {
            false
        }
    }

    private fun emitOrQueue(action: String, payload: String?, emitLive: Boolean) {
        if (emitLive && methodChannel != null) {
            methodChannel?.invokeMethod(
                "onShortcutAction",
                mapOf("action" to action, "payload" to payload)
            )
        } else {
            pendingAction = action
            pendingPayload = payload
        }
    }

    private fun copySharedUriToReceipts(uri: Uri): String? {
        return try {
            val dir = File(filesDir, "receipts").apply { mkdirs() }
            val dest = File(dir, "shared_${System.currentTimeMillis()}.jpg")
            contentResolver.openInputStream(uri)?.use { input ->
                FileOutputStream(dest).use { output -> input.copyTo(output) }
            }
            dest.absolutePath
        } catch (_: Exception) {
            null
        }
    }

    private fun isNotifListenerEnabled(): Boolean {
        val flat = Settings.Secure.getString(contentResolver, "enabled_notification_listeners")
            ?: return false
        val expected = ComponentName(this, PaceNotificationListenerService::class.java).flattenToString()
        return flat.split(':').any { it.equals(expected, ignoreCase = true) }
    }

    private fun readLastKnownLocationMap(): Map<String, Double>? {
        return try {
            val lm = getSystemService(Context.LOCATION_SERVICE) as? LocationManager ?: return null
            val providers = listOf(
                LocationManager.NETWORK_PROVIDER,
                LocationManager.PASSIVE_PROVIDER,
                LocationManager.GPS_PROVIDER
            )
            var best: Location? = null
            for (p in providers) {
                try {
                    val loc = lm.getLastKnownLocation(p) ?: continue
                    if (best == null || loc.time > best.time) {
                        best = loc
                    }
                } catch (_: SecurityException) {}
            }
            best?.let { mapOf("lat" to it.latitude, "lng" to it.longitude) }
        } catch (_: Exception) {
            null
        }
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
        val miniIds = manager.getAppWidgetIds(
            ComponentName(this, PaceMiniWidgetProvider::class.java)
        )
        if (miniIds.isNotEmpty()) {
            val miniIntent = Intent(this, PaceMiniWidgetProvider::class.java).apply {
                action = AppWidgetManager.ACTION_APPWIDGET_UPDATE
                putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, miniIds)
            }
            sendBroadcast(miniIntent)
        }
    }
}
