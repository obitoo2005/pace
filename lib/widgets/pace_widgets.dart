import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../theme/pace_theme.dart';

/// Flat hairline card for the Pure Swiss Minimal aesthetic.
///
/// White surface, 1 px neutral border, 20 px radius and no drop shadow. Pass
/// `borderColor: Colors.transparent` for borderless groupings and [color] to
/// tint a surface (e.g. obsidian virtual cards).
class PaceCard extends StatelessWidget {
  const PaceCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.color,
    this.radius = PaceRadii.lg,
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
    final effectiveBorder = borderColor ?? c.border;
    final borderRadius = BorderRadius.circular(radius);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: borderRadius,
        border: effectiveBorder == Colors.transparent
            ? null
            : Border.all(color: effectiveBorder, width: 1),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: borderRadius,
        child: InkWell(
          onTap: onTap,
          borderRadius: borderRadius,
          splashColor: c.ink.withValues(alpha: 0.03),
          highlightColor: Colors.transparent,
          child: Padding(padding: padding, child: child),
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

/// Ultra-thin hairline rounded progress bar (3 px by default).
class PaceProgressBar extends StatelessWidget {
  const PaceProgressBar({
    super.key,
    required this.progress,
    required this.color,
    this.trackColor,
    this.height = 3,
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
              final fillWidth = value <= 0
                  ? 0.0
                  : math.min(width, math.max(height, width * value));
              return Container(
                width: fillWidth,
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

/// Monochrome obsidian rounded-square initial badge for timeline merchants.
class PaceInitialBadge extends StatelessWidget {
  const PaceInitialBadge({super.key, required this.title, this.size = 40});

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
        color: c.inkSoft,
        borderRadius: BorderRadius.circular(size * 0.28),
        border: c.isDark
            ? Border.all(color: Colors.white.withValues(alpha: 0.08), width: 1)
            : null,
      ),
      child: Center(
        child: Text(
          letter,
          style: TextStyle(
            fontFamily: PaceTheme.fontFamily,
            fontSize: size * 0.38,
            fontWeight: FontWeight.w600,
            color: Colors.white,
            height: 1,
          ),
        ),
      ),
    );
  }
}

/// Crisp capsule horizontal balance meter with an ideal-pace tick.
class PaceCapsuleBalanceBar extends StatelessWidget {
  const PaceCapsuleBalanceBar({
    super.key,
    required this.spentProgress,
    required this.idealProgress,
    required this.isOver,
    this.height = 8,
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
              Container(
                height: height,
                width: w,
                decoration: BoxDecoration(
                  color: c.ringTrack,
                  borderRadius: BorderRadius.circular(PaceRadii.pill),
                ),
              ),
              TweenAnimationBuilder<double>(
                tween: Tween<double>(end: clampedSpent),
                duration: const Duration(milliseconds: 560),
                curve: Curves.easeOutCubic,
                builder: (context, val, _) {
                  final fillW = val <= 0.002 ? 0.0 : math.max(height, w * val);
                  return Container(
                    height: height,
                    width: math.min(w, fillW),
                    decoration: BoxDecoration(
                      color: isOver ? c.danger : c.ink,
                      borderRadius: BorderRadius.circular(PaceRadii.pill),
                    ),
                  );
                },
              ),
              Positioned(
                left: idealX - 1,
                top: 0,
                bottom: 0,
                child: CustomPaint(
                  size: const Size(2, double.infinity),
                  painter: _DashedTickPainter(color: c.mutedSoft),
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
      ..strokeWidth = 1.6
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

/// Monochrome obsidian rounded-square category badge with a crisp white icon.
class PaceCategoryBadge extends StatelessWidget {
  const PaceCategoryBadge({
    super.key,
    required this.category,
    this.size = 40,
    this.iconSize = 19,
  });

  final BudgetCategory? category;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final icon = category?.icon ?? Icons.category_outlined;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: c.inkSoft,
        borderRadius: BorderRadius.circular(size * 0.28),
        border: c.isDark
            ? Border.all(color: Colors.white.withValues(alpha: 0.08), width: 1)
            : null,
      ),
      child: Icon(icon, size: iconSize, color: Colors.white),
    );
  }
}

/// Floating frosted capsule dock with 5 slots: Home, Plan, [+] Stats, Profile.
///
/// The centre slot is a solid-ink circular add button. Labels stay compact so
/// every slot is reachable one-handed and accessible by text.
class PaceBottomBar extends StatefulWidget {
  const PaceBottomBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.onAdd,
    required this.onLongPressAdd,
    required this.onProfile,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;
  final VoidCallback onAdd;
  final VoidCallback onLongPressAdd;
  final VoidCallback onProfile;

  static const double barHeight = 64;

  /// Bottom clearance inside scrolling lists so content clears the floating dock.
  static double clearanceFor(BuildContext context) {
    final bottomPadding = MediaQuery.paddingOf(context).bottom;
    return math.max(14, bottomPadding + 8) + barHeight + 22;
  }

  @override
  State<PaceBottomBar> createState() => _PaceBottomBarState();
}

class _PaceBottomBarState extends State<PaceBottomBar> {
  static const _leftItems = [
    (
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
      label: 'Home',
      tab: 0,
    ),
    (
      icon: Icons.calendar_today_outlined,
      activeIcon: Icons.calendar_today_rounded,
      label: 'Plan',
      tab: 1,
    ),
  ];

  static const _rightItems = [
    (
      icon: Icons.bar_chart_outlined,
      activeIcon: Icons.bar_chart_rounded,
      label: 'Stats',
      tab: 2,
    ),
  ];

  bool _addPressed = false;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final bottomPadding = MediaQuery.paddingOf(context).bottom;
    final dockSurface = c.isDark
        ? const Color(0xFF121214).withValues(alpha: 0.94)
        : Colors.white.withValues(alpha: 0.94);

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, math.max(14, bottomPadding + 8)),
      // heightFactor: 1 keeps the dock shrink-wrapped vertically so it sits at
      // the bottom of the Scaffold slot instead of expanding to fill it.
      child: Align(
        alignment: Alignment.bottomCenter,
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(PaceRadii.pill),
              boxShadow: PaceShadows.dock(c.isDark),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(PaceRadii.pill),
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: Container(
                  height: PaceBottomBar.barHeight,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(
                    color: dockSurface,
                    borderRadius: BorderRadius.circular(PaceRadii.pill),
                    border: Border.all(
                      color: c.isDark
                          ? const Color(0xFF2A2A2F)
                          : const Color(0xFFECEDEF),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      for (final item in _leftItems)
                        Expanded(
                          child: _DockItem(
                            icon: item.icon,
                            activeIcon: item.activeIcon,
                            label: item.label,
                            active: widget.currentIndex == item.tab,
                            onTap: () {
                              if (widget.currentIndex != item.tab) {
                                HapticFeedback.selectionClick();
                              }
                              widget.onTap(item.tab);
                            },
                          ),
                        ),
                      Expanded(child: _buildAddButton(c)),
                      for (final item in _rightItems)
                        Expanded(
                          child: _DockItem(
                            icon: item.icon,
                            activeIcon: item.activeIcon,
                            label: item.label,
                            active: widget.currentIndex == item.tab,
                            onTap: () {
                              if (widget.currentIndex != item.tab) {
                                HapticFeedback.selectionClick();
                              }
                              widget.onTap(item.tab);
                            },
                          ),
                        ),
                      Expanded(
                        child: _DockItem(
                          icon: Icons.person_outline_rounded,
                          activeIcon: Icons.person_rounded,
                          label: 'Profile',
                          active: false,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            widget.onProfile();
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAddButton(PaceColors c) {
    final bg = c.isDark ? const Color(0xFFF4F4F5) : const Color(0xFF111111);
    final fg = c.isDark ? const Color(0xFF111111) : Colors.white;
    return Center(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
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
          scale: _addPressed ? 0.92 : 1.0,
          duration: const Duration(milliseconds: 110),
          curve: Curves.easeOutCubic,
          child: Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
            child: Icon(
              Icons.add_rounded,
              semanticLabel: 'Add expense. Long press for Quick Add',
              size: 26,
              color: fg,
            ),
          ),
        ),
      ),
    );
  }
}

class _DockItem extends StatelessWidget {
  const _DockItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            active ? activeIcon : icon,
            size: 21,
            color: active ? c.ink : c.mutedSoft,
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.fade,
            softWrap: false,
            style: TextStyle(
              fontFamily: PaceTheme.fontFamily,
              fontSize: 9.5,
              height: 1.1,
              letterSpacing: 0.1,
              fontWeight: active ? FontWeight.w600 : FontWeight.w500,
              color: active ? c.ink : c.mutedSoft,
            ),
          ),
        ],
      ),
    );
  }
}

/// Gray pill segmented control (Expense · Income, Week · Month · Year).
class PaceSegmentedToggle extends StatelessWidget {
  const PaceSegmentedToggle({
    super.key,
    required this.options,
    required this.selectedIndex,
    required this.onChanged,
    this.compact = false,
    this.expand = false,
  });

  final List<String> options;
  final int selectedIndex;
  final ValueChanged<int> onChanged;
  final bool compact;

  /// When true, fills the available width with equal segments.
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final activeFill = c.isDark ? const Color(0xFF2A2A2F) : Colors.white;
    final activeBorder = c.isDark
        ? const Color(0xFF3A3A40)
        : const Color(0xFFE1E3E8);

    final children = List.generate(options.length, (i) {
      final active = i == selectedIndex;
      final segment = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (i != selectedIndex) HapticFeedback.selectionClick();
          onChanged(i);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          padding: EdgeInsets.symmetric(
            horizontal: expand ? 6 : (compact ? 11 : 17),
            vertical: compact ? 6 : 8,
          ),
          decoration: BoxDecoration(
            color: active ? activeFill : Colors.transparent,
            borderRadius: BorderRadius.circular(PaceRadii.pill),
            border: Border.all(
              color: active ? activeBorder : Colors.transparent,
              width: 0.8,
            ),
          ),
          child: Text(
            options[i],
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: PaceTheme.fontFamily,
              fontSize: compact ? 12 : 13,
              height: 1.15,
              fontWeight: active ? FontWeight.w600 : FontWeight.w500,
              color: active ? c.ink : c.muted,
            ),
          ),
        ),
      );
      return expand ? Expanded(child: segment) : Flexible(child: segment);
    });

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: c.surfaceSubtle,
        borderRadius: BorderRadius.circular(PaceRadii.pill),
      ),
      child: Row(
        mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
        children: children,
      ),
    );
  }
}

