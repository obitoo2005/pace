import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/models.dart';

class PacePlatformAction {
  const PacePlatformAction(this.action, {this.payload});
  final String action;
  final String? payload;
}

class InstalledAppInfo {
  const InstalledAppInfo({required this.packageName, required this.label});
  final String packageName;
  final String label;
}

/// Clean bridge to Android platform APIs: SDK level, Material You accent,
/// home-screen widget sync, shortcuts, share-sheet intake, shake privacy,
/// on-device ML Kit OCR, voice input, notification capture, and AES-256 crypto.
class PacePlatform {
  PacePlatform._();

  static const _channel = MethodChannel('app.pace.budget/platform');

  static void Function(PacePlatformAction action)? _onAction;
  static void Function()? _onShake;
  static void Function(String jsonPayload)? _onLanSyncReceived;

  static void setLanSyncHandler(
      void Function(String jsonPayload)? handler) {
    _onLanSyncReceived = handler;
  }

  static void setHandlers({
    void Function(PacePlatformAction action)? onAction,
    void Function()? onShake,
    void Function(String jsonPayload)? onLanSyncReceived,
  }) {
    _onAction = onAction;
    _onShake = onShake;
    _onLanSyncReceived = onLanSyncReceived;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onShortcutAction') {
        final args = call.arguments;
        if (args is Map) {
          final action = args['action'] as String?;
          final payload = args['payload'] as String?;
          if (action != null && action.isNotEmpty) {
            _onAction?.call(PacePlatformAction(action, payload: payload));
          }
        } else if (args is String && args.isNotEmpty) {
          _onAction?.call(PacePlatformAction(args));
        }
      } else if (call.method == 'onShake') {
        _onShake?.call();
      } else if (call.method == 'onLanSyncReceived') {
        final raw = call.arguments as String?;
        if (raw != null && raw.isNotEmpty) {
          _onLanSyncReceived?.call(raw);
        }
      }
    });
  }

  static final Future<String?> appVersion = _loadAppVersion();

  static Future<String?> _loadAppVersion() async {
    try {
      return await _channel.invokeMethod<String>('getAppVersion');
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  /// Returns Android Build.VERSION.SDK_INT (e.g. 31 for Android 12), or 0 if unavailable.
  static Future<int> getSdkInt() async {
    try {
      final result = await _channel
          .invokeMethod<int>('getSdkInt')
          .timeout(const Duration(milliseconds: 500));
      return result ?? 0;
    } catch (_) {
      return 0;
    }
  }

  /// Returns Android 12+ Material You wallpaper accent color as ARGB int, or null.
  static Future<int?> getDynamicAccentColor() async {
    try {
      return await _channel
          .invokeMethod<int>('getDynamicAccentColor')
          .timeout(const Duration(milliseconds: 500));
    } catch (_) {
      return null;
    }
  }

  /// Returns and clears any pending launch action (shortcut, widget, share-sheet).
  static Future<PacePlatformAction?> consumeLaunchAction() async {
    try {
      final raw = await _channel
          .invokeMethod<dynamic>('consumeLaunchAction')
          .timeout(const Duration(milliseconds: 500));
      if (raw is Map) {
        final action = raw['action'] as String?;
        if (action == null || action.isEmpty) return null;
        return PacePlatformAction(action, payload: raw['payload'] as String?);
      }
      if (raw is String && raw.isNotEmpty) {
        return PacePlatformAction(raw);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Pushes the latest budget snapshot and optional top-2 quick-log presets to the widget.
  static Future<void> updateWidget({
    required String monthLabel,
    required String remainingText,
    required String subtitleText,
    required String dailyText,
    required int progressPercent,
    required bool isOver,
    String? preset1Title,
    double? preset1Amount,
    String? preset1CatId,
    String? preset1Display,
    String? preset2Title,
    double? preset2Amount,
    String? preset2CatId,
    String? preset2Display,
    String? sparklineCsv,
  }) async {
    try {
      await _channel.invokeMethod<void>('updateWidget', {
        'monthLabel': monthLabel,
        'remainingText': remainingText,
        'subtitleText': subtitleText,
        'dailyText': dailyText,
        'progressPercent': progressPercent.clamp(0, 100),
        'isOver': isOver,
        'preset1Title': preset1Title ?? '',
        'preset1Amount': preset1Amount ?? 0.0,
        'preset1CatId': preset1CatId ?? '',
        'preset1Display': preset1Display ?? '',
        'preset2Title': preset2Title ?? '',
        'preset2Amount': preset2Amount ?? 0.0,
        'preset2CatId': preset2CatId ?? '',
        'preset2Display': preset2Display ?? '',
        'sparklineCsv': sparklineCsv ?? '',
      });
    } catch (_) {
      // Safe no-op on tests or non-Android platforms.
    }
  }

  /// Requests Android 13+ notification permission (safe no-op on older/tests).
  static Future<bool> requestNotificationPermission() async {
    try {
      final ok = await _channel
          .invokeMethod<bool>('requestNotificationPermission')
          .timeout(const Duration(seconds: 15));
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Posts a gentle category budget threshold alert notification.
  static Future<void> showBudgetAlert({
    required int id,
    required String title,
    required String body,
  }) async {
    try {
      await _channel.invokeMethod<void>('showBudgetAlert', {
        'id': id,
        'title': title,
        'body': body,
      });
    } catch (_) {}
  }

  /// Schedules a calm daily reminder notification at [hour]:[minute].
  static Future<void> scheduleDailyReminder({
    required int hour,
    required int minute,
  }) async {
    try {
      await _channel.invokeMethod<void>('scheduleDailyReminder', {
        'hour': hour.clamp(0, 23),
        'minute': minute.clamp(0, 59),
      });
    } catch (_) {}
  }

  /// Cancels any scheduled daily reminder notification.
  static Future<void> cancelDailyReminder() async {
    try {
      await _channel.invokeMethod<void>('cancelDailyReminder');
    } catch (_) {}
  }

  // ---- Smart Coach Scheduled Notifications ----

  static Future<void> scheduleMorningBrief({
    required int hour,
    required int minute,
  }) async {
    try {
      await _channel.invokeMethod<void>('scheduleMorningBrief', {
        'hour': hour.clamp(0, 23),
        'minute': minute.clamp(0, 59),
      });
    } catch (_) {}
  }

  static Future<void> cancelMorningBrief() async {
    try {
      await _channel.invokeMethod<void>('cancelMorningBrief');
    } catch (_) {}
  }

  static Future<void> scheduleWeeklyDigest({
    int hour = 18,
    int minute = 0,
  }) async {
    try {
      await _channel.invokeMethod<void>('scheduleWeeklyDigest', {
        'hour': hour.clamp(0, 23),
        'minute': minute.clamp(0, 59),
      });
    } catch (_) {}
  }

  static Future<void> cancelWeeklyDigest() async {
    try {
      await _channel.invokeMethod<void>('cancelWeeklyDigest');
    } catch (_) {}
  }

  static Future<void> scheduleVaultUnlock({
    required int id,
    required int triggerAtMs,
    required String title,
    required String body,
  }) async {
    try {
      await _channel.invokeMethod<void>('scheduleVaultUnlock', {
        'id': id,
        'triggerAtMs': triggerAtMs,
        'title': title,
        'body': body,
      });
    } catch (_) {}
  }

  static Future<void> cancelVaultUnlock(int id) async {
    try {
      await _channel.invokeMethod<void>('cancelVaultUnlock', {'id': id});
    } catch (_) {}
  }

  // ---- Lockscreen Live Pulse ----

  static Future<void> updateLivePulse({
    required String title,
    required String subtitle,
    required int progressPercent,
  }) async {
    try {
      await _channel.invokeMethod<void>('updateLivePulse', {
        'title': title,
        'subtitle': subtitle,
        'progressPercent': progressPercent.clamp(0, 100),
      });
    } catch (_) {}
  }

  static Future<void> cancelLivePulse() async {
    try {
      await _channel.invokeMethod<void>('cancelLivePulse');
    } catch (_) {}
  }

  // ---- NFC Tag Instant Logger ----

  static Future<bool> isNfcAvailable() async {
    try {
      final ok = await _channel
          .invokeMethod<bool>('isNfcAvailable')
          .timeout(const Duration(milliseconds: 500));
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> prepareNfcTagWrite(String uri) async {
    final ok = await _channel
        .invokeMethod<bool>('prepareNfcTagWrite', {'uri': uri});
    return ok ?? false;
  }

  static Future<void> cancelNfcTagWrite() async {
    try {
      await _channel.invokeMethod<void>('cancelNfcTagWrite');
    } catch (_) {}
  }

  // ---- Zero-Knowledge Local Wi-Fi Sync ----

  static Future<Map<String, Object?>?> startLanSyncHost(String localJson) async {
    final raw = await _channel.invokeMethod<Map>('startLanSyncHost', {
      'localJson': localJson,
    });
    return raw?.cast<String, Object?>();
  }

  static Future<void> stopLanSyncHost() async {
    try {
      await _channel.invokeMethod<void>('stopLanSyncHost');
    } catch (_) {}
  }

  static Future<String> connectLanSyncClient({
    required String pairingUri,
    required String localJson,
  }) async {
    final remote = await _channel.invokeMethod<String>('connectLanSyncClient', {
      'pairingUri': pairingUri,
      'localJson': localJson,
    });
    if (remote == null || remote.isEmpty) {
      throw const FormatException('Empty sync response.');
    }
    return remote;
  }

  // ---- Custom App Icon Switcher (Android activity-alias) ----

  static Future<bool> setAppIcon(String activeAliasClass) async {
    try {
      final ok = await _channel.invokeMethod<bool>('setAppIcon', {
        'aliasClass': activeAliasClass,
      });
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  // ---- Offline Coarse Location Lookup for Geofenced Presets ----

  static Future<({double lat, double lng})?> getLastKnownLocation({
    bool requestIfMissing = false,
  }) async {
    try {
      final raw = await _channel
          .invokeMethod<Map>('getLastKnownLocation', {
            'request': requestIfMissing,
          })
          .timeout(const Duration(seconds: 6));
      if (raw == null) return null;
      final lat = (raw['lat'] as num?)?.toDouble();
      final lng = (raw['lng'] as num?)?.toDouble();
      if (lat == null || lng == null) return null;
      return (lat: lat, lng: lng);
    } catch (_) {
      return null;
    }
  }

  // ---- Offline ML Kit OCR ----

  static Future<String> extractReceiptText(String imagePath) async {
    try {
      final text = await _channel
          .invokeMethod<String>('extractReceiptText', {'path': imagePath})
          .timeout(const Duration(seconds: 15));
      return text ?? '';
    } catch (_) {
      return '';
    }
  }

  // ---- Native Android Speech Recognizer ----

  static Future<String?> startVoiceInput({String prompt = 'Say your expense'}) async {
    try {
      return await _channel
          .invokeMethod<String>('startVoiceInput', {'prompt': prompt});
    } catch (_) {
      return null;
    }
  }

  // ---- AES-256-GCM Encrypted Backups ----

  static Future<String> encryptBackup(String jsonData, String password) async {
    final result = await _channel.invokeMethod<String>('encryptBackup', {
      'data': jsonData,
      'password': password,
    });
    if (result == null || result.isEmpty) {
      throw const FormatException('Could not encrypt backup.');
    }
    return result;
  }

  static Future<String> decryptBackup(String envelope, String password) async {
    final result = await _channel.invokeMethod<String>('decryptBackup', {
      'data': envelope,
      'password': password,
    });
    if (result == null || result.isEmpty) {
      throw const FormatException('Wrong password or invalid backup file.');
    }
    return result;
  }

  // ---- Notification Auto-Capture ----

  static Future<bool> isNotificationListenerEnabled() async {
    try {
      final ok = await _channel
          .invokeMethod<bool>('isNotificationListenerEnabled')
          .timeout(const Duration(milliseconds: 500));
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> openNotificationListenerSettings() async {
    try {
      await _channel.invokeMethod<void>('openNotificationListenerSettings');
    } catch (_) {}
  }

  static Future<void> setAutoCaptureEnabled(bool enabled) async {
    try {
      await _channel
          .invokeMethod<void>('setAutoCaptureEnabled', {'enabled': enabled});
    } catch (_) {}
  }

  static Future<List<String>> getWatchedPackages() async {
    try {
      final list = await _channel
          .invokeListMethod<String>('getWatchedPackages')
          .timeout(const Duration(milliseconds: 500));
      return list ?? const [];
    } catch (_) {
      return const [];
    }
  }

  static Future<void> setWatchedPackages(List<String> packages) async {
    try {
      await _channel
          .invokeMethod<void>('setWatchedPackages', {'packages': packages});
    } catch (_) {}
  }

  static Future<List<CapturedPayment>> getPendingCaptures() async {
    try {
      final raw = await _channel
          .invokeMethod<String>('getPendingCaptures')
          .timeout(const Duration(milliseconds: 500));
      if (raw == null || raw.isEmpty) return const [];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return decoded
          .whereType<Map>()
          .map((m) => CapturedPayment.fromMap(m.cast<String, Object?>()))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  static Future<void> dismissCapture(String id) async {
    try {
      await _channel.invokeMethod<void>('dismissCapture', {'id': id});
    } catch (_) {}
  }

  static Future<List<Map<String, Object?>>> consumeAutoLoggedPayments() async {
    try {
      final raw = await _channel
          .invokeMethod<String>('consumeAutoLoggedPayments')
          .timeout(const Duration(milliseconds: 500));
      if (raw == null || raw.isEmpty) return const [];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return decoded
          .whereType<Map>()
          .map((m) => m.cast<String, Object?>())
          .toList();
    } catch (_) {
      return const [];
    }
  }

  static Future<List<InstalledAppInfo>> getInstalledApps() async {
    try {
      final raw = await _channel
          .invokeListMethod<Map>('getInstalledApps')
          .timeout(const Duration(seconds: 4));
      if (raw == null) return const [];
      return raw
          .map(
            (m) => InstalledAppInfo(
              packageName: (m['packageName'] as String?) ?? '',
              label: (m['label'] as String?) ?? '',
            ),
          )
          .where((a) => a.packageName.isNotEmpty)
          .toList();
    } catch (_) {
      return const [];
    }
  }
}
