import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../theme/pace_theme.dart';

/// Real-time GPU frosted & vibrancy-boosted Liquid Glass surface for Android 12+.
///
/// Properly layers base tint *under* a directional optical specular sheen and
/// subtle vibrancy saturation boost so Flutter's [BoxDecoration.gradient] never
/// wipes out [tintColor], and scrolling content visibly refracts through.
/// Falls back cleanly to a calm matte surface when [enabled] is false.
class LiquidGlassSurface extends StatelessWidget {
  const LiquidGlassSurface({
    super.key,
    required this.child,
    required this.enabled,
    this.borderRadius = const BorderRadius.all(Radius.circular(999)),
    this.blurSigma = 16,
    this.tintColor,
    this.tintOpacity,
    this.padding = EdgeInsets.zero,
    this.shadowOpacity = 1.0,
    this.useBorder = true,
    this.darkSheen = false,
    this.highlightAlignX = -0.6,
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
  final bool darkSheen;

  /// Horizontal position (`-1.0..1.0`) of the soft moving specular caustic.
  final double highlightAlignX;

  /// Subtle saturation matrix (1.28×) to recreate optical liquid vibrancy.
  static const _vibrancyFilter = ColorFilter.matrix(<double>[
    1.18, -0.14, -0.04, 0, 0,
    -0.06, 1.18, -0.12, 0, 0,
    -0.04, -0.14, 1.18, 0, 0,
    0, 0, 0, 1, 0,
  ]);

  @override
  Widget build(BuildContext context) {
    final c = context.pace;

    final Color effectiveTint;
    if (tintColor != null) {
      effectiveTint = tintOpacity != null
          ? tintColor!.withValues(alpha: tintOpacity!)
          : tintColor!;
    } else {
      final alpha = tintOpacity ?? (c.isDark ? 0.14 : 0.16);
      effectiveTint = (c.isDark ? const Color(0xFF1A211D) : Colors.white)
          .withValues(alpha: alpha);
    }

    final matteFill = tintColor ?? c.surface;
    final useDarkHighlights = c.isDark || darkSheen;

    final sheenGradient = LinearGradient(
      begin: Alignment(highlightAlignX.clamp(-1.0, 1.0), -1.0),
      end: Alignment(-highlightAlignX.clamp(-1.0, 1.0) * 0.5, 1.0),
      colors: useDarkHighlights
          ? [
              Colors.white.withValues(alpha: darkSheen ? 0.22 : 0.14),
              Colors.white.withValues(alpha: 0.01),
              Colors.white.withValues(alpha: darkSheen ? 0.09 : 0.05),
            ]
          : [
              Colors.white.withValues(alpha: 0.28),
              Colors.white.withValues(alpha: 0.02),
              Colors.white.withValues(alpha: 0.12),
            ],
      stops: const [0.0, 0.45, 1.0],
    );

    final innerContent = CustomPaint(
      foregroundPainter: enabled && useBorder
          ? _LiquidRimPainter(
              borderRadius: borderRadius,
              isDark: useDarkHighlights,
              highlightAlignX: highlightAlignX,
            )
          : null,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          color: enabled ? effectiveTint : matteFill,
          border: !enabled && useBorder
              ? Border.all(
                  color: c.isDark ? c.border : c.divider,
                  width: 0.9,
                )
              : null,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: borderRadius,
            gradient: enabled ? sheenGradient : null,
          ),
          child: Padding(
            padding: padding,
            child: child,
          ),
        ),
      ),
    );

    final backdropFilter = ImageFilter.compose(
      outer: ImageFilter.blur(
        sigmaX: blurSigma,
        sigmaY: blurSigma,
        tileMode: TileMode.mirror,
      ),
      inner: _vibrancyFilter,
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: [
          BoxShadow(
            color: (c.isDark ? Colors.black : const Color(0xFF18211C))
                .withValues(
              alpha: (c.isDark ? 0.38 : 0.09) * shadowOpacity,
            ),
            blurRadius: enabled ? 24 : 16,
            spreadRadius: -4,
            offset: const Offset(0, 8),
          ),
          if (enabled && !c.isDark && !darkSheen)
            BoxShadow(
              color: Colors.white.withValues(alpha: 0.50 * shadowOpacity),
              blurRadius: 1.5,
              offset: const Offset(0, -1),
            ),
        ],
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: enabled
            ? BackdropFilter(
                filter: backdropFilter,
                child: innerContent,
              )
            : innerContent,
      ),
    );
  }
}

/// Crisp optical Fresnel rim, subtle light-mode contour, and inner meniscus glint.
class _LiquidRimPainter extends CustomPainter {
  const _LiquidRimPainter({
    required this.borderRadius,
    required this.isDark,
    required this.highlightAlignX,
  });

  final BorderRadius borderRadius;
  final bool isDark;
  final double highlightAlignX;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    // Whisper-thin dark contour on light mode so transparent glass reads clearly
    if (!isDark) {
      final contourPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.85
        ..color = const Color(0xFF18211C).withValues(alpha: 0.08);
      canvas.drawRRect(borderRadius.toRRect(rect).deflate(0.4), contourPaint);
    }

    final rrect = borderRadius.toRRect(rect).deflate(0.75);
    final align = highlightAlignX.clamp(-1.0, 1.0);