/// Minimal `< December >` period switcher.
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
        Flexible(
          child: GestureDetector(
            onTap: onTapLabel,
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              child: Text(
                label,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w600),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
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
      borderRadius: BorderRadius.circular(PaceRadii.pill),
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Icon(icon, size: 20, color: color),
      ),
    );
  }
}

/// Small uppercase muted section header with optional right-aligned action.
class PaceSectionHeader extends StatelessWidget {
  const PaceSectionHeader({
    super.key,
    required this.label,
    this.trailing,
    this.onTapTrailing,
    this.padding = EdgeInsets.zero,
  });

  final String label;
  final String? trailing;
  final VoidCallback? onTapTrailing;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: padding,
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.labelSmall?.copyWith(
                color: c.muted,
                letterSpacing: 1.1,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 10),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onTapTrailing,
              child: Text(
                trailing!,
                style: t.bodySmall?.copyWith(
                  color: onTapTrailing != null ? c.ink : c.muted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Hairline divider with an optional leading indent.
class PaceHairline extends StatelessWidget {
  const PaceHairline({super.key, this.indent = 0});

  final double indent;

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 1,
      thickness: 1,
      indent: indent,
      color: context.pace.divider,
    );
  }
}

/// The single chromatic accent in the system: a soft green delta pill.
class PaceDeltaPill extends StatelessWidget {
  const PaceDeltaPill({
    super.key,
    required this.label,
    this.positive = true,
    this.compact = false,
  });

