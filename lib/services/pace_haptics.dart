import 'package:flutter/services.dart';

/// Crisp hardware-inspired tactile & optional audio feedback detents for Pace.
class PaceHaptics {
  PaceHaptics._();

  static bool hapticsEnabled = true;
  static bool soundTicksEnabled = false;

  static void dialTick() {
    if (hapticsEnabled) HapticFeedback.selectionClick();
    if (soundTicksEnabled) SystemSound.play(SystemSoundType.click);
  }

  static void softSnap() {
    if (hapticsEnabled) HapticFeedback.lightImpact();
  }

  static void saveConfirm() {
    if (hapticsEnabled) HapticFeedback.mediumImpact();
    if (soundTicksEnabled) SystemSound.play(SystemSoundType.click);
  }

  static Future<void> milestoneHit() async {
    if (hapticsEnabled) {
      await HapticFeedback.mediumImpact();
      await Future<void>.delayed(const Duration(milliseconds: 70));
      await HapticFeedback.lightImpact();
    }
    if (soundTicksEnabled) SystemSound.play(SystemSoundType.click);
  }

  static void alertWarn() {
    if (hapticsEnabled) HapticFeedback.heavyImpact();
  }
}
