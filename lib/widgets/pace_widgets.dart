import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../models/models.dart';
import '../theme/pace_theme.dart';
import 'liquid_glass.dart';

/// Soft rounded white/slate card matching the serene Pace visual language.
class PaceCard extends StatelessWidget {
  const PaceCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.color,
    this.radius = 26,
    this.onTap,
    this.borderColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final double radius;
  final VoidCallback? onTap;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final cardColor = color ?? c.surface;
    final borderRadius = BorderRadius.circular(radius);

    final box = AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: borderRadius,
        border: borderColor != null
            ? Border.all(color: borderColor!, width: 1)
            : (c.isDark ? Border.all(color: c.border, width: 0.7) : null),
        boxShadow: c.isDark
            ? null
            : [
                BoxShadow(
                  color: c.shadow,
                  blurRadius: 20,
                  offset: const Offset(0, 6),
                ),
              ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: borderRadius,
        child: InkWell(
          onTap: onTap,
          borderRadius: borderRadius,
          child: Padding(
            padding: padding,
            child: child,
          ),
        ),
      ),
    );
    return box;
  }
}

/// Delicate circular arc progress ring with smooth animated sweep.
class PaceProgressRing extends StatelessWidget {
  const PaceProgressRing({
    super.key,
    required this.progress,
    required this.activeColor,
    required this.trackColor,
    required this.child,
    this.size = 228,
    this.strokeWidth = 10,
  });

  final double progress;
  final Color activeColor;
  final Color trackColor;
  final Widget child;
  final double size;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    final clamped = progress.clamp(0.0, 1.0);
    return SizedBox(
      width: size,
      height: size,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(end: clamped),
        duration: const Duration(milliseconds: 680),
        curve: Curves.easeOutCubic,
        builder: (context, value, _) {
          return CustomPaint(
            painter: _RingPainter(
              progress: value,
              activeColor: activeColor,
              trackColor: trackColor,
              strokeWidth: strokeWidth,
            ),
            child: Center(child: child),
          );
        },
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.progress,
    required this.activeColor,
    required this.trackColor,
    required this.strokeWidth,
  });

  final double progress;
  final Color activeColor;
  final Color trackColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;

    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..color = trackColor;

    canvas.drawCircle(center, radius, trackPaint);

    if (progress <= 0.001) return;

    final activePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..color = activeColor;

    final rect = Rect.fromCircle(center: center, radius: radius);
    final sweep = (progress * 2 * math.pi).clamp(0.0, 2 * math.pi);
    canvas.drawArc(rect, -math.pi / 2, sweep, false, activePaint);
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.progress != progress ||
      old.activeColor != activeColor ||
      old.trackColor != trackColor ||
      old.strokeWidth != strokeWidth;
}

/// Hairline rounded horizontal progress bar.
class PaceProgressBar extends StatelessWidget {
  const PaceProgressBar({
    super.key,
    required this.progress,
    required this.color,
    this.trackColor,
    this.height = 6,
  });

  final double progress;
  final Color color;
  final Color? trackColor;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final clamped = progress.clamp(0.0, 1.0);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        return Container(
          height: height,
          width: width,
          decoration: BoxDecoration(
            color: trackColor ?? c.ringTrack,
            borderRadius: BorderRadius.circular(height),
          ),
          alignment: Alignment.centerLeft,
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(end: clamped),
            duration: const Duration(milliseconds: 520),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) {
              final fillWidth = value <= 0 ? 0.0 : math.max(height, width * value);
              return Container(
                width: math.min(width, fillWidth),
                height: height,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(height),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

/// Soft pastel circular icon badge for categories.
class PaceCategoryBadge extends StatelessWidget {
  const PaceCategoryBadge({
    super.key,
    required this.category,
    this.size = 36,
    this.iconSize = 18,
  });

  final BudgetCategory? category;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final bg = category?.swatch.tint(c.isDark) ?? c.surfaceSubtle;
    final fg = category?.swatch.accent(c.isDark) ?? c.muted;
    final icon = category?.icon ?? Icons.savings_rounded;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
      ),
      child: Icon(icon, size: iconSize, color: fg),
    );
  }
}

