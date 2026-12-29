import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../models/models.dart';
import '../theme/pace_theme.dart';

/// Flat tonal rounded envelope card for the Pace v2.0 Daylight & OLED aesthetic.
class PaceCard extends StatelessWidget {
  const PaceCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.color,
    this.radius = 24,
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

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: borderRadius,
        border: borderColor != null
            ? Border.all(color: borderColor!, width: 1)
            : (c.isDark ? Border.all(color: c.border, width: 0.8) : null),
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

/// Clean monochrome rounded-square initial badge for timeline merchants.
class PaceInitialBadge extends StatelessWidget {
  const PaceInitialBadge({
    super.key,
    required this.title,
    this.size = 38,
  });

  final String title;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final trimmed = title.trim();
    final letter = trimmed.isNotEmpty ? trimmed[0].toUpperCase() : '•';
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: c.isDark ? c.border : c.divider,
          width: 0.9,
        ),
      ),
      child: Center(
        child: Text(
          letter,
          style: TextStyle(
            fontFamily: PaceTheme.fontFamily,
            fontSize: size * 0.40,
            fontWeight: FontWeight.w600,
            color: c.muted,
          ),
        ),
      ),
    );
  }
}

/// Crisp capsule horizontal balance meter with a vertical dashed ideal-pace tick.
class PaceCapsuleBalanceBar extends StatelessWidget {
  const PaceCapsuleBalanceBar({
    super.key,
    required this.spentProgress,
    required this.idealProgress,
    required this.isOver,
    this.height = 16,
  });

