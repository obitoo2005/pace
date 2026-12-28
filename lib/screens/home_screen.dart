import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../services/pace_haptics.dart';
import '../state/pace_controller.dart';
import '../theme/pace_theme.dart';
import '../widgets/pace_widgets.dart';
import 'auto_capture_screen.dart';
import 'challenges_screen.dart';
import 'cooling_off_screen.dart';
import 'should_i_buy_sheet.dart';
import 'splits_screen.dart';

class HomeScreen extends StatefulWidget {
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
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Null = live today/month view; non-null = Time-Machine replay day index (1..totalDays)
  int? _replayDay;

  PaceController get controller => widget.controller;
  VoidCallback get onOpenSettings => widget.onOpenSettings;
  VoidCallback get onOpenBudgets => widget.onOpenBudgets;
  ValueChanged<String?> get onOpenLogForCategory => widget.onOpenLogForCategory;
  VoidCallback get onAddExpense => widget.onAddExpense;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    final monthName = DateFormat('MMMM').format(controller.selectedMonth);
    final isCurrentYear =
        controller.selectedMonth.year == controller.now.year;
    final headerTitle = isCurrentYear
        ? monthName
        : DateFormat('MMM yyyy').format(controller.selectedMonth);

    final bounds = controller.periodBounds(controller.selectedMonth);
    final totalDays = bounds.totalDays;
    final maxSliderDay = controller.isCurrentMonth
        ? controller.now.difference(bounds.start).inDays.clamp(0, totalDays - 1) + 1
        : totalDays;
    final activeReplayDay = _replayDay?.clamp(1, math.max(1, maxSliderDay)).toInt();
    final replayCutoff = activeReplayDay != null
        ? DateTime(bounds.start.year, bounds.start.month, bounds.start.day)
            .add(Duration(days: activeReplayDay - 1))
        : null;
    final replaySnap = replayCutoff != null
        ? controller.snapshotAtDay(controller.selectedMonth, replayCutoff)
        : null;

    final displayedSpent = replaySnap?.spent ?? controller.monthSpent;
    final remaining = replaySnap?.remaining ?? controller.monthRemaining;
    final isOver = remaining < -0.004;
    final progress = replaySnap?.progress ?? controller.monthProgress;
    final ringColor =
        isOver ? c.danger : (progress >= 0.85 ? c.amber : c.sage);
    final pillBg = isOver
        ? c.dangerMist
        : (progress >= 0.85 ? c.amberMist : c.sageMist);
    final pillFg = isOver
        ? c.danger
        : (progress >= 0.85 ? c.amber : c.sage);

    final daysLeft = controller.daysLeftInSelectedMonth;
    final dailyText = replayCutoff != null
        ? 'Replaying ${DateFormat('MMM d').format(replayCutoff)} · ${controller.displayMoney(displayedSpent)} spent'
        : controller.isPastMonth
            ? '${controller.displayMoney(controller.monthSpent)} of ${controller.displayMoney(controller.monthBudget)} spent'
            : isOver
                ? '${controller.displayMoney(remaining.abs())} over budget · $daysLeft days left'
                : '${controller.displayMoney(controller.dailySafeToSpend)} / day · $daysLeft ${daysLeft == 1 ? 'day' : 'days'} left';
    final forecast = (controller.isPastMonth || replayCutoff != null)
        ? null
        : controller.forecastForMonth(controller.selectedMonth);
    final pendingCaptures = controller.pendingCaptures;

