import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../theme/pace_theme.dart';

/// Real-time GPU frosted Liquid Glass surface for Android 12+ (Impeller).
/// Falls back cleanly to a calm translucent matte surface when [enabled] is false.
class LiquidGlassSurface extends StatelessWidget {
  const LiquidGlassSurface({
    super.key,
    required this.child,
    required this.enabled,
    this.borderRadius = const BorderRadius.all(Radius.circular(999)),
    this.blurSigma = 22,
    this.tintColor,
    this.tintOpacity,
    this.padding = EdgeInsets.zero,
    this.shadowOpacity = 1.0,
    this.useBorder = true,
  });

  final Widget child;
  final bool enabled;
  final BorderRadius borderRadius;
  final double blurSigma;
  final Color? tintColor;
  final double? tintOpacity;
  final EdgeInsetsGeometry padding;
  final double shadowOpacity;
  final bool useBorder;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final defaultTint = c.isDark
        ? const Color(0xFF1F2622).withValues(alpha: tintOpacity ?? 0.56)
        : Colors.white.withValues(alpha: tintOpacity ?? 0.62);
    final fill = tintColor != null
        ? (tintOpacity != null
            ? tintColor!.withValues(alpha: tintOpacity!)
            : tintColor!)
        : defaultTint;

    final matteFill = tintColor ?? c.surface;

    final inner = CustomPaint(
      foregroundPainter: enabled && useBorder
          ? _GlassRimPainter(
              borderRadius: borderRadius,
              isDark: c.isDark,
            )
          : null,
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          color: enabled ? fill : matteFill,
          gradient: enabled
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: c.isDark
                      ? [
                          Colors.white.withValues(alpha: 0.11),
                          Colors.white.withValues(alpha: 0.02),
                          Colors.white.withValues(alpha: 0.05),
                        ]
                      : [
                          Colors.white.withValues(alpha: 0.50),
                          Colors.white.withValues(alpha: 0.14),
                          Colors.white.withValues(alpha: 0.30),
                        ],
                  stops: const [0.0, 0.52, 1.0],
                )
              : null,
          border: !enabled && useBorder
              ? Border.all(
                  color: c.isDark ? c.border : c.divider,
                  width: 0.9,
                )
              : null,
        ),
        child: child,
      ),
    );

    return Container(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: [
          BoxShadow(
            color: (c.isDark ? Colors.black : const Color(0xFF1F2421)).withValues(
              alpha: (c.isDark ? 0.38 : 0.09) * shadowOpacity,
            ),
            blurRadius: enabled ? 28 : 18,
            spreadRadius: -2,
            offset: const Offset(0, 10),
          ),
          if (enabled && !c.isDark)
            BoxShadow(
              color: Colors.white.withValues(alpha: 0.45 * shadowOpacity),
              blurRadius: 1,
              offset: const Offset(0, -1),
            ),
        ],
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: enabled
            ? BackdropFilter(
                filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
                child: inner,
              )
            : inner,
      ),
    );
  }
}

/// Optical specular rim & subtle inner Fresnel sheen matching liquid glass chrome.
class _GlassRimPainter extends CustomPainter {
  const _GlassRimPainter({
    required this.borderRadius,
    required this.isDark,
  });

  final BorderRadius borderRadius;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = borderRadius.toRRect(rect).deflate(0.6);

    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.25
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: isDark
            ? [
                Colors.white.withValues(alpha: 0.34),
                Colors.white.withValues(alpha: 0.06),
                const Color(0xFF9ACBB0).withValues(alpha: 0.14),
                Colors.white.withValues(alpha: 0.22),
              ]
            : [
                Colors.white.withValues(alpha: 0.92),
                Colors.white.withValues(alpha: 0.28),
                const Color(0xFF5E8E75).withValues(alpha: 0.14),
                Colors.white.withValues(alpha: 0.72),
              ],
        stops: const [0.0, 0.38, 0.72, 1.0],
      ).createShader(rect);

    canvas.drawRRect(rrect, rimPaint);

    // Subtle crisp inner highlight line along the very top edge.
    final innerRect = borderRadius.toRRect(rect).deflate(1.7);
    final innerPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.white.withValues(alpha: isDark ? 0.14 : 0.55),
          Colors.transparent,
        ],
        stops: const [0.0, 0.45],
      ).createShader(rect);

    canvas.drawRRect(innerRect, innerPaint);
  }

  @override
  bool shouldRepaint(covariant _GlassRimPainter old) =>
      old.borderRadius != borderRadius || old.isDark != isDark;
}
