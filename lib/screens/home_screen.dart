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
import 'coach_screen.dart';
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
    final monthPill = DateFormat('MMM yyyy')
        .format(controller.selectedMonth)
        .toUpperCase();

    final bounds = controller.periodBounds(controller.selectedMonth);
    final totalDays = bounds.totalDays;
    final maxSliderDay = controller.isCurrentMonth
        ? controller.now
                  .difference(bounds.start)
                  .inDays
                  .clamp(0, totalDays - 1) +
              1
        : totalDays;
    final canReplay = maxSliderDay > 1 && controller.monthSpent > 0.01;
    final activeReplayDay = canReplay
        ? _replayDay?.clamp(1, maxSliderDay).toInt()
        : null;
    final replayCutoff = activeReplayDay != null
        ? DateTime(
            bounds.start.year,
            bounds.start.month,
            bounds.start.day,
          ).add(Duration(days: activeReplayDay - 1))
        : null;
    final replaySnap = replayCutoff != null
        ? controller.snapshotAtDay(controller.selectedMonth, replayCutoff)
        : null;

    final displayedSpent = replaySnap?.spent ?? controller.monthSpent;
    final remaining = replaySnap?.remaining ?? controller.monthRemaining;
    final isOver = remaining < -0.004;

    final daysLeft = controller.daysLeftInSelectedMonth;
    final heroAmountText = replayCutoff != null
        ? controller.displayMoney(remaining.abs())
        : controller.isPastMonth
        ? controller.displayMoney(controller.monthRemaining.abs())
        : isOver
        ? controller.displayMoney(remaining.abs())
        : controller.displayMoney(controller.dailySafeToSpend);
    final heroSubtitle = replayCutoff != null
        ? '${DateFormat('MMM d').format(replayCutoff)} · ${isOver ? 'over budget' : 'left on this day'}'
        : controller.isPastMonth
        ? (isOver ? 'over budget' : 'left this month')
        : isOver
        ? 'over budget'
        : 'safe to spend today';

    final forecast = (controller.isPastMonth || replayCutoff != null)
        ? null
        : controller.forecastForMonth(controller.selectedMonth);
    final pendingCaptures = controller.pendingCaptures;
    final recent =
        replaySnap?.recent ??
        controller
            .transactionsForMonth(controller.selectedMonth)
            .take(4)
            .toList();
    final bottomClearance = PaceBottomBar.clearanceFor(context);
    final nearbyPlace = controller.nearbyPlace;
    final activeChallenge = controller.activeChallenges.firstOrNull;
    final vaultTotal = controller.totalSavedBySkipping;
    final topCoachTip = replayCutoff == null ? controller.topCoachTip : null;
    final chartPoints = controller.paceCurveForMonth(controller.selectedMonth);
    final activeChartIdx =
        (activeReplayDay != null
                ? (activeReplayDay - 1).clamp(
                    0,
                    math.max(0, chartPoints.length - 1),
                  )
                : (chartPoints.isEmpty
                      ? 0
                      : chartPoints
                            .lastIndexWhere((p) => !p.isFuture)
                            .clamp(0, chartPoints.length - 1)))
            .toInt();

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
                padding: EdgeInsets.fromLTRB(
                  PaceSpacing.screenH,
                  14,
                  PaceSpacing.screenH,
                  bottomClearance + 12,
                ),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    // ── Top bar: muted period label · days left · privacy · settings
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => _showMonthPicker(context),
                            onLongPress: () => _showProfileSwitcher(context),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: Text(
                                monthPill,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: t.labelSmall?.copyWith(
                                  fontSize: 11.5,
                                  letterSpacing: 1.0,
                                  fontWeight: FontWeight.w600,
                                  color: c.muted,
                                ),
                              ),
                            ),
                          ),
                        ),
                        Flexible(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (!controller.isPastMonth)
                                Flexible(
                                  child: Padding(
                                    padding: const EdgeInsets.only(right: 4),
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.centerRight,
                                      child: Text(
                                        '$daysLeft ${daysLeft == 1 ? 'day' : 'days'} left',
                                        maxLines: 1,
                                        style: PaceTheme.tabular(
                                          t.bodySmall?.copyWith(
                                            fontSize: 11.5,
                                            color: c.muted,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              _TopIconButton(
                                tooltip: 'Hide amounts',
                                icon: controller.settings.privacyBlurEnabled
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                color: controller.settings.privacyBlurEnabled
                                    ? c.ink
                                    : c.muted,
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  controller.togglePrivacyBlur();
                                },
                              ),
                              _TopIconButton(
                                tooltip: 'Settings',
                                icon: Icons.settings_outlined,
                                color: c.muted,
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  onOpenSettings();
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    // ── Hero: large left-aligned balance + optional delta pill
                    const SizedBox(height: 24),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Flexible(
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 220),
                            child: FittedBox(
                              key: ValueKey(
                                '$heroAmountText-$isOver-${controller.currency.code}',
                              ),
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                heroAmountText,
                                maxLines: 1,
                                style: PaceTheme.tabular(
                                  t.displayLarge!.copyWith(
                                    fontSize: 46,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -2.0,
                                    height: 1.0,
                                    color: isOver ? c.danger : c.ink,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        if (_deltaPill(context) case final pill?) ...[
                          const SizedBox(width: 10),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: pill,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      heroSubtitle,
                      style: t.bodyMedium?.copyWith(
                        color: isOver ? c.danger : c.muted,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),

                    // ── Smooth charcoal cumulative balance chart with soft fade
                    const SizedBox(height: 18),
                    _HomeBalanceChart(
                      points: chartPoints,
                      activeIndex: activeChartIdx,
                    ),
                    const SizedBox(height: 8),

                    // Spent / left micro-summary
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${controller.displayMoney(displayedSpent)} spent',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: PaceTheme.tabular(
                              t.bodySmall?.copyWith(fontSize: 12),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          isOver
                              ? '${controller.displayMoney(remaining.abs())} over'
                              : '${controller.displayMoney(remaining)} left',
                          maxLines: 1,
                          style: PaceTheme.tabular(
                            t.bodySmall?.copyWith(
                              fontSize: 12,
                              color: isOver ? c.danger : c.muted,
                            ),
                          ),
                        ),
                      ],
                    ),

                    // ── Whisper-quiet Time-Machine day scrubber (kept for replay)
                    if (canReplay) ...[
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Expanded(
                            child: SliderTheme(
                              data: SliderTheme.of(context).copyWith(
                                trackHeight: 2,
                                thumbShape: const RoundSliderThumbShape(
                                  enabledThumbRadius: 4,
                                ),
                                overlayShape: const RoundSliderOverlayShape(
                                  overlayRadius: 10,
                                ),
                                activeTrackColor: c.ink,
                                inactiveTrackColor: c.ringTrack,
                                thumbColor: c.ink,
                                overlayColor: c.ink.withValues(alpha: 0.06),
                              ),
                              child: Slider(
                                value: (activeReplayDay ?? maxSliderDay)
                                    .toDouble()
                                    .clamp(
                                      1.0,
                                      math.max(1, maxSliderDay).toDouble(),
                                    ),
                                min: 1,
                                max: math.max(2, maxSliderDay).toDouble(),
                                divisions: math.max(1, maxSliderDay - 1),
                                onChanged: (v) {
                                  final next = v.round();
                                  if (next != _replayDay) {
                                    PaceHaptics.dialTick();
                                    setState(() {
                                      _replayDay = next == maxSliderDay
                                          ? null
                                          : next;
                                    });
                                  }
                                },
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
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
                                  : 'REPLAY',
                              style: PaceTheme.tabular(
                                TextStyle(
                                  fontFamily: PaceTheme.fontFamily,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.7,
                                  color: activeReplayDay != null
                                      ? c.ink
                                      : c.mutedSoft,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],

                    const SizedBox(height: 16),

                    // ── Quick stats strip (No-Buy · Vault · Owed)
                    _HomeQuickStats(
                      stats: [
                        _QuickStat(
                          label: 'No-Buy',
                          value: activeChallenge != null
                              ? '${activeChallenge.daysElapsed(controller.now)}d'
                              : '${controller.currentNoSpendStreak}d',
                          onTap: () {
                            PaceHaptics.dialTick();
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    ChallengesScreen(controller: controller),
                              ),
                            );
                          },
                        ),
                        _QuickStat(
                          label: 'Vault',
                          value: controller.displayMoney(vaultTotal),
                          onTap: () {
                            HapticFeedback.selectionClick();
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    CoolingOffScreen(controller: controller),
                              ),
                            );
                          },
                        ),
                        if (controller.totalOwedToMe > 0.01)
                          _QuickStat(
                            label: 'Owed',
                            value: controller.displayMoney(
                              controller.totalOwedToMe,
                            ),
                            onTap: () {
                              HapticFeedback.selectionClick();
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) =>
                                      SplitsScreen(controller: controller),
                                ),
                              );
                            },
                          ),
                      ],
                    ),

                    // Optional quiet context pills
                    if (pendingCaptures.isNotEmpty || nearbyPlace != null) ...[
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (pendingCaptures.isNotEmpty)
                            _ContextMiniPill(
                              icon: Icons.notifications_active_outlined,
                              label: '${pendingCaptures.length} detected',
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) =>
                                      AutoCaptureScreen(controller: controller),
                                ),
                              ),
                            ),
                          if (nearbyPlace != null)
                            _ContextMiniPill(
                              icon: Icons.location_on_outlined,
                              label:
                                  '${nearbyPlace.name} ${controller.displayMoney(nearbyPlace.defaultAmount)}',
                              onTap: () async {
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
                              },
                            ),
                        ],
                      ),
                    ],

                    if (topCoachTip != null) ...[
                      const SizedBox(height: 16),
                      CoachTipCard(
                        tip: topCoachTip,
                        compact: true,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => CoachScreen(controller: controller),
                          ),
                        ),
                        onAction: () => handleCoachTipAction(
                          context,
                          controller: controller,
                          tip: topCoachTip,
                        ),
                        onMute: () {
                          HapticFeedback.selectionClick();
                          controller.muteCoachTip(topCoachTip.key);
                        },
                      ),
                    ],

                    const SizedBox(height: 26),

                    // ── Hairline transactions header
                    Row(
                      children: [
                        Text(
                          recent.isNotEmpty &&
                                  recent.every(
                                    (item) => DateUtils.isSameDay(
                                      item.date,
                                      controller.now,
                                    ),
                                  )
                              ? 'TODAY'
                              : 'RECENT',
                          style: t.labelSmall,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerRight,
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  showShouldIBuySheet(
                                    context,
                                    controller: controller,
                                  );
                                },
                                child: Text(
                                  'Should I buy?',
                                  maxLines: 1,
                                  style: t.bodySmall?.copyWith(
                                    color: c.muted,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => onOpenLogForCategory(null),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'See all',
                                maxLines: 1,
                                style: t.bodySmall?.copyWith(
                                  color: c.ink,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(width: 2),
                              Icon(
                                Icons.chevron_right_rounded,
                                size: 15,
                                color: c.mutedSoft,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),

                    if (recent.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 30),
                        child: Center(
                          child: Text(
                            activeReplayDay != null
                                ? 'No entries by this day'
                                : 'Tap + to log your first expense',
                            style: t.bodySmall,
                          ),
                        ),
                      )
                    else
                      ...List.generate(recent.length, (i) {
                        final item = recent[i];
                        final cat = controller.categoryById(item.categoryId);
                        final subtitle = item.isIncome
                            ? 'Income'
                            : (cat?.name ?? 'Uncategorised');
                        return Column(
                          children: [
                            InkWell(
                              onTap: () =>
                                  onOpenLogForCategory(item.categoryId),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                child: Row(
                                  children: [
                                    item.isIncome
                                        ? PaceInitialBadge(
                                            title: item.title,
                                            size: 40,
                                          )
                                        : PaceCategoryBadge(
                                            category: cat,
                                            size: 40,
                                            iconSize: 19,
                                          ),
                                    const SizedBox(width: 13),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            item.title,
                                            style: t.bodyLarge?.copyWith(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w500,
                                              color: c.ink,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            subtitle,
                                            style: t.bodySmall?.copyWith(
                                              fontSize: 12,
                                              color: c.muted,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Text(
                                      item.isIncome
                                          ? '+${controller.displayMoney(item.amount)}'
                                          : '-${controller.displayMoney(item.amount)}',
                                      style: PaceTheme.tabular(
                                        TextStyle(
                                          fontFamily: PaceTheme.fontFamily,
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                          color: c.ink,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            if (i != recent.length - 1)
                              Divider(height: 1, color: c.divider),
                          ],
                        );
                      }),

                    if (forecast != null &&
                        forecast.upcomingRecurring > 0.01) ...[
                      const SizedBox(height: 18),
                      Text(
                        _forecastCaption(forecast),
                        textAlign: TextAlign.left,
                        style: t.bodySmall?.copyWith(
                          fontSize: 11.5,
                          color: forecast.projectedMonthEndBalance < -0.004
                              ? c.danger
                              : c.muted,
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

  Widget? _deltaPill(BuildContext context) {
    final month = controller.selectedMonth;
    final bounds = controller.periodBounds(month);
    final totalDays = bounds.totalDays;
    final maxSliderDay = controller.isCurrentMonth
        ? controller.now
                  .difference(bounds.start)
                  .inDays
                  .clamp(0, totalDays - 1) +
              1
        : totalDays;
    final canReplay = maxSliderDay > 1 && controller.monthSpent > 0.01;
    final activeReplayDay = canReplay
        ? _replayDay?.clamp(1, maxSliderDay).toInt()
        : null;
    final replayCutoff = activeReplayDay != null
        ? DateTime(
            bounds.start.year,
            bounds.start.month,
            bounds.start.day,
          ).add(Duration(days: activeReplayDay - 1))
        : null;
    final displayedSpent = replayCutoff != null
        ? controller.snapshotAtDay(month, replayCutoff).spent
        : controller.monthSpent;
    final remaining = replayCutoff != null
        ? controller.snapshotAtDay(month, replayCutoff).remaining
        : controller.monthRemaining;
    if (displayedSpent <= 0.01 || remaining < -0.004) return null;
    final prevMonth = DateTime(month.year, month.month - 1, 1);
    final prevSpent = controller.spentInMonth(prevMonth);
    if (prevSpent > 0.01) {
      final pct = ((displayedSpent - prevSpent) / prevSpent) * 100;
      final rounded = pct.round();
      final label = rounded == 0
          ? '0% vs ${DateFormat('MMM').format(prevMonth)}'
          : '${rounded > 0 ? '+' : ''}$rounded% vs ${DateFormat('MMM').format(prevMonth)}';
      return PaceDeltaPill(label: label, positive: rounded <= 0);
    }
    return const PaceDeltaPill(label: 'On track', positive: true);
  }

  String _forecastCaption(dynamic forecast) {
    final parts = <String>[];
    if (forecast.upcomingRecurring > 0.01) {
      parts.add(
        '${controller.displayMoney(forecast.upcomingRecurring)} bills due',
      );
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
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(PaceRadii.xxl),
        ),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 20),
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
              const SizedBox(height: 18),
              Text('Ledgers', style: t.headlineSmall),
              const SizedBox(height: 4),
              Text(
                'Each profile lives in its own offline SQLite database.',
                style: t.bodySmall,
              ),
              const SizedBox(height: 10),
              ...controller.profiles.map((p) {
                final active = p.id == controller.activeProfile.id;
                return Column(
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        p.id == 'personal'
                            ? Icons.person_outline_rounded
                            : Icons.home_outlined,
                        color: active ? c.ink : c.muted,
                      ),
                      title: Text(p.name, style: t.titleSmall),
                      trailing: active
                          ? Icon(Icons.check_rounded, color: c.ink)
                          : (p.id != 'personal'
                                ? IconButton(
                                    icon: Icon(
                                      Icons.delete_outline_rounded,
                                      size: 18,
                                      color: c.muted,
                                    ),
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
                    ),
                    Divider(height: 1, color: c.divider),
                  ],
                );
              }),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('New household ledger'),
                  onPressed: () async {
                    Navigator.pop(ctx);
                    final nameCtrl = TextEditingController();
                    final created = await showDialog<String>(
                      context: context,
                      builder: (dCtx) => AlertDialog(
                        backgroundColor: c.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(PaceRadii.xl),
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
                            child: Text(
                              'Cancel',
                              style: TextStyle(color: c.muted),
                            ),
                          ),
                          FilledButton(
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
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(PaceRadii.xxl),
        ),
      ),
      builder: (ctx) {
        final year = controller.selectedMonth.year;
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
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
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    childAspectRatio: 2.5,
                  ),
                  itemCount: 12,
                  itemBuilder: (_, idx) {
                    final m = idx + 1;
                    final selected = controller.selectedMonth.month == m;
                    final label = DateFormat('MMM').format(DateTime(year, m));
                    return Material(
                      color: selected ? c.ink : c.surfaceSubtle,
                      borderRadius: BorderRadius.circular(PaceRadii.md),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(PaceRadii.md),
                        onTap: () {
                          HapticFeedback.selectionClick();
                          controller.setMonth(DateTime(year, m, 1));
                          Navigator.pop(ctx);
                        },
                        child: Center(
                          child: Text(
                            label,
                            style: t.titleSmall?.copyWith(
                              color: selected
                                  ? (c.isDark
                                        ? const Color(0xFF0B0B0D)
                                        : Colors.white)
                                  : c.ink,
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

class _TopIconButton extends StatelessWidget {
  const _TopIconButton({
    required this.tooltip,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      visualDensity: VisualDensity.compact,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
      onPressed: onTap,
      icon: Icon(icon, color: color, size: 20),
      tooltip: tooltip,
    );
  }
}

/// Smooth charcoal cumulative spend chart with a whisper fade underneath and
/// minimal date ticks (1 Dec · 10 Dec · 20 Dec · 30 Dec).
class _HomeBalanceChart extends StatelessWidget {
  const _HomeBalanceChart({required this.points, required this.activeIndex});

  final List<PaceCurvePoint> points;
  final int activeIndex;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    if (points.length < 2) return const SizedBox(height: 150);
    final labels = <String>[];
    final fractions = [0.0, 0.33, 0.66, 1.0];
    for (final f in fractions) {
      final idx = (f * (points.length - 1)).round().clamp(0, points.length - 1);
      labels.add(DateFormat('d MMM').format(points[idx].date));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 148,
          width: double.infinity,
          child: CustomPaint(
            painter: _HomeBalanceChartPainter(
              points: points,
              activeIndex: activeIndex.clamp(0, points.length - 1),
              lineColor: c.ink,
              fillColor: c.ink.withValues(alpha: c.isDark ? 0.20 : 0.075),
              guideColor: c.mutedSoft.withValues(alpha: 0.55),
              dotBorderColor: c.background,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            for (var i = 0; i < labels.length; i++)
              Expanded(
                child: Align(
                  alignment: i == 0
                      ? Alignment.centerLeft
                      : (i == labels.length - 1
                            ? Alignment.centerRight
                            : Alignment.center),
                  child: Text(
                    labels[i],
                    maxLines: 1,
                    style: PaceTheme.tabular(
                      t.bodySmall?.copyWith(
                        fontSize: 10.5,
                        color: c.mutedSoft,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _HomeBalanceChartPainter extends CustomPainter {
  _HomeBalanceChartPainter({
    required this.points,
    required this.activeIndex,
    required this.lineColor,
    required this.fillColor,
    required this.guideColor,
    required this.dotBorderColor,
  });

  final List<PaceCurvePoint> points;
  final int activeIndex;
  final Color lineColor;
  final Color fillColor;
  final Color guideColor;
  final Color dotBorderColor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final top = 8.0;
    final bottom = size.height - 6.0;
    final chartH = bottom - top;
    final last = activeIndex.clamp(0, points.length - 1);
    final maxY = points
        .take(last + 1)
        .fold<double>(1.0, (m, p) => math.max(m, p.actualCumulative));
    final scaleMax = maxY * 1.16;

    double xFor(int i) =>
        points.length <= 1 ? 0 : (i / (points.length - 1)) * w;
    double yFor(double v) => bottom - (v / scaleMax).clamp(0.0, 1.0) * chartH;

    final offsets = <Offset>[
      for (var i = 0; i <= last; i++)
        Offset(xFor(i), yFor(points[i].actualCumulative)),
    ];

    Path buildSmooth(List<Offset> pts) {
      final path = Path()..moveTo(pts.first.dx, pts.first.dy);
      if (pts.length == 1) return path;
      for (var i = 0; i < pts.length - 1; i++) {
        final p0 = i == 0 ? pts[i] : pts[i - 1];
        final p1 = pts[i];
        final p2 = pts[i + 1];
        final p3 = i + 2 < pts.length ? pts[i + 2] : pts[i + 1];
        final cp1 = Offset(
          p1.dx + (p2.dx - p0.dx) / 6,
          p1.dy + (p2.dy - p0.dy) / 6,
        );
        final cp2 = Offset(
          p2.dx - (p3.dx - p1.dx) / 6,
          p2.dy - (p3.dy - p1.dy) / 6,
        );
        path.cubicTo(cp1.dx, cp1.dy, cp2.dx, cp2.dy, p2.dx, p2.dy);
      }
      return path;
    }

    final linePath = buildSmooth(offsets);
    if (offsets.length > 1) {
      final fill = Path.from(linePath)
        ..lineTo(offsets.last.dx, bottom)
        ..lineTo(offsets.first.dx, bottom)
        ..close();
      final shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [fillColor, fillColor.withValues(alpha: 0.0)],
      ).createShader(Rect.fromLTWH(0, top, w, chartH));
      canvas.drawPath(fill, Paint()..shader = shader);
    }

    // Hairline baseline
    canvas.drawLine(
      Offset(0, bottom),
      Offset(w, bottom),
      Paint()
        ..color = lineColor.withValues(alpha: 0.08)
        ..strokeWidth = 1,
    );

    // Line
    canvas.drawPath(
      linePath,
      Paint()
        ..color = lineColor
        ..strokeWidth = 2.2
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // Active guide + dot
    final active = offsets.last;
    final dashPaint = Paint()
      ..color = guideColor
      ..strokeWidth = 1.0;
    const dash = 3.5;
    const gap = 4.0;
    for (double y = top; y < bottom; y += dash + gap) {
      canvas.drawLine(
        Offset(active.dx, y),
        Offset(active.dx, math.min(bottom, y + dash)),
        dashPaint,
      );
    }
    canvas.drawCircle(active, 5.5, Paint()..color = dotBorderColor);
    canvas.drawCircle(active, 4.0, Paint()..color = lineColor);
  }

  @override
  bool shouldRepaint(covariant _HomeBalanceChartPainter old) =>
      old.activeIndex != activeIndex ||
      old.points.length != points.length ||
      old.lineColor != lineColor ||
      old.fillColor != fillColor;
}

class _QuickStat {
  const _QuickStat({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;
}

/// Equal-width quick-stat strip with hairline vertical dividers.
class _HomeQuickStats extends StatelessWidget {
  const _HomeQuickStats({required this.stats});

  final List<_QuickStat> stats;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    return Material(
      color: c.surfaceSubtle,
      borderRadius: BorderRadius.circular(PaceRadii.lg),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < stats.length; i++) ...[
              if (i > 0) Container(width: 1, color: c.divider),
              Expanded(
                child: InkWell(
                  onTap: stats[i].onTap,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 12,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            stats[i].label,
                            maxLines: 1,
                            softWrap: false,
                            style: t.bodySmall?.copyWith(
                              fontSize: 11.5,
                              color: c.muted,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        const SizedBox(height: 3),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            stats[i].value,
                            maxLines: 1,
                            softWrap: false,
                            style: PaceTheme.tabular(
                              t.titleMedium?.copyWith(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.2,
                                color: c.ink,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ContextMiniPill extends StatelessWidget {
  const _ContextMiniPill({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    return Material(
      color: c.surfaceSubtle,
      borderRadius: BorderRadius.circular(PaceRadii.pill),
      child: InkWell(
        borderRadius: BorderRadius.circular(PaceRadii.pill),
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: c.muted),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontFamily: PaceTheme.fontFamily,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: c.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