    final topCategories = controller.homeTopCategories;
    final recent = replaySnap?.recent ??
        controller
            .transactionsForMonth(controller.selectedMonth)
            .take(3)
            .toList();
    final bottomClearance = PaceBottomBar.clearanceFor(context);
    final rollover = controller.monthRollover;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final ringSize = (screenWidth * 0.56).clamp(196.0, 232.0);
    final nearbyPlace = controller.nearbyPlace;
    final activeChallenge = controller.activeChallenges.firstOrNull;

    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        bottom: false,
        child: GestureDetector(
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
                padding: EdgeInsets.fromLTRB(22, 14, 22, bottomClearance + 14),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    // Header
                    Row(
                      children: [
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: GestureDetector(
                              onTap: () => _showMonthPicker(context),
                              onLongPress: () => _showProfileSwitcher(context),
                              behavior: HitTestBehavior.opaque,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: 4),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.centerLeft,
                                      child: Row(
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
                                    ),
                                    if (controller.settings.monthStartDay > 1)
                                      Text(
                                        controller.formatPeriodRange(
                                            controller.selectedMonth),
                                        style: t.bodySmall?.copyWith(fontSize: 11.5),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        if (controller.profiles.length > 1 ||
                            controller.activeProfile.id != 'personal')
                          Padding(
                            padding: const EdgeInsets.only(right: 4),
                            child: ActionChip(
                              label: Text(
                                controller.activeProfile.name.toUpperCase(),
                                style: TextStyle(
                                  fontFamily: PaceTheme.fontFamily,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.6,
                                  color: c.muted,
                                ),
                              ),
                              backgroundColor: c.surfaceSubtle,
                              side: BorderSide.none,
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.symmetric(horizontal: 4),
                              shape: const StadiumBorder(),
                              onPressed: () => _showProfileSwitcher(context),
                            ),
                          ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            controller.togglePrivacyBlur();
                          },
                          icon: Icon(
                            controller.settings.privacyBlurEnabled
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            color: controller.settings.privacyBlurEnabled
                                ? c.sage
                                : c.muted,
                            size: 21,
                          ),
                          tooltip: 'Hide amounts',
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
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
                    const SizedBox(height: 24),

                    // Hero Circular Progress Ring
                    Center(
                      child: PaceProgressRing(
                        progress: progress,
                        activeColor: ringColor,
                        trackColor: c.ringTrack,
                        size: ringSize,
                        strokeWidth: 11,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 26),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 280),
                                transitionBuilder: (child, anim) =>
                                    FadeTransition(
                                  opacity: anim,
                                  child: ScaleTransition(
                                    scale: Tween<double>(begin: 0.94, end: 1.0)
                                        .animate(anim),
                                    child: child,
                                  ),
                                ),
                                child: FittedBox(
                                  key: ValueKey(
                                      '${remaining.toStringAsFixed(0)}-$isOver-${controller.currency.code}'),
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    controller.displayMoney(remaining.abs()),
                                    maxLines: 1,
                                    style: t.displayLarge?.copyWith(
                                      color: isOver ? c.danger : c.ink,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                isOver ? 'over this month' : 'left this month',
                                style: t.bodySmall?.copyWith(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                                maxLines: 1,
                              ),
                              if (rollover > 0.01) ...[
                                const SizedBox(height: 3),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    '+${controller.displayMoney(rollover)} rolled over',
                                    style: t.bodySmall?.copyWith(
                                      fontSize: 11,
                                      color: c.sage,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),

                    // Minimalist Time-Machine day scrubber
                    if (totalDays > 1 && controller.monthSpent > 0.01) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Row(
                          children: [
                            Expanded(
                              child: SliderTheme(
                                data: SliderTheme.of(context).copyWith(
                                  trackHeight: 1.8,
                                  thumbShape: const RoundSliderThumbShape(
                                    enabledThumbRadius: 5.5,
                                  ),
                                  overlayShape: const RoundSliderOverlayShape(
                                    overlayRadius: 12,
                                  ),
                                  activeTrackColor: c.sage,
                                  inactiveTrackColor: c.ringTrack,
                                  thumbColor: c.sage,
                                ),
                                child: Slider(
                                  value: (activeReplayDay ?? maxSliderDay)
                                      .toDouble()
                                      .clamp(1.0, math.max(1, maxSliderDay).toDouble()),
                                  min: 1,
                                  max: math.max(2, maxSliderDay).toDouble(),
                                  divisions: math.max(1, maxSliderDay - 1),
                                  onChanged: (v) {
                                    final next = v.round();
                                    if (next != _replayDay) {
                                      PaceHaptics.dialTick();
                                      setState(() {
                                        _replayDay =
                                            next == maxSliderDay ? null : next;
                                      });
                                    }
                                  },
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            GestureDetector(
                              onTap: activeReplayDay != null
                                  ? () {
                                      PaceHaptics.softSnap();
                                      setState(() => _replayDay = null);
                                    }
                                  : null,
                              child: Text(
                                activeReplayDay != null
                                    ? 'DAY $activeReplayDay ↺'
                                    : 'DAY $maxSliderDay',
                                style: PaceTheme.tabular(
                                  TextStyle(
                                    fontFamily: PaceTheme.fontFamily,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.7,
                                    color: activeReplayDay != null
                                        ? c.sage
                                        : c.muted,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                    ],

                    // Safe-to-spend tonal pill (native Material 3 surface)
                    Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: pillBg,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            dailyText,
                            maxLines: 1,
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
                    ),
                    if (forecast != null &&
                        (forecast.upcomingRecurring > 0.01 ||
                            controller.monthSpent > 0.01)) ...[
                      const SizedBox(height: 8),
                      Center(
                        child: Text(
                          _forecastCaption(forecast),
                          textAlign: TextAlign.center,
                          style: t.bodySmall?.copyWith(
                            fontSize: 11.5,
                            color: forecast.projectedMonthEndBalance < -0.004
                                ? c.danger
                                : c.muted,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                    if (controller.totalOwedToMe > 0.01) ...[
                      const SizedBox(height: 6),
                      Center(
                        child: GestureDetector(
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  SplitsScreen(controller: controller),
                            ),
                          ),
                          child: Text(
                            '${controller.displayMoney(controller.totalOwedToMe)} owed to you · View splits',
                            style: t.bodySmall?.copyWith(
                              fontSize: 11.5,
                              color: c.amber,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                    if (pendingCaptures.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Center(
                        child: ActionChip(
                          avatar: Icon(Icons.notifications_active_outlined,
                              size: 16, color: c.sage),
                          label: Text(
                            '${pendingCaptures.length} detected ${pendingCaptures.length == 1 ? 'payment' : 'payments'}',
                            style: t.bodySmall?.copyWith(
                              color: c.sage,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          backgroundColor: c.sageMist,
                          side: BorderSide.none,
                          shape: const StadiumBorder(),
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  AutoCaptureScreen(controller: controller),
                            ),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    Center(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        alignment: WrapAlignment.center,
                        children: [
                          ActionChip(
                            avatar: Icon(
                              Icons.calculate_outlined,
                              size: 15,
                              color: c.ink,
                            ),
                            label: Text(
                              'Should I buy?',
                              style: t.bodySmall?.copyWith(
                                color: c.ink,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            backgroundColor: c.surface,
                            side: BorderSide(
                              color: c.isDark ? c.border : c.divider,
                              width: 0.8,
                            ),
                            shape: const StadiumBorder(),
                            visualDensity: VisualDensity.compact,
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              showShouldIBuySheet(
                                context,
                                controller: controller,
                              );
                            },
                          ),
                          if (nearbyPlace != null)
                            ActionChip(
                              avatar: Icon(
                                Icons.location_on_outlined,
                                size: 15,
                                color: c.sage,
                              ),
                              label: Text(
                                '${nearbyPlace.name} ${controller.formatMoney(nearbyPlace.defaultAmount)}',
                                style: t.bodySmall?.copyWith(
                                  color: c.sage,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              backgroundColor: c.sageMist,
                              side: BorderSide.none,
                              shape: const StadiumBorder(),
                              visualDensity: VisualDensity.compact,
                              onPressed: () async {
                                PaceHaptics.saveConfirm();
                                await controller.saveTransaction(
                                  TransactionItem(
                                    id: 'tx_geo_${controller.now.microsecondsSinceEpoch}',
                                    title: nearbyPlace.name,
                                    amount: nearbyPlace.defaultAmount,
                                    isIncome: false,
                                    categoryId: nearbyPlace.categoryId,
                                    date: controller.now,
                                    note: 'Nearby quick log',
                                    createdAt: controller.now,
                                  ),
                                );
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Logged ${nearbyPlace.name} (${controller.formatMoney(nearbyPlace.defaultAmount)})',
                                      ),
                                    ),
                                  );
                                }
                              },
                            ),
                          if (activeChallenge != null)
                            ActionChip(
                              avatar: Icon(
                                Icons.bolt_rounded,
                                size: 15,
                                color: c.sage,
                              ),
                              label: Text(
                                '${activeChallenge.title} · D${activeChallenge.daysElapsed(controller.now)}/${activeChallenge.targetDays}',
                                style: t.bodySmall?.copyWith(
                                  color: c.sage,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              backgroundColor: c.sageMist,
                              side: BorderSide.none,
                              shape: const StadiumBorder(),
                              visualDensity: VisualDensity.compact,
                              onPressed: () {
                                PaceHaptics.dialTick();
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => ChallengesScreen(
                                      controller: controller,
                                    ),
                                  ),
                                );
                              },
                            ),
                          if (controller.waitingCoolingOffItems.isNotEmpty)
                            ActionChip(
                              avatar: Icon(
                                Icons.hourglass_bottom_rounded,
                                size: 15,
                                color: c.amber,
                              ),
                              label: Text(
                                '${controller.waitingCoolingOffItems.length} cooling off',
                                style: t.bodySmall?.copyWith(
                                  color: c.amber,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              backgroundColor: c.amberMist,
                              side: BorderSide.none,
                              shape: const StadiumBorder(),
                              visualDensity: VisualDensity.compact,
                              onPressed: () {
                                HapticFeedback.selectionClick();
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => CoolingOffScreen(
                                      controller: controller,
                                    ),
                                  ),
                                );
                              },
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),

                    // Top Categories Card
                    if (topCategories.isNotEmpty)
                      PaceCard(
                        padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
                        onTap: onOpenBudgets,
                        child: Column(
                          children: List.generate(topCategories.length, (i) {
                            final cat = topCategories[i];
                            final spent = replaySnap != null
                                ? (replaySnap.categorySpent[cat.id] ?? 0.0)
                                : controller.spentForCategory(cat.id);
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
                                bottom: i == topCategories.length - 1 ? 0 : 18,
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
                                                  style: t.titleSmall?.copyWith(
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
                                        const SizedBox(width: 10),
                                        Text(
                                          isCatOver
                                              ? '${controller.displayMoney(left.abs())} over'
                                              : '${controller.displayMoney(left)} left',
                                          style: PaceTheme.tabular(
                                            TextStyle(
                                              fontFamily: PaceTheme.fontFamily,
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
                                      const SizedBox(width: 10),
                                      Text(
                                        item.isIncome
                                            ? '+${controller.displayMoney(item.amount)}'
                                            : controller
                                                .displayMoney(item.amount),
                                        style: PaceTheme.tabular(
                                          TextStyle(
                                            fontFamily: PaceTheme.fontFamily,
                                            fontSize: 14.5,
                                            fontWeight: FontWeight.w600,
                                            color:
                                                item.isIncome ? c.sage : c.ink,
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
                      const SizedBox(height: 22),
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
      ),
    );
  }

  String _forecastCaption(dynamic forecast) {
    final parts = <String>[];
    if (forecast.upcomingRecurring > 0.01) {
      parts.add('${controller.displayMoney(forecast.upcomingRecurring)} bills due');
    }
    if (forecast.projectedRunOutDay != null) {
      parts.add(
        'Runs out ${DateFormat('MMM d').format(forecast.projectedRunOutDay)} at this pace',
      );
    } else if (controller.monthSpent > 0.01) {
      final end = forecast.projectedMonthEndBalance as double;
      parts.add(
        end >= 0
            ? 'Projected +${controller.displayMoney(end)} left'
            : 'Projected ${controller.displayMoney(end.abs())} over',
      );
    }
    return parts.join(' · ');
  }

  void _showProfileSwitcher(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: c.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 14, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: c.divider,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text('Ledgers', style: t.headlineSmall),
              const SizedBox(height: 4),
              Text(
                'Each profile lives in its own offline SQLite database.',
                style: t.bodySmall,
              ),
              const SizedBox(height: 12),
              ...controller.profiles.map((p) {
                final active = p.id == controller.activeProfile.id;
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    p.id == 'personal'
                        ? Icons.person_outline_rounded
                        : Icons.home_outlined,
                    color: active ? c.sage : c.muted,
                  ),
                  title: Text(p.name, style: t.titleSmall),
                  trailing: active
                      ? Icon(Icons.check_circle_rounded, color: c.sage)
                      : (p.id != 'personal'
                          ? IconButton(
                              icon: Icon(Icons.delete_outline_rounded,
                                  size: 18, color: c.muted),
                              onPressed: () async {
                                await controller.deleteProfile(p.id);
                                if (ctx.mounted) Navigator.pop(ctx);
                              },
                            )
                          : null),
                  onTap: () async {
                    PaceHaptics.saveConfirm();
                    await controller.switchToProfile(p.id);
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                );
              }),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('New household ledger'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: c.ink,
                    side: BorderSide(color: c.border),
                    shape: const StadiumBorder(),
                  ),
                  onPressed: () async {
                    Navigator.pop(ctx);
                    final nameCtrl = TextEditingController();
                    final created = await showDialog<String>(
                      context: context,
                      builder: (dCtx) => AlertDialog(
                        backgroundColor: c.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                        title: Text('New ledger', style: t.titleMedium),
                        content: TextField(
                          controller: nameCtrl,
                          autofocus: true,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(
                            hintText: 'e.g. Shared House, Business',
                          ),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(dCtx),
                            child: Text('Cancel',
                                style: TextStyle(color: c.muted)),
                          ),
                          FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: c.ink,
                              foregroundColor: c.background,
                              shape: const StadiumBorder(),
                            ),
                            onPressed: () =>
                                Navigator.pop(dCtx, nameCtrl.text.trim()),
                            child: const Text('Create'),
                          ),
                        ],
                      ),
                    );
                    if (created != null && created.isNotEmpty) {
                      final prof = await controller.createProfile(created);
                      await controller.switchToProfile(prof.id);
                    }
                  },
                ),
              ),
            ],
          ),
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
          child: SingleChildScrollView(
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