/// Whisper-quiet floating capsule bottom bar with draggable Liquid Glass lens pill.
class PaceBottomBar extends StatefulWidget {
  const PaceBottomBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.glassEnabled = false,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;
  final bool glassEnabled;

  @override
  State<PaceBottomBar> createState() => _PaceBottomBarState();
}

class _PaceBottomBarState extends State<PaceBottomBar> {
  static const _items = [
    (icon: Icons.home_outlined, activeIcon: Icons.home_rounded, label: 'Home'),
    (
      icon: Icons.donut_small_outlined,
      activeIcon: Icons.donut_small_rounded,
      label: 'Budgets'
    ),
    (
      icon: Icons.receipt_long_outlined,
      activeIcon: Icons.receipt_long_rounded,
      label: 'Log'
    ),
    (
      icon: Icons.bar_chart_rounded,
      activeIcon: Icons.bar_chart_rounded,
      label: 'Summary'
    ),
  ];

  double? _dragFraction;
  int? _lastHoverIndex;

  void _handleDragUpdate(DragUpdateDetails d, double barWidth) {
    final slotWidth = barWidth / _items.length;
    final raw = ((d.localPosition.dx - slotWidth / 2) / (barWidth - slotWidth))
        .clamp(0.0, 1.0);
    final idx = (raw * (_items.length - 1)).round();
    if (idx != _lastHoverIndex) {
      _lastHoverIndex = idx;
      HapticFeedback.selectionClick();
    }
    setState(() => _dragFraction = raw);
  }

