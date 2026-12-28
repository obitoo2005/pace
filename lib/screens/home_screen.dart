import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../state/pace_controller.dart';
import '../theme/pace_theme.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/pace_widgets.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.controller,
    required this.onOpenSettings,
    required this.onOpenBudgets,
    required this.onOpenLogForCategory,
    required this.onAddExpense,
  });

  final PaceController controller;
  final VoidCallback onOpenSettings;
  final VoidCallback onOpenBudgets;
  final ValueChanged<String?> onOpenLogForCategory;
  final VoidCallback onAddExpense;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    final glass = controller.shouldUseLiquidGlass;
    final monthName = DateFormat('MMMM').format(controller.selectedMonth);
    final isCurrentYear =
        controller.selectedMonth.year == controller.now.year;
    final headerTitle = isCurrentYear
        ? monthName
        : DateFormat('MMM yyyy').format(controller.selectedMonth);

    final remaining = controller.monthRemaining;
    final isOver = remaining < -0.004;
    final progress = controller.monthProgress;
    final ringColor =
        isOver ? c.danger : (progress >= 0.85 ? c.amber : c.sage);
    final pillBg = isOver
        ? c.dangerMist
        : (progress >= 0.85 ? c.amberMist : c.sageMist);
    final pillFg = isOver
        ? c.danger
        : (progress >= 0.85 ? c.amber : c.sage);

    final daysLeft = controller.daysLeftInSelectedMonth;
    final dailyText = controller.isPastMonth
        ? '${controller.formatMoney(controller.monthSpent)} of ${controller.formatMoney(controller.monthBudget)} spent'
        : isOver
            ? '${controller.formatMoney(remaining.abs())} over budget · $daysLeft days left'
            : '${controller.formatMoney(controller.dailySafeToSpend)} / day · $daysLeft ${daysLeft == 1 ? 'day' : 'days'} left';

    final topCategories = controller.homeTopCategories;
    final recent = controller
        .transactionsForMonth(controller.selectedMonth)
        .take(3)
        .toList();
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final navClearance = math.max(92.0, bottomInset + 84.0);
    final rollover = controller.monthRollover;

    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            GestureDetector(
              behavior: HitTestBehavior.translucent,
              onHorizontalDragEnd: (details) {
                final v = details.primaryVelocity ?? 0;
                if (v < -350) {
                  HapticFeedback.selectionClick();
                  controller.shiftMonth(1);
                } else if (v > 350) {
                  HapticFeedback.selectionClick();
                  controller.shiftMonth(-1);
                }
              },
              child: CustomScrollView(
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                slivers: [
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(24, 16, 18, navClearance + 58),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        // Header
                        Row(
                          children: [
                            GestureDetector(
                              onTap: () => _showMonthPicker(context),
                              behavior: HitTestBehavior.opaque,
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 4),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        AnimatedSwitcher(
                                          duration:
                                              const Duration(milliseconds: 220),
                                          child: Text(
                                            headerTitle,
                                            key: ValueKey(headerTitle),
                                            style: t.headlineMedium,
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        Icon(
                                          Icons.keyboard_arrow_down_rounded,
                                          size: 24,
                                          color: c.muted,
                                        ),
                                      ],
                                    ),
                                    if (controller.settings.monthStartDay > 1)
                                      Text(
                                        controller.formatPeriodRange(
                                            controller.selectedMonth),
                                        style: t.bodySmall
                                            ?.copyWith(fontSize: 11.5),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                            const Spacer(),
                            IconButton(
                              onPressed: () {
                                HapticFeedback.selectionClick();
                                onOpenSettings();
                              },
                              icon: Icon(
                                Icons.settings_outlined,
                                color: c.muted,
                                size: 23,
                              ),
                              tooltip: 'Settings',
                            ),
                          ],
                        ),
                        const SizedBox(height: 26),

                        // Hero Circular Progress Ring
                        Center(
                          child: PaceProgressRing(
                            progress: progress,
                            activeColor: ringColor,
                            trackColor: c.ringTrack,
                            size: 232,
                            strokeWidth: 11,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 280),
                                  transitionBuilder: (child, anim) =>
                                      FadeTransition(
                                    opacity: anim,
                                    child: ScaleTransition(
                                      scale:
                                          Tween<double>(begin: 0.94, end: 1.0)
                                              .animate(anim),
                                      child: child,
                                    ),
                                  ),
                                  child: Text(
                                    controller.formatMoney(remaining.abs()),
                                    key: ValueKey(
                                        '${remaining.toStringAsFixed(0)}-$isOver-${controller.currency.code}'),
                                    style: t.displayLarge?.copyWith(
                                      color: isOver ? c.danger : c.ink,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  isOver
                                      ? 'over this month'
                                      : 'left this month',
                                  style: t.bodySmall?.copyWith(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                if (rollover > 0.01) ...[
                                  const SizedBox(height: 3),
                                  Text(
                                    '+${controller.formatMoney(rollover)} rolled over',
                                    style: t.bodySmall?.copyWith(
                                      fontSize: 11,
                                      color: c.sage,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Safe-to-spend pill (subtle glass glint on Android 12+)
                        Center(
                          child: LiquidGlassSurface(
                            enabled: glass,
                            blurSigma: 14,
                            tintColor: pillBg,
                            tintOpacity: c.isDark ? 0.65 : 0.78,
                            shadowOpacity: 0.45,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 10,
                            ),
                            child: Text(
                              dailyText,
                              style: PaceTheme.tabular(
                                TextStyle(
                                  fontFamily: PaceTheme.fontFamily,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: pillFg,
                                  letterSpacing: -0.1,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 30),

                        // Top Categories Card
                        if (topCategories.isNotEmpty)
                          PaceCard(
                            padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
                            onTap: onOpenBudgets,
                            child: Column(
                              children:
                                  List.generate(topCategories.length, (i) {
                                final cat = topCategories[i];
                                final spent =
                                    controller.spentForCategory(cat.id);
                                final left = cat.monthlyLimit - spent;
                                final pct = cat.monthlyLimit > 0
                                    ? spent / cat.monthlyLimit
                                    : 0.0;
                                final isCatOver = left < -0.004;
                                final isNear = !isCatOver && pct >= 0.85;
                                final barColor = isCatOver
                                    ? c.danger
                                    : (isNear
                                        ? c.amber
                                        : cat.swatch.accent(c.isDark));
                                return Padding(
                                  padding: EdgeInsets.only(
                                    bottom:
                                        i == topCategories.length - 1 ? 0 : 18,
                                  ),
                                  child: GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () => onOpenLogForCategory(cat.id),
                                    child: Column(
                                      children: [
                                        Row(
                                          children: [
                                            PaceCategoryBadge(
                                              category: cat,
                                              size: 28,
                                              iconSize: 15,
                                            ),
                                            const SizedBox(width: 11),
                                            Expanded(
                                              child: Row(
                                                children: [
                                                  Flexible(
                                                    child: Text(
                                                      cat.name,
                                                      style:
                                                          t.titleSmall?.copyWith(
                                                        fontSize: 14.5,
                                                      ),
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                    ),
                                                  ),
                                                  if (isNear) ...[
                                                    const SizedBox(width: 6),
                                                    Container(
                                                      width: 6,
                                                      height: 6,
                                                      decoration: BoxDecoration(
                                                        color: c.amber,
                                                        shape: BoxShape.circle,
                                                      ),
                                                    ),
                                                  ],
                                                ],
                                              ),
                                            ),
                                            Text(
                                              isCatOver
                                                  ? '${controller.formatMoney(left.abs())} over'
                                                  : '${controller.formatMoney(left)} left',
                                              style: PaceTheme.tabular(
                                                TextStyle(
                                                  fontFamily:
                                                      PaceTheme.fontFamily,
                                                  fontSize: 13.5,
                                                  fontWeight: FontWeight.w500,
                                                  color: isCatOver
                                                      ? c.danger
                                                      : (isNear
                                                          ? c.amber
                                                          : c.muted),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 10),
                                        PaceProgressBar(
                                          progress: pct,
                                          color: barColor,
                                          height: 6,
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }),
                            ),
                          ),

                        if (recent.isNotEmpty) ...[
                          const SizedBox(height: 22),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: Row(
                              children: [
                                Text('RECENT', style: t.labelSmall),
                                const Spacer(),
                                GestureDetector(
                                  onTap: () => onOpenLogForCategory(null),
                                  child: Text(
                                    'See all',
                                    style: t.bodySmall?.copyWith(
                                      color: c.sage,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          PaceCard(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 6,
                            ),
                            child: Column(
                              children: List.generate(recent.length, (i) {
                                final item = recent[i];
                                final cat =
                                    controller.categoryById(item.categoryId);
                                return Column(
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 12,
                                      ),
                                      child: Row(
                                        children: [
                                          PaceCategoryBadge(
                                            category: cat,
                                            size: 32,
                                            iconSize: 16,
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Text(
                                              item.title,
                                              style: t.bodyLarge?.copyWith(
                                                fontSize: 14.5,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          Text(
                                            item.isIncome
                                                ? '+${controller.formatMoney(item.amount)}'
                                                : controller
                                                    .formatMoney(item.amount),
                                            style: PaceTheme.tabular(
                                              TextStyle(
                                                fontFamily:
                                                    PaceTheme.fontFamily,
                                                fontSize: 14.5,
                                                fontWeight: FontWeight.w600,
                                                color: item.isIncome
                                                    ? c.sage
                                                    : c.ink,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (i != recent.length - 1)
                                      Divider(height: 1, color: c.divider),
                                  ],
                                );
                              }),
                            ),
                          ),
                        ] else ...[
                          const SizedBox(height: 26),
                          Center(
                            child: Text(
                              'Tap + to log your first expense',
                              style: t.bodySmall,
                            ),
                          ),
                        ],
                      ]),
                    ),
                  ),
                ],
              ),
            ),

            // Minimal glass "+" button floating just above the capsule nav bar
            Positioned(
              right: 22,
              bottom: navClearance,
              child: _AddCircleButton(
                onTap: onAddExpense,
                glassEnabled: glass,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showMonthPicker(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: c.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        final year = controller.selectedMonth.year;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 14, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: c.divider,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 18),
                PacePeriodSwitcher(
                  label: '$year',
                  onPrev: () {
                    controller.setMonth(
                      DateTime(year - 1, controller.selectedMonth.month, 1),
                    );
                    Navigator.pop(ctx);
                  },
                  onNext: () {
                    controller.setMonth(
                      DateTime(year + 1, controller.selectedMonth.month, 1),
                    );
                    Navigator.pop(ctx);
                  },
                ),
                const SizedBox(height: 18),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 2.3,
                  ),
                  itemCount: 12,
                  itemBuilder: (_, idx) {
                    final m = idx + 1;
                    final selected = controller.selectedMonth.month == m;
                    final label = DateFormat('MMM').format(DateTime(year, m));
                    return Material(
                      color: selected ? c.ink : c.surfaceSubtle,
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () {
                          HapticFeedback.selectionClick();
                          controller.setMonth(DateTime(year, m, 1));
                          Navigator.pop(ctx);
                        },
                        child: Center(
                          child: Text(
                            label,
                            style: t.titleSmall?.copyWith(
                              color: selected ? c.background : c.ink,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _AddCircleButton extends StatefulWidget {
  const _AddCircleButton({
    required this.onTap,
    required this.glassEnabled,
  });

  final VoidCallback onTap;
  final bool glassEnabled;

  @override
  State<_AddCircleButton> createState() => _AddCircleButtonState();
}

class _AddCircleButtonState extends State<_AddCircleButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) {
        setState(() => _pressed = false);
        HapticFeedback.mediumImpact();
        widget.onTap();
      },
      child: AnimatedScale(
        scale: _pressed ? 0.90 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutCubic,
        child: LiquidGlassSurface(
          enabled: widget.glassEnabled,
          blurSigma: 20,
          tintColor: widget.glassEnabled
              ? (c.isDark ? c.sage : c.ink)
              : c.ink,
          tintOpacity: widget.glassEnabled ? (c.isDark ? 0.72 : 0.84) : null,
          borderRadius: BorderRadius.circular(999),
          shadowOpacity: 1.25,
          child: SizedBox(
            width: 58,
            height: 58,
            child: Icon(
              Icons.add_rounded,
              color: c.isDark && widget.glassEnabled
                  ? const Color(0xFF141715)
                  : c.background,
              size: 28,
            ),
          ),
        ),
      ),
    );
  }
}
