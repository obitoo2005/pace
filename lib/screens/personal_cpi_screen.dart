import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../state/pace_controller.dart';
import '../theme/pace_theme.dart';
import '../widgets/pace_widgets.dart';

class PersonalCpiScreen extends StatefulWidget {
  const PersonalCpiScreen({super.key, required this.controller});

  final PaceController controller;

  @override
  State<PersonalCpiScreen> createState() => _PersonalCpiScreenState();
}

class _PersonalCpiScreenState extends State<PersonalCpiScreen> {
  int _filter = 0; // 0 = All, 1 = Up, 2 = Down

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    final ctrl = widget.controller;

    return ListenableBuilder(
      listenable: ctrl,
      builder: (context, _) {
        final all = ctrl.personalCpi;
        final avgPct = ctrl.averagePersonalInflationPct;
        final filtered = all.where((item) {
          if (_filter == 1) return item.changePct > 0.5;
          if (_filter == 2) return item.changePct < -0.5;
          return true;
        }).toList();

        return Scaffold(
          backgroundColor: c.background,
          appBar: AppBar(
            title: Text('Personal CPI', style: t.headlineSmall),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
              onPressed: () => Navigator.pop(context),
            ),
          ),
          body: ListView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              24,
              12,
              24,
              math.max(40.0, MediaQuery.paddingOf(context).bottom + 24.0),
            ),
            children: [
              Text('YOUR INFLATION RATE', style: t.labelSmall),
              const SizedBox(height: 6),
              Text(
                all.isEmpty
                    ? '—'
                    : '${avgPct >= 0 ? '+' : ''}${avgPct.toStringAsFixed(1)}%',
                style: PaceTheme.tabular(
                  t.displayLarge!.copyWith(
                    fontSize: 38,
                    color: all.isEmpty
                        ? c.muted
                        : (avgPct > 1.0
                            ? c.danger
                            : (avgPct < -1.0 ? c.sage : c.ink)),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                all.isEmpty
                    ? 'Log the same item twice to track real price drift.'
                    : 'Across ${all.length} repeating ${all.length == 1 ? 'staple' : 'staples'} from your history',
                style: t.bodySmall,
              ),
              const SizedBox(height: 20),

              PaceSegmentedToggle(
                options: const ['All', 'Higher', 'Lower'],
                selectedIndex: _filter,
                compact: true,
                onChanged: (idx) => setState(() => _filter = idx),
              ),
              const SizedBox(height: 20),
              Divider(height: 1, color: c.divider),

              if (filtered.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 42),
                  child: Center(
                    child: Text(
                      'No matching price changes yet.',
                      style: t.bodySmall,
                    ),
                  ),
                )
              else
                ...filtered.map((item) {
                  final up = item.changePct > 0.5;
                  final down = item.changePct < -0.5;
                  final pctColor = up ? c.danger : (down ? c.sage : c.muted);
                  final pctText = item.changePct.abs() <= 0.5
                      ? 'Flat 0%'
                      : '${item.changePct >= 0 ? '+' : ''}${item.changePct.toStringAsFixed(0)}%';
                  return Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.title,
                                    style: t.titleSmall?.copyWith(fontSize: 15),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '${ctrl.displayMoney(item.firstAmount)} → ${ctrl.displayMoney(item.latestAmount)} · ${item.purchaseCount}×',
                                    style: PaceTheme.tabular(
                                      t.bodySmall!.copyWith(fontSize: 12),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            SizedBox(
                              width: 48,
                              height: 20,
                              child: CustomPaint(
                                painter: _MiniTrendPainter(
                                  up: up,
                                  down: down,
                                  color: pctColor,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              pctText,
                              style: PaceTheme.tabular(
                                TextStyle(
                                  fontFamily: PaceTheme.fontFamily,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: pctColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Divider(height: 1, color: c.divider),
                    ],
                  );
                }),
            ],
          ),
        );
      },
    );
  }
}

class _MiniTrendPainter extends CustomPainter {
  _MiniTrendPainter({
    required this.up,
    required this.down,
    required this.color,
  });

  final bool up;
  final bool down;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 1.8
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path();
    if (up) {
      path.moveTo(0, size.height * 0.85);
      path.lineTo(size.width * 0.35, size.height * 0.55);
      path.lineTo(size.width * 0.62, size.height * 0.65);
      path.lineTo(size.width, size.height * 0.15);
    } else if (down) {
      path.moveTo(0, size.height * 0.2);
      path.lineTo(size.width * 0.38, size.height * 0.48);
      path.lineTo(size.width * 0.65, size.height * 0.38);
      path.lineTo(size.width, size.height * 0.85);
    } else {
      path.moveTo(0, size.height * 0.5);
      path.lineTo(size.width, size.height * 0.5);
    }
    canvas.drawPath(path, p);
  }

  @override
  bool shouldRepaint(covariant _MiniTrendPainter old) =>
      old.up != up || old.down != down || old.color != color;
}