  void _handleDragEnd(DragEndDetails _) {
    final f = _dragFraction;
    if (f != null) {
      final idx = (f * (_items.length - 1)).round();
      setState(() {
        _dragFraction = null;
        _lastHoverIndex = null;
      });
      widget.onTap(idx);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final bottomPadding = MediaQuery.paddingOf(context).bottom;
    final isDragging = _dragFraction != null;
    final targetAlignX = isDragging
        ? (-1.0 + _dragFraction! * 2.0)
        : (-1.0 + (widget.currentIndex / (_items.length - 1)) * 2.0);
    final visualIndex = isDragging
        ? (_dragFraction! * (_items.length - 1)).round()
        : widget.currentIndex;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        18,
        0,
        18,
        math.max(12, bottomPadding + 8),
      ),
      child: LiquidGlassSurface(
        enabled: widget.glassEnabled,
        borderRadius: BorderRadius.circular(999),
        blurSigma: 26,
        padding: const EdgeInsets.all(5),
        child: SizedBox(
          height: 58,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final barWidth = constraints.maxWidth;
              final pillWidth = barWidth / _items.length;
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragStart: (d) {
                  _lastHoverIndex = widget.currentIndex;
                  final slotWidth = barWidth / _items.length;
                  final raw =
                      ((d.localPosition.dx - slotWidth / 2) / (barWidth - slotWidth))
                          .clamp(0.0, 1.0);
                  setState(() => _dragFraction = raw);
                },
                onHorizontalDragUpdate: (d) => _handleDragUpdate(d, barWidth),
                onHorizontalDragEnd: _handleDragEnd,
                onHorizontalDragCancel: () => setState(() {
                  _dragFraction = null;
                  _lastHoverIndex = null;
                }),
                child: Stack(
                  children: [
                    // Spring-sliding glass lens pill behind active icon
                    AnimatedAlign(
                      duration: Duration(milliseconds: isDragging ? 0 : 280),
                      curve: Curves.easeOutBack,
                      alignment: Alignment(targetAlignX, 0),
                      child: AnimatedScale(
                        scale: isDragging ? 1.08 : 1.0,
                        duration: const Duration(milliseconds: 160),
                        curve: Curves.easeOutCubic,
                        child: Container(
                          width: pillWidth,
                          height: 58,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            color: widget.glassEnabled
                                ? (c.isDark
                                    ? Colors.white.withValues(alpha: 0.14)
                                    : Colors.white.withValues(alpha: 0.85))
                                : (c.isDark ? c.surfaceSubtle : c.sageMist),
                            border: widget.glassEnabled
                                ? Border.all(
                                    color: c.isDark
                                        ? Colors.white.withValues(alpha: 0.22)
                                        : Colors.white,
                                    width: 1,
                                  )
                                : null,
                            boxShadow: widget.glassEnabled && !c.isDark
                                ? [
                                    BoxShadow(
                                      color: c.ink.withValues(alpha: 0.06),
                                      blurRadius: 10,
                                      offset: const Offset(0, 3),
                                    ),
                                  ]
                                : null,
                          ),
                        ),
                      ),
                    ),

                    // Icons & labels
                    Row(
                      children: List.generate(_items.length, (i) {
                        final item = _items[i];
                        final active = i == visualIndex;
                        return Expanded(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              if (i != widget.currentIndex) {
                                HapticFeedback.selectionClick();
                              }
                              widget.onTap(i);
                            },
                            child: Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  AnimatedScale(
                                    scale: active ? 1.07 : 1.0,
                                    duration: const Duration(milliseconds: 180),
                                    curve: Curves.easeOutCubic,
                                    child: Icon(
                                      active ? item.activeIcon : item.icon,
                                      size: 21,
                                      color: active
                                          ? c.ink
                                          : c.muted.withValues(alpha: 0.82),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    item.label,
                                    style: TextStyle(
                                      fontFamily: PaceTheme.fontFamily,
                                      fontSize: 10.5,
                                      fontWeight: active
                                          ? FontWeight.w600
                                          : FontWeight.w500,
                                      color: active
                                          ? c.ink
                                          : c.muted.withValues(alpha: 0.84),
                                      letterSpacing: 0.1,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Soft pill toggle used for Expense · Income and Month · Year.
class PaceSegmentedToggle extends StatelessWidget {
  const PaceSegmentedToggle({
    super.key,
    required this.options,
    required this.selectedIndex,
    required this.onChanged,
    this.compact = false,
  });

  final List<String> options;
  final int selectedIndex;
  final ValueChanged<int> onChanged;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: c.surfaceSubtle,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(options.length, (i) {
          final active = i == selectedIndex;
          return GestureDetector(
            onTap: () {
              if (i != selectedIndex) HapticFeedback.selectionClick();
              onChanged(i);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 12 : 18,
                vertical: compact ? 6 : 8,
              ),
              decoration: BoxDecoration(
                color: active ? c.surface : Colors.transparent,
                borderRadius: BorderRadius.circular(999),
                boxShadow: active && !c.isDark
                    ? [
                        BoxShadow(
                          color: c.shadow,
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ]
                    : null,
              ),
              child: Text(
                options[i],
                style: TextStyle(
                  fontFamily: PaceTheme.fontFamily,
                  fontSize: compact ? 12 : 13,
                  fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                  color: active ? c.ink : c.muted,
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

/// Subtle month/year switcher widget (`< December >`).
class PacePeriodSwitcher extends StatelessWidget {
  const PacePeriodSwitcher({
    super.key,
    required this.label,
    required this.onPrev,
    required this.onNext,
    this.onTapLabel,
  });

  final String label;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final VoidCallback? onTapLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _IconTap(
          icon: Icons.chevron_left_rounded,
          color: c.muted,
          onTap: () {
            HapticFeedback.selectionClick();
            onPrev();
          },
        ),
        GestureDetector(
          onTap: onTapLabel,
          behavior: HitTestBehavior.opaque,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            child: Text(
              label,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
              maxLines: 1,
            ),
          ),
        ),
        _IconTap(
          icon: Icons.chevron_right_rounded,
          color: c.muted,
          onTap: () {
            HapticFeedback.selectionClick();
            onNext();
          },
        ),
      ],
    );
  }
}

class _IconTap extends StatelessWidget {
  const _IconTap({
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Icon(icon, size: 20, color: color),
      ),
    );
  }
}
