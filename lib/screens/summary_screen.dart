import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../state/pace_controller.dart';
import '../theme/pace_theme.dart';
import '../widgets/pace_widgets.dart';
import 'add_expense_sheet.dart';
import 'personal_cpi_screen.dart';
import 'receipt_split_sheet.dart';
import 'subscriptions_screen.dart';
import 'wrapped_sheet.dart';

class SummaryScreen extends StatefulWidget {
  const SummaryScreen({super.key, required this.controller, this.onOpenLog});

  final PaceController controller;
  final VoidCallback? onOpenLog;

  @override
  State<SummaryScreen> createState() => _SummaryScreenState();
}

class _SummaryScreenState extends State<SummaryScreen> {
  // 0 = Week, 1 = Month, 2 = Year, 3 = Calendar
  int _mode = 1;
  DateTime? _selectedDay;
  DateTime? _weekAnchor;

  static const _modeLabels = ['Week', 'Month', 'Year', 'Cal'];

  PaceController get ctrl => widget.controller;

  DateTime _weekStart(DateTime date) => DateTime(
    date.year,
    date.month,
    date.day,
  ).subtract(Duration(days: date.weekday - 1));

  DateTime get _activeWeekStart => _weekStart(_weekAnchor ?? ctrl.now);

  String get _periodLabel {
    final month = ctrl.selectedMonth;
    switch (_mode) {
      case 0:
        final start = _activeWeekStart;
        final end = start.add(const Duration(days: 6));
        return '${DateFormat('MMM d').format(start)} – ${DateFormat('MMM d').format(end)}';
      case 2:
        return '${month.year}';
      case 3:
        return DateFormat('MMMM yyyy').format(month);
      default:
        return DateFormat('MMMM').format(month);
    }
  }

  void _shiftPeriod(int delta) {
    HapticFeedback.selectionClick();
    if (_mode == 0) {
      setState(() {
        _weekAnchor = _activeWeekStart.add(Duration(days: 7 * delta));
      });
    } else if (_mode == 2) {
      ctrl.setMonth(
        DateTime(ctrl.selectedMonth.year + delta, ctrl.selectedMonth.month, 1),
      );
    } else {
      ctrl.shiftMonth(delta);
    }
  }

