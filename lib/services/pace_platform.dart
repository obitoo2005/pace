import 'package:flutter/services.dart';

/// Clean bridge to Android 12+ SDK detection, home-screen widget sync,
/// and launcher shortcut / widget quick-add actions.
class PacePlatform {
  PacePlatform._();

  static const _channel = MethodChannel('app.pace.budget/platform');

  static void Function(String action)? _onAction;

  static void setActionHandler(void Function(String action)? handler) {
    _onAction = handler;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onShortcutAction') {
        final action = call.arguments as String?;
        if (action != null && action.isNotEmpty) {
          _onAction?.call(action);
        }
      }
    });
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

  /// Returns and clears any pending launch action (`add_expense`) from shortcut or widget.
  static Future<String?> consumeLaunchAction() async {
    try {
      return await _channel
          .invokeMethod<String>('consumeLaunchAction')
          .timeout(const Duration(milliseconds: 500));
    } catch (_) {
      return null;
    }
  }

  /// Pushes the latest budget snapshot to the native Android home-screen widget.
  static Future<void> updateWidget({
    required String monthLabel,
    required String remainingText,
    required String subtitleText,
    required String dailyText,
    required int progressPercent,
    required bool isOver,
  }) async {
    try {
      await _channel.invokeMethod<void>('updateWidget', {
        'monthLabel': monthLabel,
        'remainingText': remainingText,
        'subtitleText': subtitleText,
        'dailyText': dailyText,
        'progressPercent': progressPercent.clamp(0, 100),
        'isOver': isOver,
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
    } catch (_) {
      // Safe no-op on tests or non-Android platforms.
    }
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
    } catch (_) {
      // Safe no-op on tests or non-Android platforms.
    }
  }

  /// Cancels any scheduled daily reminder notification.
  static Future<void> cancelDailyReminder() async {
    try {
      await _channel.invokeMethod<void>('cancelDailyReminder');
    } catch (_) {
      // Safe no-op on tests or non-Android platforms.
    }
  }
}