  final double spentProgress;
  final double idealProgress;
  final bool isOver;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final clampedSpent = spentProgress.clamp(0.0, 1.0);
    final clampedIdeal = idealProgress.clamp(0.0, 1.0);
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final idealX = (w * clampedIdeal).clamp(2.0, w - 2.0);
        return SizedBox(
          height: height + 12,
          width: w,
          child: Stack(
            alignment: Alignment.centerLeft,
            children: [
              // Track
              Container(
                height: height,
                width: w,
                decoration: BoxDecoration(
                  color: c.ringTrack,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              // Fill
              TweenAnimationBuilder<double>(
                tween: Tween<double>(end: clampedSpent),
                duration: const Duration(milliseconds: 560),
                curve: Curves.easeOutCubic,
                builder: (context, val, _) {
                  final fillW =
                      val <= 0.002 ? 0.0 : math.max(height, w * val);
                  return Container(
                    height: height,
                    width: math.min(w, fillW),
                    decoration: BoxDecoration(
                      color: isOver ? c.danger : c.ink,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  );
                },
              ),
              // Ideal pace dashed vertical indigo tick
              Positioned(
                left: idealX - 1,
                top: 0,
                bottom: 0,
                child: CustomPaint(
                  size: const Size(2, double.infinity),
                  painter: _DashedTickPainter(color: c.sage),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _DashedTickPainter extends CustomPainter {
  const _DashedTickPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    const dash = 4.0;
    const gap = 3.5;
    for (double y = 0; y < size.height; y += dash + gap) {
      canvas.drawLine(
        Offset(size.width / 2, y),
        Offset(size.width / 2, math.min(size.height, y + dash)),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DashedTickPainter old) => old.color != color;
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
        borderRadius: BorderRadius.circular(size * 0.34),
      ),
      child: Icon(icon, size: iconSize, color: fg),
    );
  }
}

/// Centered floating 3-item pill dock (`Home`, `Plan`, `Stats`) paired with
/// a sleek rounded-square `+` quick-add button (v2.0 Daylight & OLED design).
class PaceBottomBar extends StatefulWidget {
  const PaceBottomBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.onAdd,
    required this.onLongPressAdd,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;
  final VoidCallback onAdd;
  final VoidCallback onLongPressAdd;

  static const double barHeight = 58;

  /// Bottom clearance inside scrolling lists so content clears the floating dock.
  static double clearanceFor(BuildContext context) {
    final bottomPadding = MediaQuery.paddingOf(context).bottom;
    return math.max(14, bottomPadding + 8) + barHeight + 22;
  }

  @override
  State<PaceBottomBar> createState() => _PaceBottomBarState();
}

class _PaceBottomBarState extends State<PaceBottomBar> {
  static const _items = [
    (icon: Icons.home_outlined, activeIcon: Icons.home_rounded, label: 'Home'),
    (
      icon: Icons.calendar_today_outlined,
      activeIcon: Icons.calendar_today_rounded,
      label: 'Plan'
    ),
    (
      icon: Icons.show_chart_rounded,
      activeIcon: Icons.show_chart_rounded,
      label: 'Stats'
    ),
  ];

  bool _addPressed = false;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final bottomPadding = MediaQuery.paddingOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        22,
        0,
        22,
        math.max(14, bottomPadding + 8),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Flexible(
            child: Container(
              height: PaceBottomBar.barHeight,
              constraints: const BoxConstraints(maxWidth: 248),
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: c.isDark ? c.surface : const Color(0xFFFFFFFF),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: c.isDark ? c.border : const Color(0xFFE6E8EC),
                  width: 0.9,
                ),
                boxShadow: c.isDark
                    ? null
                    : [
                        BoxShadow(
                          color: const Color(0xFF0F1012).withValues(alpha: 0.08),
                          blurRadius: 24,
                          offset: const Offset(0, 8),
                        ),
                      ],
              ),
              child: Row(
                children: List.generate(_items.length, (i) {
                  final item = _items[i];
                  final active = i == widget.currentIndex;
                  return Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        if (i != widget.currentIndex) {
                          HapticFeedback.selectionClick();
                        }
                        widget.onTap(i);
                      },
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            active ? item.activeIcon : item.icon,
                            size: 21,
                            color: active ? c.ink : c.muted,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            item.label,
                            maxLines: 1,
                            style: TextStyle(
                              fontFamily: PaceTheme.fontFamily,
                              fontSize: 10,
                              fontWeight:
                                  active ? FontWeight.w600 : FontWeight.w500,
                              color: active ? c.ink : c.muted,
                            ),
                          ),
                          const SizedBox(height: 2),
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            width: active ? 4 : 0,
                            height: 4,
                            decoration: BoxDecoration(
                              color: c.sage,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
          const SizedBox(width: 12),

          // Rounded-square tactile "+" button matching the showcase dock
          GestureDetector(
            onTapDown: (_) => setState(() => _addPressed = true),
            onTapCancel: () => setState(() => _addPressed = false),
            onTap: () {
              setState(() => _addPressed = false);
              HapticFeedback.mediumImpact();
              widget.onAdd();
            },
            onLongPress: () {
              setState(() => _addPressed = false);
              HapticFeedback.heavyImpact();
              widget.onLongPressAdd();
            },
            child: AnimatedScale(
              scale: _addPressed ? 0.90 : 1.0,
              duration: const Duration(milliseconds: 110),
              curve: Curves.easeOutCubic,
              child: Container(
                width: PaceBottomBar.barHeight,
                height: PaceBottomBar.barHeight,
                decoration: BoxDecoration(
                  color: c.isDark ? const Color(0xFFF5F6F8) : c.ink,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: c.isDark
                      ? null
                      : [
                          BoxShadow(
                            color:
                                const Color(0xFF0F1012).withValues(alpha: 0.16),
                            blurRadius: 18,
                            offset: const Offset(0, 6),
                          ),
                        ],
                ),
                child: Icon(
                  Icons.add_rounded,
                  semanticLabel: 'Add expense. Long press for Quick Add',
                  size: 27,
                  color: c.isDark ? const Color(0xFF000000) : Colors.white,
                ),
              ),
            ),
          ),
        ],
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
    final isCompact = compact;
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
          return Flexible(
            child: GestureDetector(
              onTap: () {
                if (i != selectedIndex) HapticFeedback.selectionClick();
                onChanged(i);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                padding: EdgeInsets.symmetric(
                  horizontal: isCompact ? 10 : 18,
                  vertical: isCompact ? 5 : 8,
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
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: PaceTheme.fontFamily,
                    fontSize: isCompact ? 11.5 : 13,
                    fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                    color: active ? c.ink : c.muted,
                  ),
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