  void _selectMode(int idx) {
    if (idx == _mode) return;
    setState(() {
      _mode = idx;
      if (idx == 0) _weekAnchor = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    final month = ctrl.selectedMonth;

    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          padding: EdgeInsets.fromLTRB(
            PaceSpacing.screenH,
            16,
            PaceSpacing.screenH,
            PaceBottomBar.clearanceFor(context) + 14,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header: Analytics + quiet utility tools
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Analytics',
                      maxLines: 1,
                      style: t.headlineMedium?.copyWith(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.9,
                      ),
                    ),
                  ),
                  _UtilityIcon(
                    tooltip: 'Personal CPI',
                    icon: Icons.show_chart_rounded,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => PersonalCpiScreen(controller: ctrl),
                        ),
                      );
                    },
                  ),
                  _UtilityIcon(
                    tooltip: 'Receipt line-item split',
                    icon: Icons.receipt_long_outlined,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      showReceiptSplitSheet(context, controller: ctrl);
                    },
                  ),
                  _UtilityIcon(
                    tooltip: 'Subscription radar',
                    icon: Icons.radar_rounded,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => SubscriptionsScreen(controller: ctrl),
                        ),
                      );
                    },
                  ),
                  _UtilityIcon(
                    tooltip: 'Share recap card',
                    icon: Icons.auto_awesome_outlined,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      final stats = _mode == 2
                          ? ctrl.wrappedStatsForYear(month.year)
                          : ctrl.wrappedStatsForMonth(month);
                      showWrappedSheet(context, controller: ctrl, stats: stats);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // ── Pill segmented control: Week | Month | Year | Cal
              PaceSegmentedToggle(
                options: _modeLabels,
                selectedIndex: _mode,
                expand: true,
                compact: true,
                onChanged: _selectMode,
              ),
              const SizedBox(height: 14),

              // ── Period switcher
              Row(
                children: [
                  Flexible(
                    child: PacePeriodSwitcher(
                      label: _periodLabel,
                      onPrev: () => _shiftPeriod(-1),
                      onNext: () => _shiftPeriod(1),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          _mode == 3 ? 'Daily view' : 'Spending',
                          maxLines: 1,
                          style: t.bodySmall?.copyWith(
                            fontSize: 11.5,
                            color: c.mutedSoft,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                child: switch (_mode) {
                  0 => _buildWeekView(context),
                  2 => _buildYearView(context, month.year),
                  3 => _buildCalendarView(context, month),
                  _ => _buildMonthView(context),
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _heroTotal(
    BuildContext context, {
    required String amount,
    required String caption,
    Widget? pill,
  }) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            amount,
            maxLines: 1,
            style: PaceTheme.tabular(
              t.displayLarge!.copyWith(
                fontSize: 36,
                fontWeight: FontWeight.w700,
                letterSpacing: -1.4,
                height: 1.05,
                color: c.ink,
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 10,
          runSpacing: 6,
          children: [
            Text(
              caption,
              style: t.bodyMedium?.copyWith(
                fontSize: 14.5,
                color: c.muted,
                fontWeight: FontWeight.w500,
              ),
            ),
            ?pill,
          ],
        ),
      ],
    );
  }

  // ────────────────────────────────────────────────────────────── Month view
  Widget _buildMonthView(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    final month = ctrl.selectedMonth;
    final budget = ctrl.monthBudget;
    final spent = ctrl.monthSpent;
    final remaining = budget - spent;
    final isOver = remaining < -0.004;
    final forecast = ctrl.forecastForMonth(month);
    final projSave = forecast.projectedMonthEndBalance;
    final onPace = projSave >= -0.004;
    final catSpent = ctrl.categorySpentMap(month);

    Widget? statusPill;
    if (spent > 0.01) {
      if (isOver) {
        statusPill = _StatusPill(
          label: 'Over budget · ${ctrl.displayMoney(remaining.abs())}',
          danger: true,
        );
      } else if (onPace) {
        statusPill = PaceDeltaPill(
          label:
              'On pace · Save ${ctrl.displayMoney(projSave > 0 ? projSave : remaining)}',
          positive: true,
        );
      } else {
        statusPill = _StatusPill(
          label: 'Above pace · ${ctrl.displayMoney(projSave.abs())}',
        );
      }
    }

    return Column(
      key: const ValueKey('month_view'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _heroTotal(
          context,
          amount: ctrl.displayMoney(spent),
          caption: '${DateFormat('MMMM').format(month)} Total',
          pill: statusPill,
        ),
        const SizedBox(height: 18),

        // Scrubbable charcoal Pace Curve
        _PaceCurveCard(controller: ctrl, month: month),
        const SizedBox(height: 20),

        // Minimal 6-month vertical bars: light-gray inactive, solid ink active
        _MonthBarStrip(controller: ctrl, selectedMonth: month),
        const SizedBox(height: 20),
        PaceHairline(indent: 0),
        const SizedBox(height: 22),

        // Top Categories ranked rows with hairline bars
        Text(
          'Top Categories',
          style: t.titleSmall?.copyWith(
            fontSize: 14.5,
            fontWeight: FontWeight.w500,
            color: c.muted,
          ),
        ),
        const SizedBox(height: 4),
        _CategoryRanking(
          controller: ctrl,
          spentByCategory: catSpent,
          totalSpent: spent,
          maxRows: 5,
        ),
        const SizedBox(height: 26),

        _MerchantMemoryCard(controller: ctrl),
        const SizedBox(height: 26),

        _MoneyFlowSankeyCard(controller: ctrl, month: month),
      ],
    );
  }

  // ─────────────────────────────────────────────────────────────── Week view
  Widget _buildWeekView(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    final weekStart = _activeWeekStart;
    final weekEnd = weekStart.add(const Duration(days: 7));
    final now = ctrl.now;
    final txs = ctrl.transactions
        .where(
          (tx) => !tx.date.isBefore(weekStart) && tx.date.isBefore(weekEnd),
        )
        .toList();
    final expenses = txs
        .where((tx) => !tx.isIncome && !tx.isReimbursable)
        .toList();
    final total = expenses.fold<double>(0, (s, tx) => s + tx.amount);

    final daily = List<double>.filled(7, 0);
    final catSpent = <String, double>{};
    final merchants = <String, double>{};
    for (final tx in expenses) {
      final day = DateTime(
        tx.date.year,
        tx.date.month,
        tx.date.day,
      ).difference(weekStart).inDays.clamp(0, 6);
      daily[day] += tx.amount;
      if (tx.categoryId != null) {
        catSpent[tx.categoryId!] = (catSpent[tx.categoryId!] ?? 0) + tx.amount;
      }
      merchants[tx.title] = (merchants[tx.title] ?? 0) + tx.amount;
    }

    final maxDay = daily.fold<double>(0, math.max);
    var activeDay = -1;
    if (!now.isBefore(weekStart) && now.isBefore(weekEnd)) {
      activeDay = now.weekday - 1;
    } else if (total > 0.004) {
      activeDay = daily.indexOf(maxDay);
    }
    const dayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    final sortedMerchants = merchants.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Column(
      key: ValueKey('week_${weekStart.toIso8601String()}'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _heroTotal(
          context,
          amount: ctrl.displayMoney(total),
          caption: 'Weekly Total',
        ),
        const SizedBox(height: 24),
        SizedBox(
          height: 150,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: List.generate(7, (i) {
              final active = i == activeDay;
              final ratio = maxDay > 0 ? daily[i] / maxDay : 0.0;
              final barH = daily[i] <= 0
                  ? 16.0
                  : (active ? 38.0 + 96.0 * ratio : 22.0 + 92.0 * ratio);
              return Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 360),
                      curve: Curves.easeOutCubic,
                      width: 10,
                      height: barH,
                      decoration: BoxDecoration(
                        color: active ? c.ink : c.ringTrack,
                        borderRadius: BorderRadius.circular(PaceRadii.pill),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      dayLabels[i],
                      maxLines: 1,
                      style: TextStyle(
                        fontFamily: PaceTheme.fontFamily,
                        fontSize: 10.5,
                        height: 1.1,
                        fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                        color: active ? c.ink : c.muted,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ),
        ),
        const SizedBox(height: 20),
        PaceHairline(),
        const SizedBox(height: 22),
        Text(
          'Top Categories',
          style: t.titleSmall?.copyWith(
            fontSize: 14.5,
            fontWeight: FontWeight.w500,
            color: c.muted,
          ),
        ),
        const SizedBox(height: 4),
        _CategoryRanking(
          controller: ctrl,
          spentByCategory: catSpent,
          totalSpent: total,
          maxRows: 5,
        ),
        if (sortedMerchants.isNotEmpty) ...[
          const SizedBox(height: 26),
          PaceSectionHeader(label: 'TOP MERCHANTS'),
          const SizedBox(height: 6),
          ...List.generate(math.min(5, sortedMerchants.length), (i) {
            final entry = sortedMerchants[i];
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  child: Row(
                    children: [
                      PaceInitialBadge(title: entry.key, size: 36),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          entry.key,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.bodyLarge?.copyWith(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        ctrl.displayMoney(entry.value),
                        style: PaceTheme.tabular(
                          t.titleSmall!.copyWith(fontSize: 15),
                        ),
                      ),
                    ],
                  ),
                ),
                if (i != math.min(5, sortedMerchants.length) - 1)
                  Divider(height: 1, color: c.divider),
              ],
            );
          }),
        ],
      ],
    );
  }

  // ─────────────────────────────────────────────────────────────── Year view
  Widget _buildYearView(BuildContext context, int year) {
    final c = context.pace;
    final points = ctrl.yearlyOverview(year);
    final totalSpent = ctrl.yearlyTotalSpent(year);
    final activeMonths = points.where((p) => p.spent > 0.01).length;
    final avgMonthly = activeMonths > 0 ? totalSpent / activeMonths : 0.0;
    final maxSpent = points.fold<double>(1.0, (m, p) => math.max(m, p.spent));
    final catMap = ctrl.yearlyCategorySpent(year);

    return Column(
      key: ValueKey('year_$year'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _heroTotal(
          context,
          amount: ctrl.displayMoney(totalSpent),
          caption: activeMonths > 0
              ? 'Spent in $year · ${ctrl.displayMoney(avgMonthly)} / month avg'
              : 'No expenses logged in $year',
          pill: activeMonths > 0
              ? PaceDeltaPill(
                  label:
                      '$activeMonths active ${activeMonths == 1 ? 'month' : 'months'}',
                  positive: true,
                )
              : null,
        ),
        const SizedBox(height: 24),
        PaceSectionHeader(label: 'MONTHLY TREND'),
        const SizedBox(height: 16),

        // 12-month minimal vertical bars
        SizedBox(
          height: 156,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: points.map((p) {
              final active = p.month == ctrl.selectedMonth.month;
              final ratio = maxSpent > 0
                  ? (p.spent / maxSpent).clamp(0.0, 1.0)
                  : 0.0;
              final barH = p.spent <= 0
                  ? 12.0
                  : (active ? 30.0 + 92.0 * ratio : 16.0 + 92.0 * ratio);
              final label = DateFormat('MMM')
                  .format(DateTime(year, p.month))
                  .substring(0, 1);
              return Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    ctrl.setMonth(DateTime(year, p.month, 1));
                    setState(() => _mode = 1);
                  },
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 380),
                        curve: Curves.easeOutCubic,
                        width: 10,
                        height: barH,
                        decoration: BoxDecoration(
                          color: active ? c.ink : c.ringTrack,
                          borderRadius: BorderRadius.circular(PaceRadii.pill),
                        ),
                      ),
                      const SizedBox(height: 10),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          label,
                          maxLines: 1,
                          style: TextStyle(
                            fontFamily: PaceTheme.fontFamily,
                            fontSize: 10.5,
                            height: 1.1,
                            fontWeight: active
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: active ? c.ink : c.muted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 20),
        PaceHairline(),
        const SizedBox(height: 20),

        _YearHeatmapCard(controller: ctrl, year: year),

        if (catMap.isNotEmpty) ...[
          const SizedBox(height: 26),
          PaceSectionHeader(label: '$year BY CATEGORY'),
          const SizedBox(height: 4),
          _CategoryRanking(
            controller: ctrl,
            spentByCategory: catMap,
            totalSpent: totalSpent,
            maxRows: 99,
          ),
        ],
      ],
    );
  }

  // ─────────────────────────────────────────────────────────── Calendar view
  Widget _buildCalendarView(BuildContext context, DateTime month) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    final firstDay = DateTime(month.year, month.month, 1);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final leadingBlanks = (firstDay.weekday - 1) % 7; // Mon = 0 .. Sun = 6
    final dailyTotals = ctrl.dailySpentMapForMonth(month);
    final maxDaySpend = dailyTotals.values.fold<double>(
      1.0,
      (m, v) => math.max(m, v),
    );

    final activeDay =
        (_selectedDay != null &&
            _selectedDay!.year == month.year &&
            _selectedDay!.month == month.month)
        ? _selectedDay!
        : (month.year == ctrl.now.year && month.month == ctrl.now.month
              ? DateTime(ctrl.now.year, ctrl.now.month, ctrl.now.day)
              : firstDay);
    final dayItems = ctrl.transactionsForDay(activeDay);
    final daySpent = dailyTotals[activeDay.day] ?? 0.0;

    const weekdays = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final onInk = c.isDark ? const Color(0xFF0B0B0D) : Colors.white;

    Color heatColor(double amount, bool isSelected) {
      if (isSelected) return c.ink;
      if (amount <= 0) return c.surfaceSubtle;
      final ratio = (amount / maxDaySpend).clamp(0.16, 1.0);
      return c.ink.withValues(
        alpha: c.isDark ? 0.10 + ratio * 0.22 : 0.07 + ratio * 0.18,
      );
    }

    return Column(
      key: ValueKey('cal_${month.year}_${month.month}'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // No-spend days & streak strip
        Row(
          children: [
            Expanded(
              child: PaceCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'NO-SPEND DAYS',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.labelSmall?.copyWith(fontSize: 10),
                    ),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        '${ctrl.noSpendDaysInMonth(month)} days',
                        style: PaceTheme.tabular(
                          t.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: PaceCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'CURRENT STREAK',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.labelSmall?.copyWith(fontSize: 10),
                    ),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        '${ctrl.currentNoSpendStreak} days',
                        style: PaceTheme.tabular(
                          t.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: c.ink,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        PaceCard(
          padding: const EdgeInsets.fromLTRB(14, 16, 14, 16),
          child: Column(
            children: [
              Row(
                children: weekdays
                    .map(
                      (w) => Expanded(
                        child: Center(
                          child: Text(
                            w,
                            style: t.labelSmall?.copyWith(
                              fontSize: 10.5,
                              color: c.mutedSoft,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 10),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: 5,
                  crossAxisSpacing: 5,
                  childAspectRatio: 0.94,
                ),
                itemCount: leadingBlanks + daysInMonth,
                itemBuilder: (_, idx) {
                  if (idx < leadingBlanks) return const SizedBox.shrink();
                  final day = idx - leadingBlanks + 1;
                  final spent = dailyTotals[day] ?? 0.0;
                  final selected = activeDay.day == day;
                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(
                        () => _selectedDay = DateTime(
                          month.year,
                          month.month,
                          day,
                        ),
                      );
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      decoration: BoxDecoration(
                        color: heatColor(spent, selected),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '$day',
                              style: PaceTheme.tabular(
                                TextStyle(
                                  fontFamily: PaceTheme.fontFamily,
                                  fontSize: 12.5,
                                  height: 1.05,
                                  fontWeight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: selected ? onInk : c.ink,
                                ),
                              ),
                            ),
                            if (spent > 0) ...[
                              const SizedBox(height: 2),
                              Container(
                                width: 3.5,
                                height: 3.5,
                                decoration: BoxDecoration(
                                  color: selected
                                      ? onInk.withValues(alpha: 0.85)
                                      : c.ink,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Text(
              DateFormat('EEE, MMM d').format(activeDay).toUpperCase(),
              style: t.labelSmall,
            ),
            const Spacer(),
            Text(
              ctrl.displayMoney(daySpent),
              style: PaceTheme.tabular(
                t.titleSmall?.copyWith(color: c.ink, fontSize: 13.5),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => showAddExpenseSheet(
                context,
                controller: ctrl,
                presetDate: activeDay,
              ),
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Icon(
                  Icons.add_circle_outline_rounded,
                  size: 20,
                  color: c.ink,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (dayItems.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 26),
            child: Center(
              child: Text('No spending logged on this day', style: t.bodySmall),
            ),
          )
        else
          ...List.generate(dayItems.length, (i) {
            final item = dayItems[i];
            final cat = ctrl.categoryById(item.categoryId);
            return Column(
              children: [
                InkWell(
                  onTap: () => showAddExpenseSheet(
                    context,
                    controller: ctrl,
                    editing: item,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    child: Row(
                      children: [
                        item.isIncome
                            ? PaceInitialBadge(title: item.title, size: 36)
                            : PaceCategoryBadge(
                                category: cat,
                                size: 36,
                                iconSize: 17,
                              ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            item.title,
                            style: t.bodyLarge?.copyWith(fontSize: 14.5),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          item.isIncome
                              ? '+${ctrl.displayMoney(item.amount)}'
                              : ctrl.displayMoney(item.amount),
                          style: PaceTheme.tabular(
                            TextStyle(
                              fontFamily: PaceTheme.fontFamily,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: c.ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (i != dayItems.length - 1)
                  Divider(height: 1, color: c.divider),
              ],
            );
          }),
      ],
    );
  }
}

class _UtilityIcon extends StatelessWidget {
  const _UtilityIcon({
    required this.tooltip,
    required this.icon,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    return IconButton(
      visualDensity: VisualDensity.compact,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 33, minHeight: 34),
      tooltip: tooltip,
      onPressed: onTap,
      icon: Icon(icon, size: 19, color: c.muted),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label, this.danger = false});

  final String label;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: danger ? c.dangerMist : c.surfaceSubtle,
        borderRadius: BorderRadius.circular(PaceRadii.pill),
      ),
      child: Text(
        label,
        maxLines: 1,
        style: PaceTheme.tabular(
          TextStyle(
            fontFamily: PaceTheme.fontFamily,
            fontSize: 12,
            height: 1.1,
            fontWeight: FontWeight.w600,
            color: danger ? c.danger : c.muted,
          ),
        ),
      ),
    );
  }
}

/// Ranked category rows with monochrome icon tiles, hairline bars, right
/// aligned amount + percentage.
class _CategoryRanking extends StatelessWidget {
  const _CategoryRanking({
    required this.controller,
    required this.spentByCategory,
    required this.totalSpent,
    this.maxRows = 5,
  });

  final PaceController controller;
  final Map<String, double> spentByCategory;
  final double totalSpent;
  final int maxRows;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    final rows = <(BudgetCategory, double)>[];
    for (final cat in controller.categories) {
      final spent = spentByCategory[cat.id] ?? 0;
      if (spent > 0.004) rows.add((cat, spent));
    }
    rows.sort((a, b) => b.$2.compareTo(a.$2));
    final visible = rows.take(maxRows).toList();

    if (visible.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 22),
        child: Text(
          'No spending in this period yet.',
          style: t.bodySmall?.copyWith(fontSize: 13),
        ),
      );
    }

    return Column(
      children: List.generate(visible.length, (i) {
        final (cat, spent) = visible[i];
        final ratio = totalSpent > 0
            ? (spent / totalSpent).clamp(0.0, 1.0)
            : 0.0;
        final pct = (ratio * 100).round();
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Row(
                children: [
                  PaceCategoryBadge(category: cat, size: 42, iconSize: 20),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                cat.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: t.bodyLarge?.copyWith(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w500,
                                  color: c.ink,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              controller.displayMoney(spent),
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
                        const SizedBox(height: 9),
                        Row(
                          children: [
                            Expanded(
                              child: PaceProgressBar(
                                progress: ratio,
                                color: c.ink,
                                trackColor: c.ringTrack,
                                height: 3,
                              ),
                            ),
                            const SizedBox(width: 12),
                            SizedBox(
                              width: 36,
                              child: Text(
                                '$pct%',
                                textAlign: TextAlign.right,
                                style: PaceTheme.tabular(
                                  t.bodySmall?.copyWith(
                                    fontSize: 12,
                                    color: c.muted,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (i != visible.length - 1) Divider(height: 1, color: c.divider),
          ],
        );
      }),
    );
  }
}

/// Six minimal vertical bars ending at the selected month.
class _MonthBarStrip extends StatelessWidget {
  const _MonthBarStrip({required this.controller, required this.selectedMonth});

  final PaceController controller;
  final DateTime selectedMonth;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final months = List.generate(
      6,
      (i) => DateTime(selectedMonth.year, selectedMonth.month - 5 + i, 1),
    );
    final spends = [for (final m in months) controller.spentInMonth(m)];
    final maxSpent = spends.fold<double>(1.0, math.max);

    return SizedBox(
      height: 150,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(months.length, (i) {
          final m = months[i];
          final spent = spends[i];
          final active =
              m.year == selectedMonth.year && m.month == selectedMonth.month;
          final ratio = (spent / maxSpent).clamp(0.0, 1.0);
          final barH = spent <= 0
              ? 14.0
              : (active ? 34.0 + 82.0 * ratio : 20.0 + 82.0 * ratio);
          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                HapticFeedback.selectionClick();
                controller.setMonth(m);
              },
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 360),
                    curve: Curves.easeOutCubic,
                    width: 10,
                    height: barH,
                    decoration: BoxDecoration(
                      color: active ? c.ink : c.ringTrack,
                      borderRadius: BorderRadius.circular(PaceRadii.pill),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    DateFormat('MMM').format(m),
                    maxLines: 1,
                    style: TextStyle(
                      fontFamily: PaceTheme.fontFamily,
                      fontSize: 10.5,
                      height: 1.1,
                      fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                      color: active ? c.ink : c.muted,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

/// Interactive scrubbable cumulative Expected-vs-Actual spending curve.
class _PaceCurveCard extends StatefulWidget {
  const _PaceCurveCard({required this.controller, required this.month});

  final PaceController controller;
  final DateTime month;

  @override
  State<_PaceCurveCard> createState() => _PaceCurveCardState();
}

class _PaceCurveCardState extends State<_PaceCurveCard> {
  int? _scrubIdx;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    final ctrl = widget.controller;
    final points = ctrl.paceCurveForMonth(widget.month);
    if (points.length < 2) return const SizedBox.shrink();

    final maxY = points.fold<double>(
      1.0,
      (m, p) => math.max(m, math.max(p.idealCumulative, p.actualCumulative)),
    );
    final activeIdx = (_scrubIdx != null && _scrubIdx! < points.length)
        ? _scrubIdx!
        : points.lastIndexWhere((p) => !p.isFuture).clamp(0, points.length - 1);
    final active = points[activeIdx];
    final delta = active.idealCumulative - active.actualCumulative;
    final ahead = delta >= -0.004;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PaceSectionHeader(
          label: 'PACE CURVE',
          trailing: DateFormat('MMM d').format(active.date),
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            void updateScrub(double dx) {
              final ratio = (dx / width).clamp(0.0, 1.0);
              final idx = (ratio * (points.length - 1)).round();
              if (idx != _scrubIdx) {
                HapticFeedback.selectionClick();
                setState(() => _scrubIdx = idx);
              }
            }

            return GestureDetector(
              onHorizontalDragStart: (d) => updateScrub(d.localPosition.dx),
              onHorizontalDragUpdate: (d) => updateScrub(d.localPosition.dx),
              onHorizontalDragEnd: (_) => setState(() => _scrubIdx = null),
              onTapDown: (d) => updateScrub(d.localPosition.dx),
              onTapUp: (_) => setState(() => _scrubIdx = null),
              child: SizedBox(
                height: 148,
                width: width,
                child: CustomPaint(
                  painter: _PaceCurvePainter(
                    points: points,
                    maxY: maxY * 1.14,
                    activeIndex: activeIdx,
                    idealColor: c.mutedSoft.withValues(alpha: 0.8),
                    actualColor: c.ink,
                    fillColor: c.ink.withValues(alpha: c.isDark ? 0.20 : 0.075),
                    dotBorderColor: c.background,
                  ),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Text(
                '${ctrl.displayMoney(active.idealCumulative)} planned · ${ctrl.displayMoney(active.actualCumulative)} actual',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: t.bodySmall?.copyWith(fontSize: 11.5),
              ),
            ),
            const SizedBox(width: 8),
            if (ahead)
              Flexible(
                child: PaceDeltaPill(
                  label: '${ctrl.displayMoney(delta)} under pace',
                  positive: true,
                  compact: true,
                ),
              )
            else
              Flexible(
                child: Text(
                  '${ctrl.displayMoney(delta.abs())} ahead of pace',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                  style: PaceTheme.tabular(
                    t.bodySmall?.copyWith(
                      fontSize: 11.5,
                      color: c.danger,
                      fontWeight: FontWeight.w600,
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

Color _flowColor(int index, bool isDark) {
  const light = [
    Color(0xFF111111),
    Color(0xFF52525B),
    Color(0xFF9CA3AF),
    Color(0xFFD4D4D8),
  ];
  const dark = [
    Color(0xFFF4F4F5),
    Color(0xFFA1A1AA),
    Color(0xFF71717A),
    Color(0xFF52525B),
  ];
  final palette = isDark ? dark : light;
  return palette[index % palette.length];
}

/// Monochrome Money Flow Sankey card showing Income/Budget split.
class _MoneyFlowSankeyCard extends StatelessWidget {
  const _MoneyFlowSankeyCard({required this.controller, required this.month});

  final PaceController controller;
  final DateTime month;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    final flow = controller.moneyFlowForMonth(month);
    if (flow.sourceAmount <= 0.01 || flow.targets.isEmpty) {
      return const SizedBox.shrink();
    }

    return PaceCard(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('MONEY FLOW', style: t.labelSmall),
              const Spacer(),
              PaceDeltaPill(
                label: '${flow.savingsRatePct}% left',
                positive: flow.savingsRatePct >= 0,
                compact: true,
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: math.max(128.0, flow.targets.length * 40.0),
            child: Row(
              children: [
                SizedBox(
                  width: 68,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        flow.sourceLabel,
                        style: t.bodySmall?.copyWith(fontSize: 11.5),
                      ),
                      const SizedBox(height: 2),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          controller.displayMoney(flow.sourceAmount),
                          style: PaceTheme.tabular(
                            t.titleSmall!.copyWith(fontSize: 13.5),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: CustomPaint(
                    size: Size.infinite,
                    painter: _SankeyPainter(
                      flow: flow,
                      isDark: c.isDark,
                      sourceColor: c.ink.withValues(alpha: 0.78),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 98,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: List.generate(flow.targets.length, (i) {
                      final target = flow.targets[i];
                      final color = _flowColor(i, c.isDark);
                      return Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerRight,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 6,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      color: color,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    target.label,
                                    style: t.bodySmall?.copyWith(fontSize: 11),
                                  ),
                                ],
                              ),
                              Text(
                                controller.displayMoney(target.amount),
                                style: PaceTheme.tabular(
                                  t.bodySmall!.copyWith(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: c.ink,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SankeyPainter extends CustomPainter {
  _SankeyPainter({
    required this.flow,
    required this.isDark,
    required this.sourceColor,
  });

  final MoneyFlowData flow;
  final bool isDark;
  final Color sourceColor;

  @override
  void paint(Canvas canvas, Size size) {
    final total = flow.targets.fold<double>(0.0, (s, t) => s + t.amount);
    if (total <= 0.01) return;

    const gap = 5.0;
    final usableH = size.height - gap * (flow.targets.length - 1);
    const srcBarW = 5.0;
    const dstBarW = 5.0;
    final startX = srcBarW;
    final endX = size.width - dstBarW;

    double srcY = 0;
    double dstY = 0;

    for (var i = 0; i < flow.targets.length; i++) {
      final target = flow.targets[i];
      final frac = (target.amount / total).clamp(0.03, 1.0);
      final bandH = math.max(5.0, usableH * frac);
      final color = _flowColor(i, isDark);

      final path = Path()
        ..moveTo(startX, srcY)
        ..cubicTo(
          startX + (endX - startX) * 0.45,
          srcY,
          startX + (endX - startX) * 0.55,
          dstY,
          endX,
          dstY,
        )
        ..lineTo(endX, dstY + bandH)
        ..cubicTo(
          startX + (endX - startX) * 0.55,
          dstY + bandH,
          startX + (endX - startX) * 0.45,
          srcY + bandH,
          startX,
          srcY + bandH,
        )
        ..close();

      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.fill
          ..color = color.withValues(alpha: isDark ? 0.34 : 0.24),
      );

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(endX, dstY, dstBarW, bandH),
          const Radius.circular(3),
        ),
        Paint()..color = color,
      );

      srcY += bandH + gap;
      dstY += bandH + gap;
    }

    final srcTotalH = math.min(size.height, math.max(8.0, srcY - gap));
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, srcBarW, srcTotalH),
        const Radius.circular(3),
      ),
      Paint()..color = sourceColor,
    );
  }

  @override
  bool shouldRepaint(covariant _SankeyPainter old) =>
      old.flow.sourceAmount != flow.sourceAmount ||
      old.flow.targets.length != flow.targets.length ||
      old.isDark != isDark;
}

/// Lifetime & monthly merchant spending memory list.
class _MerchantMemoryCard extends StatelessWidget {
  const _MerchantMemoryCard({required this.controller});

  final PaceController controller;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    final merchants = controller.merchantMemory.take(5).toList();
    if (merchants.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PaceSectionHeader(label: 'TOP MERCHANTS'),
        const SizedBox(height: 6),
        ...List.generate(merchants.length, (i) {
          final m = merchants[i];
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 11),
                child: Row(
                  children: [
                    PaceInitialBadge(title: m.title, size: 38),
                    const SizedBox(width: 13),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  m.title,
                                  style: t.bodyLarge?.copyWith(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (m.priceHikeDelta > 0.05) ...[
                                const SizedBox(width: 6),
                                Text(
                                  '+${controller.displayMoney(m.priceHikeDelta)}',
                                  style: PaceTheme.tabular(
                                    TextStyle(
                                      fontFamily: PaceTheme.fontFamily,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                      color: c.danger,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${m.visitCount} ${m.visitCount == 1 ? 'visit' : 'visits'}',
                            style: t.bodySmall?.copyWith(fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      controller.displayMoney(
                        m.thisMonthTotal > 0
                            ? m.thisMonthTotal
                            : m.lifetimeTotal,
                      ),
                      style: PaceTheme.tabular(
                        t.titleSmall!.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (i != merchants.length - 1)
                Divider(height: 1, color: c.divider),
            ],
          );
        }),
      ],
    );
  }
}

class _PaceCurvePainter extends CustomPainter {
  _PaceCurvePainter({
    required this.points,
    required this.maxY,
    required this.activeIndex,
    required this.idealColor,
    required this.actualColor,
    required this.fillColor,
    required this.dotBorderColor,
  });

  final List<PaceCurvePoint> points;
  final double maxY;
  final int activeIndex;
  final Color idealColor;
  final Color actualColor;
  final Color fillColor;
  final Color dotBorderColor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height - 8;
    double xFor(int i) =>
        points.length <= 1 ? 0 : (i / (points.length - 1)) * w;
    double yFor(double val) =>
        maxY <= 0 ? h : (h - (val / maxY) * h).clamp(4.0, h);

    // Dashed ideal straight pace line
    final idealPaint = Paint()
      ..color = idealColor
      ..strokeWidth = 1.3
      ..style = PaintingStyle.stroke;
    const dashLen = 4.0;
    const dashGap = 4.0;
    final p0 = Offset(xFor(0), yFor(points.first.idealCumulative));
    final p1 = Offset(
      xFor(points.length - 1),
      yFor(points.last.idealCumulative),
    );
    final totalDist = (p1 - p0).distance;
    for (double d = 0; d < totalDist; d += dashLen + dashGap) {
      final t0 = d / totalDist;
      final t1 = math.min(1.0, (d + dashLen) / totalDist);
      canvas.drawLine(
        Offset.lerp(p0, p1, t0)!,
        Offset.lerp(p0, p1, t1)!,
        idealPaint,
      );
    }

    // Actual cumulative spending path (up to last non-future point)
    final offsets = <Offset>[];
    for (var i = 0; i < points.length; i++) {
      final pt = points[i];
      if (pt.isFuture && i > 0) break;
      offsets.add(Offset(xFor(i), yFor(pt.actualCumulative)));
    }
    if (offsets.isEmpty) return;

    Path buildSmooth(List<Offset> pts) {
      final path = Path()..moveTo(pts.first.dx, pts.first.dy);
      if (pts.length == 1) return path;
      for (var i = 0; i < pts.length - 1; i++) {
        final a = i == 0 ? pts[i] : pts[i - 1];
        final b = pts[i];
        final c = pts[i + 1];
        final d = i + 2 < pts.length ? pts[i + 2] : pts[i + 1];
        final cp1 = Offset(b.dx + (c.dx - a.dx) / 6, b.dy + (c.dy - a.dy) / 6);
        final cp2 = Offset(c.dx - (d.dx - b.dx) / 6, c.dy - (d.dy - b.dy) / 6);
        path.cubicTo(cp1.dx, cp1.dy, cp2.dx, cp2.dy, c.dx, c.dy);
      }
      return path;
    }

    final actualPath = buildSmooth(offsets);
    if (offsets.length > 1) {
      final fillPath = Path.from(actualPath)
        ..lineTo(offsets.last.dx, h)
        ..lineTo(offsets.first.dx, h)
        ..close();
      final gradient = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [fillColor, fillColor.withValues(alpha: 0.0)],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
      canvas.drawPath(fillPath, Paint()..shader = gradient);
    }
    canvas.drawPath(
      actualPath,
      Paint()
        ..color = actualColor
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke,
    );

    // Active scrub guide & dot
    final activePt = points[activeIndex.clamp(0, points.length - 1)];
    final ax = xFor(activeIndex.clamp(0, points.length - 1));
    final ay = yFor(activePt.actualCumulative);
    final guidePaint = Paint()
      ..color = idealColor.withValues(alpha: 0.65)
      ..strokeWidth = 1.0;
    const dash = 3.5;
    const gap = 4.0;
    for (double y = 0; y < h; y += dash + gap) {
      canvas.drawLine(
        Offset(ax, y),
        Offset(ax, math.min(h, y + dash)),
        guidePaint,
      );
    }
    canvas.drawCircle(Offset(ax, ay), 5.5, Paint()..color = dotBorderColor);
    canvas.drawCircle(Offset(ax, ay), 4.0, Paint()..color = actualColor);
  }

  @override
  bool shouldRepaint(covariant _PaceCurvePainter old) =>
      old.activeIndex != activeIndex ||
      old.maxY != maxY ||
      old.actualColor != actualColor ||
      old.points.length != points.length;
}

/// Scrollable 53-week monochrome spending intensity heatmap.
class _YearHeatmapCard extends StatelessWidget {
  const _YearHeatmapCard({required this.controller, required this.year});

  final PaceController controller;
  final int year;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    final daily = controller.yearDailySpendMap(year);
    final maxVal = daily.values.fold<double>(1.0, (m, v) => math.max(m, v));
    final first = DateTime(year, 1, 1);
    final last = DateTime(year, 12, 31);
    final leadBlanks = first.weekday - 1;
    final totalDays = last.difference(first).inDays + 1;
    final totalWeeks = ((leadBlanks + totalDays) / 7).ceil();

    Color cellColor(double v) {
      if (v <= 0.004) return c.surfaceSubtle;
      final ratio = (v / maxVal).clamp(0.15, 1.0);
      return c.ink.withValues(
        alpha: c.isDark ? 0.18 + ratio * 0.62 : 0.16 + ratio * 0.76,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text('YEAR HEATMAP', style: t.labelSmall),
            const Spacer(),
            Text(
              '${controller.currentNoSpendStreak}d streak',
              style: t.bodySmall?.copyWith(
                color: c.ink,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          reverse: year == controller.now.year,
          physics: const BouncingScrollPhysics(),
          child: Row(
            children: List.generate(totalWeeks, (week) {
              return Padding(
                padding: const EdgeInsets.only(right: 3),
                child: Column(
                  children: List.generate(7, (dow) {
                    final idx = week * 7 + dow - leadBlanks;
                    if (idx < 0 || idx >= totalDays) {
                      return const SizedBox(width: 9, height: 12);
                    }
                    final d = first.add(Duration(days: idx));
                    final key =
                        '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
                    final v = daily[key] ?? 0.0;
                    return Container(
                      width: 9,
                      height: 9,
                      margin: const EdgeInsets.only(bottom: 3),
                      decoration: BoxDecoration(
                        color: cellColor(v),
                        borderRadius: BorderRadius.circular(2.5),
                      ),
                    );
                  }),
                ),
              );
            }),
          ),
        ),
      ],
    );
  }
}
