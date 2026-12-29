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
    final monthPill = DateFormat('MMM yyyy').format(controller.selectedMonth).toUpperCase();

    final bounds = controller.periodBounds(controller.selectedMonth);
    final totalDays = bounds.totalDays;
    final maxSliderDay = controller.isCurrentMonth
        ? controller.now.difference(bounds.start).inDays.clamp(0, totalDays - 1) + 1
        : totalDays;
    final canReplay = maxSliderDay > 1 && controller.monthSpent > 0.01;
    final activeReplayDay =
        canReplay ? _replayDay?.clamp(1, maxSliderDay).toInt() : null;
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
    final idealProgress = totalDays > 0
        ? ((activeReplayDay ?? maxSliderDay) / totalDays).clamp(0.0, 1.0)
        : 0.5;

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
    final recent = replaySnap?.recent ??
        controller
            .transactionsForMonth(controller.selectedMonth)
            .take(4)
            .toList();
    final bottomClearance = PaceBottomBar.clearanceFor(context);
    final nearbyPlace = controller.nearbyPlace;
    final activeChallenge = controller.activeChallenges.firstOrNull;
    final vaultTotal = controller.totalSavedBySkipping;
    final topCoachTip = replayCutoff == null ? controller.topCoachTip : null;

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
                padding: EdgeInsets.fromLTRB(24, 16, 24, bottomClearance + 12),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    // Showcase Top Bar: [DEC 2026]   [10 days left] [eye] [gear]
                    Row(
                      children: [
                        Flexible(
                          child: GestureDetector(
                            onTap: () => _showMonthPicker(context),
                            onLongPress: () => _showProfileSwitcher(context),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: c.surface,
                                borderRadius: BorderRadius.circular(999),
                                border: c.isDark
                                    ? Border.all(color: c.border, width: 0.7)
                                    : null,
                              ),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  monthPill,
                                  maxLines: 1,
                                  style: TextStyle(
                                    fontFamily: PaceTheme.fontFamily,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.5,
                                    color: c.ink,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        if (controller.profiles.length > 1 ||
                            controller.activeProfile.id != 'personal') ...[
                          const SizedBox(width: 6),
                          GestureDetector(
                            onTap: () => _showProfileSwitcher(context),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: c.surfaceSubtle,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                controller.activeProfile.name.toUpperCase(),
                                style: TextStyle(
                                  fontFamily: PaceTheme.fontFamily,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.5,
                                  color: c.muted,
                                ),
                              ),
                            ),
                          ),
                        ],
                        const Spacer(),
                        if (!controller.isPastMonth)
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: c.surface,
                                borderRadius: BorderRadius.circular(999),
                                border: c.isDark
                                    ? Border.all(color: c.border, width: 0.7)
                                    : null,
                              ),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  '$daysLeft ${daysLeft == 1 ? 'day' : 'days'} left',
                                  maxLines: 1,
                                  style: TextStyle(
                                    fontFamily: PaceTheme.fontFamily,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                    color: c.muted,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        const SizedBox(width: 2),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints:
                              const BoxConstraints(minWidth: 32, minHeight: 32),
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
                            size: 19,
                          ),
                          tooltip: 'Hide amounts',
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints:
                              const BoxConstraints(minWidth: 32, minHeight: 32),
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            onOpenSettings();
                          },
                          icon: Icon(
                            Icons.settings_outlined,
                            color: c.muted,
                            size: 20,
                          ),
                          tooltip: 'Settings',
                        ),
                      ],
                    ),

                    // Sculptural Today-First Hero ("$82 safe to spend today")
                    const SizedBox(height: 36),
                    Center(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 240),
                        child: FittedBox(
                          key: ValueKey(
                              '$heroAmountText-$isOver-${controller.currency.code}'),
                          fit: BoxFit.scaleDown,
                          child: Text(
                            heroAmountText,
                            maxLines: 1,
                            style: t.displayLarge?.copyWith(
                              fontSize: 56,
                              letterSpacing: -2.4,
                              color: isOver ? c.danger : c.ink,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Center(
                      child: Text(
                        heroSubtitle,
                        style: t.bodyMedium?.copyWith(
                          color: isOver ? c.danger : c.muted,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),

                    // Horizontal Capsule Balance Meter + Dashed Indigo Pace Tick
                    const SizedBox(height: 28),
                    PaceCapsuleBalanceBar(
                      spentProgress: progress,
                      idealProgress: idealProgress,
                      isOver: isOver,
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      spacing: 8,
                      children: [
                        Text(
                          '${controller.displayMoney(displayedSpent)} spent',
                          style: PaceTheme.tabular(
                            t.bodySmall!.copyWith(fontSize: 12),
                          ),
                        ),
                        Text(
                          isOver
                              ? '${controller.displayMoney(remaining.abs())} over'
                              : '${controller.displayMoney(remaining)} left',
                          style: PaceTheme.tabular(
                            t.bodySmall!.copyWith(
                              fontSize: 12,
                              color: isOver ? c.danger : c.muted,
                            ),
                          ),
                        ),
                      ],
                    ),

                    // Whisper-quiet Time-Machine day scrubber
                    if (canReplay) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: SliderTheme(
                              data: SliderTheme.of(context).copyWith(
                                trackHeight: 1.6,
                                thumbShape: const RoundSliderThumbShape(
                                  enabledThumbRadius: 4.5,
                                ),
                                overlayShape: const RoundSliderOverlayShape(
                                  overlayRadius: 10,
                                ),
                                activeTrackColor: c.sage,
                                inactiveTrackColor: c.ringTrack,
                                thumbColor: c.sage,
                              ),
                              child: Slider(
                                value: (activeReplayDay ?? maxSliderDay)
                                    .toDouble()
                                    .clamp(
                                        1.0,
                                        math.max(1, maxSliderDay).toDouble()),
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
                                  : 'REPLAY',
                              style: PaceTheme.tabular(
                                TextStyle(
                                  fontFamily: PaceTheme.fontFamily,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.7,
                                  color: activeReplayDay != null
                                      ? c.sage
                                      : c.muted.withValues(alpha: 0.7),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],

                    const SizedBox(height: 22),

                    // Side-by-side signature bento pills (No-Buy · Vault)
                    Row(
                      children: [
                        Expanded(
                          child: _HomeBentoPill(
                            dotColor: c.amber,
                            label: activeChallenge != null
                                ? 'No-Buy · ${activeChallenge.daysElapsed(controller.now)}d'
                                : 'No-Buy · ${controller.currentNoSpendStreak}d',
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
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _HomeBentoPill(
                            dotColor: PaceTheme.mint(c.isDark),
                            label: 'Vault · ${controller.displayMoney(vaultTotal)}',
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
                        ),
                      ],
                    ),

                    // Optional quiet context pills
                    if (pendingCaptures.isNotEmpty ||
                        nearbyPlace != null ||
                        controller.totalOwedToMe > 0.01) ...[
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        alignment: WrapAlignment.center,
                        children: [
                          if (pendingCaptures.isNotEmpty)
                            _ContextMiniPill(
                              icon: Icons.notifications_active_outlined,
                              label:
                                  '${pendingCaptures.length} detected',
                              color: c.sage,
                              bg: c.sageMist,
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => AutoCaptureScreen(
                                    controller: controller,
                                  ),
                                ),
                              ),
                            ),
                          if (nearbyPlace != null)
                            _ContextMiniPill(
                              icon: Icons.location_on_outlined,
                              label:
                                  '${nearbyPlace.name} ${controller.displayMoney(nearbyPlace.defaultAmount)}',
                              color: c.sage,
                              bg: c.sageMist,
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
                          if (controller.totalOwedToMe > 0.01)
                            _ContextMiniPill(
                              icon: Icons.call_split_rounded,
                              label:
                                  '${controller.displayMoney(controller.totalOwedToMe)} owed',
                              color: c.amber,
                              bg: c.amberMist,
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) =>
                                      SplitsScreen(controller: controller),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],

                    if (topCoachTip != null) ...[
                      const SizedBox(height: 14),
                      CoachTipCard(
                        tip: topCoachTip,
                        compact: true,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                CoachScreen(controller: controller),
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

                    // Borderless TODAY / RECENT Timeline directly on canvas
                    Row(
                      children: [
                        Text(
                          recent.isNotEmpty &&
                                  recent.every((item) => DateUtils.isSameDay(
                                      item.date, controller.now))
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
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  GestureDetector(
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
                                  const SizedBox(width: 12),
                                  GestureDetector(
                                    onTap: () => onOpenLogForCategory(null),
                                    child: Text(
                                      'See all',
                                      maxLines: 1,
                                      style: t.bodySmall?.copyWith(
                                        color: c.sage,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    if (recent.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 28),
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
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () => onOpenLogForCategory(item.categoryId),
                            child: Row(
                              children: [
                                PaceInitialBadge(title: item.title),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Text(
                                    item.title,
                                    style: t.bodyLarge?.copyWith(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w500,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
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
                                      color: item.isIncome
                                          ? PaceTheme.mint(c.isDark)
                                          : c.ink,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),

                    if (forecast != null &&
                        forecast.upcomingRecurring > 0.01) ...[
                      const SizedBox(height: 16),
                      Center(
                        child: Text(
                          _forecastCaption(forecast),
                          textAlign: TextAlign.center,
                          style: t.bodySmall?.copyWith(
                            fontSize: 11.5,
                            color: forecast.projectedMonthEndBalance < -0.004
                                ? c.danger
                                : c.muted,
                          ),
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

class _HomeBentoPill extends StatelessWidget {
  const _HomeBentoPill({
    required this.dotColor,
    required this.label,
    required this.onTap,
  });

  final Color dotColor;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    return PaceCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      radius: 18,
      onTap: onTap,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: dotColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: PaceTheme.tabular(
                  TextStyle(
                    fontFamily: PaceTheme.fontFamily,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: c.ink,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ContextMiniPill extends StatelessWidget {
  const _ContextMiniPill({
    required this.icon,
    required this.label,
    required this.color,
    required this.bg,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final Color bg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontFamily: PaceTheme.fontFamily,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