  final String label;
  final bool positive;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 4 : 5,
      ),
      decoration: BoxDecoration(
        color: positive ? c.positiveMist : c.surfaceSubtle,
        borderRadius: BorderRadius.circular(PaceRadii.pill),
      ),
      child: Text(
        label,
        maxLines: 1,
        style: PaceTheme.tabular(
          TextStyle(
            fontFamily: PaceTheme.fontFamily,
            fontSize: compact ? 11 : 12,
            height: 1.1,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.1,
            color: positive ? c.positive : c.muted,
          ),
        ),
      ),
    );
  }
}

/// Minimal pill chip used for secondary plan tools and quick filters.
class PacePillChip extends StatelessWidget {
  const PacePillChip({
    super.key,
    required this.label,
    this.icon,
    this.onTap,
    this.selected = false,
    this.trailingIcon,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool selected;
  final IconData? trailingIcon;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final fg = selected
        ? (c.isDark ? const Color(0xFF0B0B0D) : Colors.white)
        : c.ink;
    return Material(
      color: selected
          ? c.ink
          : (c.isDark ? c.surfaceSubtle : const Color(0xFFF5F6F8)),
      borderRadius: BorderRadius.circular(PaceRadii.pill),
      child: InkWell(
        onTap: onTap == null
            ? null
            : () {
                HapticFeedback.selectionClick();
                onTap!();
              },
        borderRadius: BorderRadius.circular(PaceRadii.pill),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 15, color: selected ? fg : c.muted),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  fontFamily: PaceTheme.fontFamily,
                  fontSize: 12.5,
                  height: 1.15,
                  fontWeight: FontWeight.w500,
                  color: fg,
                ),
              ),
              if (trailingIcon != null) ...[
                const SizedBox(width: 4),
                Icon(trailingIcon, size: 14, color: c.muted),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
