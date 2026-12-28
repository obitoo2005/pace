import 'package:material_ui/material_ui.dart';

import '../theme/pace_theme.dart';
import '../widgets/pace_widgets.dart';

/// Minimal serene biometric lock overlay shown when app lock is enabled.
class LockScreen extends StatelessWidget {
  const LockScreen({
    super.key,
    required this.onUnlock,
    this.busy = false,
    this.errorMessage,
  });

  final VoidCallback onUnlock;
  final bool busy;
  final String? errorMessage;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                PaceProgressRing(
                  progress: 0.66,
                  activeColor: c.sage,
                  trackColor: c.ringTrack,
                  size: 84,
                  strokeWidth: 7,
                  child: Icon(Icons.lock_outline_rounded,
                      size: 26, color: c.ink),
                ),
                const SizedBox(height: 24),
                Text('Pace is locked', style: t.headlineSmall),
                const SizedBox(height: 8),
                Text(
                  errorMessage ?? 'Unlock with biometrics or device PIN',
                  textAlign: TextAlign.center,
                  style: t.bodySmall?.copyWith(fontSize: 13.5),
                ),
                const SizedBox(height: 28),
                FilledButton.icon(
                  onPressed: busy ? null : onUnlock,
                  icon: const Icon(Icons.fingerprint_rounded, size: 20),
                  label: Text(busy ? 'Checking...' : 'Unlock'),
                  style: FilledButton.styleFrom(
                    backgroundColor: c.ink,
                    foregroundColor: c.background,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 28,
                      vertical: 14,
                    ),
                    shape: const StadiumBorder(),
                    elevation: 0,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
