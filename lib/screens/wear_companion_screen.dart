import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../state/pace_controller.dart';
import '../theme/pace_theme.dart';
import 'nfc_logger_screen.dart';

class WearCompanionScreen extends StatelessWidget {
  const WearCompanionScreen({super.key, required this.controller});

  final PaceController controller;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final pct = (controller.monthProgress * 100).round().clamp(0, 100);
        final isOver = controller.monthRemaining < -0.004;
        final daily = controller.dailySafeToSpend;

        return Scaffold(
          backgroundColor: c.background,
          appBar: AppBar(
            title: Text('Watch & Widgets', style: t.headlineSmall),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
              onPressed: () => Navigator.pop(context),
            ),
          ),
          body: ListView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              24,
              14,
              24,
              math.max(40.0, MediaQuery.paddingOf(context).bottom + 24.0),
            ),
            children: [
              // Live watch-face dot-matrix complication preview matching icon 05
              Center(
                child: Container(
                  width: 196,
                  height: 196,
                  decoration: BoxDecoration(
                    color: const Color(0xFF0E0E10),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color(0xFF232326),
                      width: 6,
                    ),
                  ),
                  child: CustomPaint(
                    painter: _WatchRingPainter(percent: pct, isOver: isOver),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'PACE',
                            style: TextStyle(
                              fontFamily: PaceTheme.fontFamily,
                              fontSize: 9.5,
                              letterSpacing: 2.0,
                              color: const Color(0xFF8E8E93),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            controller.displayMoney(
                              controller.monthRemaining.abs(),
                            ),
                            style: PaceTheme.tabular(
                              const TextStyle(
                                fontFamily: PaceTheme.fontFamily,
                                fontSize: 24,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFFF5F5F5),
                              ),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            isOver
                                ? 'over'
                                : '${controller.displayMoney(daily)}/day',
                            style: const TextStyle(
                              fontFamily: PaceTheme.fontFamily,
                              fontSize: 11,
                              color: Color(0xFFA1A1AA),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Center(
                child: Text(
                  'Live complication preview · synced with your budget',
                  style: t.bodySmall?.copyWith(fontSize: 12),
                ),
              ),
              const SizedBox(height: 26),
              Divider(height: 1, color: c.divider),

              _CompanionRow(
                icon: Icons.widgets_outlined,
                title: 'Pace Mini Dot Ring widget (2×1)',
                subtitle: 'Added! Long-press your Android home screen → Widgets → Pace Mini Dot Ring.',
              ),
              Divider(height: 1, color: c.divider),
              _CompanionRow(
                icon: Icons.show_chart_rounded,
                title: 'Pace Sparkline widget (4×2)',
                subtitle: 'Shows your 14-day burn-rate curve and top 2 one-tap quick-log pills.',
              ),
              Divider(height: 1, color: c.divider),
              _CompanionRow(
                icon: Icons.touch_app_outlined,
                title: 'Quick Settings Tile',
                subtitle: 'Edit your Android shade tiles and drag "Log expense" into the top row.',
              ),
              Divider(height: 1, color: c.divider),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 2,
                  vertical: 6,
                ),
                leading: Icon(Icons.nfc_rounded, color: c.sage, size: 22),
                title: Text('NFC Tag Instant Logger', style: t.titleSmall),
                subtitle: Text(
                  'Tap a \$0.30 sticker near your coffee bar to log without unlocking menus.',
                  style: t.bodySmall?.copyWith(fontSize: 12),
                ),
                trailing: Icon(
                  Icons.chevron_right_rounded,
                  color: c.muted,
                  size: 20,
                ),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => NfcLoggerScreen(controller: controller),
                  ),
                ),
              ),
              Divider(height: 1, color: c.divider),
            ],
          ),
        );
      },
    );
  }
}

class _CompanionRow extends StatelessWidget {
  const _CompanionRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: c.muted, size: 21),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: t.titleSmall),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: t.bodySmall?.copyWith(fontSize: 12, height: 1.35),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WatchRingPainter extends CustomPainter {
  _WatchRingPainter({required this.percent, required this.isOver});

  final int percent;
  final bool isOver;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = size.width * 0.41;
    final lit = ((percent / 100.0) * 12).round().clamp(0, 12);
    final activeColor = isOver
        ? const Color(0xFFF97066)
        : const Color(0xFFA1A1AA);
    const dimColor = Color(0xFF2A2A2E);
    const ivory = Color(0xFFF5F5F5);

    for (var i = 0; i < 12; i++) {
      final ang = (-90 + i * 30) * math.pi / 180;
      final x = cx + r * math.cos(ang);
      final y = cy + r * math.sin(ang);
      if (i == lit.clamp(0, 11) && lit > 0) {
        canvas.drawCircle(Offset(x, y), 4.6, Paint()..color = ivory);
      } else if (i < lit) {
        canvas.drawCircle(Offset(x, y), 3.4, Paint()..color = activeColor);
      } else {
        canvas.drawCircle(Offset(x, y), 2.8, Paint()..color = dimColor);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _WatchRingPainter old) =>
      old.percent != percent || old.isOver != isOver;
}
