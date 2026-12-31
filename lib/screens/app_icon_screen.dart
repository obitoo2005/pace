import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../services/pace_haptics.dart';
import '../state/pace_controller.dart';
import '../theme/pace_theme.dart';

class AppIconScreen extends StatelessWidget {
  const AppIconScreen({super.key, required this.controller});

  final PaceController controller;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final activeId = controller.settings.activeIconId;
        return Scaffold(
          backgroundColor: c.background,
          appBar: AppBar(
            title: Text('App Icon', style: t.headlineSmall),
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
              Text(
                'Pick your launcher icon. Android may take a moment to refresh your home screen.',
                style: t.bodySmall?.copyWith(height: 1.4),
              ),
              const SizedBox(height: 20),
              Divider(height: 1, color: c.divider),
              ...AppIconChoice.all.map((choice) {
                final selected = choice.id == activeId;
                return Column(
                  children: [
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 2,
                        vertical: 10,
                      ),
                      leading: _IconPreviewBadge(id: choice.id),
                      title: Text(
                        choice.label,
                        style: t.titleMedium?.copyWith(fontSize: 15.5),
                      ),
                      subtitle: Text(
                        'Concept ${choice.code}',
                        style: t.bodySmall?.copyWith(fontSize: 12),
                      ),
                      trailing: selected
                          ? Icon(
                              Icons.check_circle_rounded,
                              color: c.sage,
                              size: 22,
                            )
                          : Icon(
                              Icons.circle_outlined,
                              color: c.muted.withValues(alpha: 0.45),
                              size: 22,
                            ),
                      onTap: () async {
                        PaceHaptics.saveConfirm();
                        await controller.setAppIcon(choice);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Icon set to ${choice.label}'),
                            ),
                          );
                        }
                      },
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

class _IconPreviewBadge extends StatelessWidget {
  const _IconPreviewBadge({required this.id});

  final String id;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(13),
      child: SizedBox(
        width: 48,
        height: 48,
        child: CustomPaint(painter: _MiniIconPainter(id: id)),
      ),
    );
  }
}

class _MiniIconPainter extends CustomPainter {
  _MiniIconPainter({required this.id});

  final String id;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final cy = h / 2;

    switch (id) {
      case 'obsidian_ring':
        canvas.drawRect(
          Offset.zero & size,
          Paint()..color = const Color(0xFF141416),
        );
        canvas.drawCircle(
          Offset(cx, cy),
          w * 0.28,
          Paint()
            ..color = const Color(0xFF2A2A2E)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.5,
        );
        canvas.drawArc(
          Rect.fromCircle(center: Offset(cx, cy), radius: w * 0.28),
          -math.pi / 2,
          math.pi * 1.36,
          false,
          Paint()
            ..color = const Color(0xFFF5F5F5)
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth = 3.5,
        );
        canvas.drawCircle(
          Offset(cx, cy),
          w * 0.06,
          Paint()..color = const Color(0xFFA1A1AA),
        );
      case 'pebble':
        canvas.drawRect(
          Offset.zero & size,
          Paint()..color = const Color(0xFFF5F5F5),
        );
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(cx, cy),
            width: w * 0.62,
            height: h * 0.64,
          ),
          Paint()..color = const Color(0xFF18181B),
        );
        canvas.drawLine(
          Offset(w * 0.16, h * 0.64),
          Offset(w * 0.82, h * 0.36),
          Paint()
            ..color = const Color(0xFFF5F5F5)
            ..strokeWidth = 4
            ..strokeCap = StrokeCap.round,
        );
      case 'p_loop':
        canvas.drawRect(
          Offset.zero & size,
          Paint()..color = const Color(0xFF111113),
        );
        final p = Path()
          ..moveTo(w * 0.36, h * 0.74)
          ..lineTo(w * 0.36, h * 0.28)
          ..lineTo(w * 0.56, h * 0.28)
          ..cubicTo(w * 0.76, h * 0.28, w * 0.76, h * 0.54, w * 0.56, h * 0.54)
          ..lineTo(w * 0.40, h * 0.54);
        canvas.drawPath(
          p,
          Paint()
            ..color = const Color(0xFFF5F5F5)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4.2
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
      case 'moon_slice':
        canvas.drawRect(
          Offset.zero & size,
          Paint()..color = const Color(0xFFF5F5F5),
        );
        canvas.drawCircle(
          Offset(cx, cy),
          w * 0.30,
          Paint()..color = const Color(0xFF18181B),
        );
        canvas.drawArc(
          Rect.fromCircle(center: Offset(cx, cy), radius: w * 0.30),
          -math.pi / 2,
          math.pi * 0.75,
          true,
          Paint()..color = const Color(0xFFFAFAFA),
        );
        canvas.drawCircle(
          Offset(cx + w * 0.1, cy - h * 0.04),
          w * 0.065,
          Paint()..color = const Color(0xFFA1A1AA),
        );
      default: // dot_ring (05)
        canvas.drawRect(
          Offset.zero & size,
          Paint()..color = const Color(0xFF111113),
        );
        final r = w * 0.31;
        for (var i = 0; i < 12; i++) {
          final ang = (-90 + i * 30) * math.pi / 180;
          final x = cx + r * math.cos(ang);
          final y = cy + r * math.sin(ang);
          if (i == 1) {
            canvas.drawCircle(
              Offset(x, y),
              w * 0.062,
              Paint()..color = const Color(0xFFFFFFFF),
            );
          } else if (i == 2 || i >= 10) {
            canvas.drawCircle(
              Offset(x, y),
              w * 0.042,
              Paint()..color = const Color(0xFF3A3A40),
            );
          } else {
            canvas.drawCircle(
              Offset(x, y),
              w * 0.046,
              Paint()..color = const Color(0xFFA1A1AA),
            );
          }
        }
    }
  }

  @override
  bool shouldRepaint(covariant _MiniIconPainter old) => old.id != id;
}