    // Outer chromatic Fresnel rim reacting to highlight direction
    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..shader = LinearGradient(
        begin: Alignment(align, -1.0),
        end: Alignment(-align, 1.0),
        colors: isDark
            ? [
                Colors.white.withValues(alpha: 0.46),
                Colors.white.withValues(alpha: 0.06),
                const Color(0xFF9ACBB0).withValues(alpha: 0.24),
                Colors.white.withValues(alpha: 0.24),
              ]
            : [
                Colors.white.withValues(alpha: 0.96),
                Colors.white.withValues(alpha: 0.20),
                const Color(0xFF5E8E75).withValues(alpha: 0.18),
                Colors.white.withValues(alpha: 0.80),
              ],
        stops: const [0.0, 0.35, 0.72, 1.0],
      ).createShader(rect);

    canvas.drawRRect(rrect, rimPaint);

    // Inner liquid meniscus specular glint along top edge
    final innerRRect = borderRadius.toRRect(rect).deflate(1.8);
    final glintPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.75
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.white.withValues(alpha: isDark ? 0.24 : 0.76),
          Colors.transparent,
        ],
        stops: const [0.0, 0.44],
      ).createShader(rect);

    canvas.drawRRect(innerRRect, glintPaint);
  }

  @override
  bool shouldRepaint(covariant _LiquidRimPainter old) =>
      old.borderRadius != borderRadius ||
      old.isDark != isDark ||
      (old.highlightAlignX - highlightAlignX).abs() > 0.005;
}

/// Optional Impeller GLSL droplet lens overlay with real-time Fresnel edge
/// refraction, subtle chromatic split, and moving specular caustic light.
/// Safely falls back to a crisp optical gradient when the shader is unavailable
/// (e.g., first frame, older renderers, or widget tests).
class LiquidGlassLensPill extends StatefulWidget {
  const LiquidGlassLensPill({
    super.key,
    required this.width,
    required this.height,
    required this.glassEnabled,
    required this.highlightAlignX,
    required this.isDragging,
  });

  final double width;
  final double height;
  final bool glassEnabled;
  final double highlightAlignX;
  final bool isDragging;

  @override
  State<LiquidGlassLensPill> createState() => _LiquidGlassLensPillState();
}

class _LiquidGlassLensPillState extends State<LiquidGlassLensPill> {
  static FragmentProgram? _cachedProgram;
  static bool _loadAttempted = false;

  @override
  void initState() {
    super.initState();
    if (!_loadAttempted) {
      _loadAttempted = true;
      _loadShader();
    }
  }

  Future<void> _loadShader() async {
    try {
      final program = await FragmentProgram.fromAsset(
        'shaders/liquid_glass.frag',
      );
      _cachedProgram = program;
      if (mounted) setState(() {});
    } catch (_) {
      // Safe fallback to optical gradient renderer.
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final program = widget.glassEnabled ? _cachedProgram : null;

    if (program != null) {
      return CustomPaint(
        size: Size(widget.width, widget.height),
        painter: _LiquidLensShaderPainter(
          program: program,
          highlightX: widget.highlightAlignX,
          drag: widget.isDragging ? 1.0 : 0.0,
          isDark: c.isDark,
        ),
      );
    }

    return Container(
      width: widget.width,
      height: widget.height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        gradient: widget.glassEnabled
            ? LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: c.isDark
                    ? [
                        Colors.white.withValues(alpha: 0.19),
                        Colors.white.withValues(alpha: 0.05),
                        Colors.white.withValues(alpha: 0.11),
                      ]
                    : [
                        Colors.white.withValues(alpha: 0.50),
                        Colors.white.withValues(alpha: 0.16),
                        Colors.white.withValues(alpha: 0.34),
                      ],
                stops: const [0.0, 0.52, 1.0],
              )
            : null,
        color: widget.glassEnabled
            ? null
            : (c.isDark ? c.surfaceSubtle : c.sageMist),
        border: widget.glassEnabled
            ? Border.all(
                color: c.isDark
                    ? Colors.white.withValues(alpha: 0.34)
                    : Colors.white.withValues(alpha: 0.92),
                width: 1.0,
              )
            : null,
        boxShadow: widget.glassEnabled
            ? [
                BoxShadow(
                  color: (c.isDark ? Colors.black : c.ink).withValues(
                    alpha: c.isDark ? 0.24 : 0.07,
                  ),
                  blurRadius: widget.isDragging ? 14 : 9,
                  offset: const Offset(0, 3),
                ),
              ]
            : null,
      ),
    );
  }
}

class _LiquidLensShaderPainter extends CustomPainter {
  _LiquidLensShaderPainter({
    required this.program,
    required this.highlightX,
    required this.drag,
    required this.isDark,
  });

  final FragmentProgram program;
  final double highlightX;
  final double drag;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final shader = program.fragmentShader()
      ..setFloat(0, size.width)
      ..setFloat(1, size.height)
      ..setFloat(2, highlightX.clamp(-1.0, 1.0))
      ..setFloat(3, drag.clamp(0.0, 1.0))
      ..setFloat(4, isDark ? 1.0 : 0.0);

    final paint = Paint()..shader = shader;
    canvas.drawRect(Offset.zero & size, paint);
  }

  @override
  bool shouldRepaint(covariant _LiquidLensShaderPainter old) =>
      (old.highlightX - highlightX).abs() > 0.005 ||
      (old.drag - drag).abs() > 0.005 ||
      old.isDark != isDark;
}
