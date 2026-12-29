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
  const SummaryScreen({
    super.key,
    required this.controller,
    this.onOpenLog,
  });

  final PaceController controller;
  final VoidCallback? onOpenLog;

  @override
  State<SummaryScreen> createState() => _SummaryScreenState();
}

class _SummaryScreenState extends State<SummaryScreen> {
  // 0 = Month, 1 = Year, 2 = Calendar
  int _mode = 0;
  DateTime? _selectedDay;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    final ctrl = widget.controller;
    final month = ctrl.selectedMonth;
    final periodLabel =
        _mode == 1 ? '${month.year}' : DateFormat('MMMM').format(month);

    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        bottom: false,
        child: ListView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          padding: EdgeInsets.fromLTRB(
            24,
            18,
            24,
            PaceBottomBar.clearanceFor(context) + 14,
          ),
          children: [
            Row(
              children: [
                Text('Stats', style: t.headlineMedium),
                const SizedBox(width: 8),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: _StatsModeTextSwitcher(
                        selectedIndex: _mode,
                        onChanged: (idx) => setState(() => _mode = idx),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Quiet period switcher + utility icon strip
            Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: PacePeriodSwitcher(
                        label: periodLabel,
                        onPrev: () => _mode == 1
                            ? ctrl.setMonth(
                                DateTime(month.year - 1, month.month, 1))
                            : ctrl.shiftMonth(-1),
                        onNext: () => _mode == 1
                            ? ctrl.setMonth(
                                DateTime(month.year + 1, month.month, 1))
                            : ctrl.shiftMonth(1),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                  tooltip: 'Personal CPI',
                  icon: Icon(Icons.show_chart_rounded, size: 19, color: c.muted),
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => PersonalCpiScreen(controller: ctrl),
                      ),
                    );
                  },
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                  tooltip: 'Receipt line-item split',
                  icon: Icon(Icons.receipt_long_outlined,
                      size: 18, color: c.muted),
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    showReceiptSplitSheet(context, controller: ctrl);
                  },
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                  tooltip: 'Subscription radar',
                  icon: Icon(Icons.radar_rounded, size: 19, color: c.muted),
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => SubscriptionsScreen(controller: ctrl),
                      ),
                    );
                  },
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                  tooltip: 'Share recap card',
                  icon: Icon(Icons.auto_awesome_outlined,
                      size: 19, color: c.sage),
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    final stats = _mode == 1
                        ? ctrl.wrappedStatsForYear(month.year)
                        : ctrl.wrappedStatsForMonth(month);
                    showWrappedSheet(context, controller: ctrl, stats: stats);
                  },
                ),
              ],
            ),
            const SizedBox(height: 18),

            AnimatedSwitcher(
              duration: const Duration(milliseconds: 240),
              child: _mode == 1
                  ? _buildYearView(context, month.year)
                  : (_mode == 2
                      ? _buildCalendarView(context, month)
                      : _buildMonthView(context)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMonthView(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    final ctrl = widget.controller;

    final budget = ctrl.monthBudget;
    final spent = ctrl.monthSpent;
    final remaining = budget - spent;
    final isOver = remaining < -0.004;
    final forecast = ctrl.forecastForMonth(ctrl.selectedMonth);
    final projSave = forecast.projectedMonthEndBalance;
    final onPace = projSave >= -0.004;
    final yearPoints = ctrl.yearlyOverview(ctrl.selectedMonth.year);
    final maxMonthSpent = yearPoints.fold<double>(
      1.0,
      (m, p) => math.max(m, p.spent),
    );

    return Column(
      key: const ValueKey('month_view'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Cardless showcase hero: soft mint pill + bold spent figure
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: onPace ? PaceTheme.mintMist(c.isDark) : c.dangerMist,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            isOver
                ? 'Over budget · ${ctrl.displayMoney(remaining.abs())}'
                : (onPace
                    ? 'On pace · Save ${ctrl.displayMoney(projSave > 0 ? projSave : remaining)}'
                    : 'Above pace · ${ctrl.displayMoney(projSave.abs())}'),
            style: PaceTheme.tabular(
              TextStyle(
                fontFamily: PaceTheme.fontFamily,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: onPace ? PaceTheme.mint(c.isDark) : c.danger,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                ctrl.displayMoney(spent),
                maxLines: 1,
                style: PaceTheme.tabular(
                  t.displayLarge!.copyWith(fontSize: 38, letterSpacing: -1.6),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'spent',
                maxLines: 1,
                style: t.bodyLarge?.copyWith(color: c.muted),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Signature full-width continuous bezier Cumulative Pace Curve
        _PaceCurveCard(controller: ctrl, month: ctrl.selectedMonth),
        const SizedBox(height: 22),

        // Slim 12-bar vertical capsule month strip (J F M A M J J A S O N D)
        SizedBox(
          height: 78,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: yearPoints.map((p) {
              final active = p.month == ctrl.selectedMonth.month;
              final ratio =
                  maxMonthSpent > 0 ? (p.spent / maxMonthSpent).clamp(0.0, 1.0) : 0.0;
              final h = p.spent <= 0 ? 18.0 : math.max(18.0, 52.0 * ratio);
              final letter =
                  DateFormat('MMMM').format(DateTime(ctrl.selectedMonth.year, p.month))[0];
              return Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    ctrl.setMonth(DateTime(ctrl.selectedMonth.year, p.month, 1));
                  },
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        width: 8,
                        height: h,
                        decoration: BoxDecoration(
                          color: active
                              ? c.ink
                              : (c.isDark
                                  ? const Color(0xFF23252C)
                                  : const Color(0xFFE5E7EB)),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        letter,
                        style: TextStyle(
                          fontFamily: PaceTheme.fontFamily,
                          fontSize: 10.5,
                          fontWeight:
                              active ? FontWeight.w700 : FontWeight.w500,
                          color: active ? c.ink : c.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 28),

        // Borderless Top Merchants list directly on canvas
        _MerchantMemoryCard(controller: ctrl),
        const SizedBox(height: 22),

        // Money Flow Sankey Ribbon Card (tucked cleanly below the fold)
        _MoneyFlowSankeyCard(controller: ctrl, month: ctrl.selectedMonth),
      ],
    );
  }

  Widget _buildYearView(BuildContext context, int year) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    final ctrl = widget.controller;

    final points = ctrl.yearlyOverview(year);
    final totalSpent = ctrl.yearlyTotalSpent(year);
    final activeMonths = points.where((p) => p.spent > 0).length;
    final avgMonthly = activeMonths > 0 ? totalSpent / activeMonths : 0.0;
    final maxSpent = points.fold<double>(
      1.0,
      (m, p) => math.max(m, math.max(p.spent, p.budget)),
    );
    final catMap = ctrl.yearlyCategorySpent(year);

    return Column(
      key: ValueKey('year_$year'),
      children: [
        PaceCard(
          color: c.sageMist,
          borderColor: Colors.transparent,
          padding: const EdgeInsets.all(24),
          child: SizedBox(
            width: double.infinity,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ctrl.displayMoney(totalSpent),
                  style: PaceTheme.tabular(
                    t.headlineMedium!.copyWith(fontSize: 30, color: c.ink),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  activeMonths > 0
                      ? 'Spent in $year · ${ctrl.displayMoney(avgMonthly)} / month avg'
                      : 'No expenses logged in $year',
                  style: t.bodyMedium?.copyWith(
                    color: c.sage,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),

        // 12-month minimalist vertical bar chart
        PaceCard(
          padding: const EdgeInsets.fromLTRB(18, 22, 18, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 4),
                child: Text('MONTHLY TREND', style: t.labelSmall),
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: 148,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: points.map((p) {
                    final active = p.month == ctrl.selectedMonth.month;
                    final ratio =
                        maxSpent > 0 ? (p.spent / maxSpent).clamp(0.0, 1.0) : 0.0;
                    final barH = p.spent <= 0 ? 4.0 : math.max(10.0, 114 * ratio);
                    final isOver = p.budget > 0 && p.spent > p.budget;
                    final barColor = isOver
                        ? c.danger
                        : (active ? c.sage : c.sage.withValues(alpha: 0.35));
                    final label =
                        DateFormat('M').format(DateTime(year, p.month));
                    return Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          ctrl.setMonth(DateTime(year, p.month, 1));
                          setState(() => _mode = 0);
                        },
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 420),
                              curve: Curves.easeOutCubic,
                              width: 12,
                              height: barH,
                              decoration: BoxDecoration(
                                color: p.spent <= 0 ? c.ringTrack : barColor,
                                borderRadius: BorderRadius.circular(999),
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
            ],
          ),
        ),
        const SizedBox(height: 16),

        // GitHub-style Year Dot Heatmap + No-spend streak
        _YearHeatmapCard(controller: ctrl, year: year),
        const SizedBox(height: 16),

        if (catMap.isNotEmpty)
          PaceCard(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$year BY CATEGORY', style: t.labelSmall),
                const SizedBox(height: 16),
                ...ctrl.categories.map((cat) {
                  final val = catMap[cat.id] ?? 0;
                  final ratio = totalSpent > 0 ? val / totalSpent : 0.0;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(cat.name, style: t.bodyMedium),
                            ),
                            Text(
                              ctrl.displayMoney(val),
                              style: PaceTheme.tabular(
                                t.titleSmall!.copyWith(fontSize: 13.5),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 7),
                        PaceProgressBar(
                          progress: ratio,
                          color: cat.swatch.accent(c.isDark),
                          trackColor: c.surfaceSubtle,
                          height: 8,
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildCalendarView(BuildContext context, DateTime month) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    final ctrl = widget.controller;

    final firstDay = DateTime(month.year, month.month, 1);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final leadingBlanks = (firstDay.weekday - 1) % 7; // Mon = 0 .. Sun = 6
    final dailyTotals = ctrl.dailySpentMapForMonth(month);
    final maxDaySpend = dailyTotals.values.fold<double>(
      1.0,
      (m, v) => math.max(m, v),
    );
    final dailyTarget = daysInMonth > 0 && ctrl.baseMonthBudget > 0
        ? ctrl.baseMonthBudget / daysInMonth
        : 0.0;

    final activeDay = (_selectedDay != null &&
            _selectedDay!.year == month.year &&
            _selectedDay!.month == month.month)
        ? _selectedDay!
        : (month.year == ctrl.now.year && month.month == ctrl.now.month
            ? DateTime(ctrl.now.year, ctrl.now.month, ctrl.now.day)
            : firstDay);
    final dayItems = ctrl.transactionsForDay(activeDay);
    final daySpent = dailyTotals[activeDay.day] ?? 0.0;

    const weekdays = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    Color heatColor(double amount, bool isSelected) {
      if (isSelected) return c.ink;
      if (amount <= 0) return c.surfaceSubtle;
      if (dailyTarget > 0 && amount > dailyTarget * 1.4) {
        return c.dangerMist;
      }
      if (dailyTarget > 0 && amount > dailyTarget) {
        return c.amberMist;
      }
      final ratio = (amount / maxDaySpend).clamp(0.18, 1.0);
      return c.sage.withValues(alpha: c.isDark ? 0.25 + ratio * 0.45 : 0.14 + ratio * 0.36);
    }

    return Column(
      key: ValueKey('cal_${month.year}_${month.month}'),
      children: [
        // No-spend days & streak strip
        Row(
          children: [
            Expanded(
              child: PaceCard(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('NO-SPEND DAYS',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.labelSmall?.copyWith(fontSize: 10)),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        '${ctrl.noSpendDaysInMonth(month)} days',
                        style: PaceTheme.tabular(t.titleSmall!),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: PaceCard(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('CURRENT STREAK',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.labelSmall?.copyWith(fontSize: 10)),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        '${ctrl.currentNoSpendStreak} days',
                        style: PaceTheme.tabular(
                          t.titleSmall!.copyWith(color: c.sage),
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
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
          child: Column(
            children: [
              Row(
                children: weekdays
                    .map(
                      (w) => Expanded(
                        child: Center(
                          child: Text(w, style: t.labelSmall),
                        ),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 12),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: 6,
                  crossAxisSpacing: 6,
                  childAspectRatio: 0.96,
                ),
                itemCount: leadingBlanks + daysInMonth,
                itemBuilder: (_, idx) {
                  if (idx < leadingBlanks) return const SizedBox.shrink();
                  final day = idx - leadingBlanks + 1;
                  final spent = dailyTotals[day] ?? 0.0;
                  final selected = activeDay.day == day;
                  return GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(
                        () => _selectedDay =
                            DateTime(month.year, month.month, day),
                      );
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      decoration: BoxDecoration(
                        color: heatColor(spent, selected),
                        borderRadius: BorderRadius.circular(12),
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
                                  fontWeight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: selected ? c.background : c.ink,
                                ),
                              ),
                            ),
                            if (spent > 0) ...[
                              const SizedBox(height: 1),
                              Container(
                                width: 4,
                                height: 4,
                                decoration: BoxDecoration(
                                  color: selected
                                      ? c.background.withValues(alpha: 0.85)
                                      : (dailyTarget > 0 &&
                                              spent > dailyTarget * 1.4
                                          ? c.danger
                                          : c.sage),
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
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Row(
            children: [
              Text(
                DateFormat('EEE, MMM d').format(activeDay).toUpperCase(),
                style: t.labelSmall,
              ),
              const Spacer(),
              Text(
                ctrl.displayMoney(daySpent),
                style: PaceTheme.tabular(
                  t.labelSmall!.copyWith(color: c.ink),
                ),
              ),
              const SizedBox(width: 10),
              GestureDetector(
                onTap: () => showAddExpenseSheet(
                  context,
                  controller: ctrl,
                  presetDate: activeDay,
                ),
                child: Icon(Icons.add_circle_outline_rounded,
                    size: 18, color: c.sage),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        if (dayItems.isEmpty)
          PaceCard(
            padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 18),
            child: Center(
              child: Text(
                'No spending logged on this day',
                style: t.bodySmall,
              ),
            ),
          )
        else
          PaceCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Column(
              children: List.generate(dayItems.length, (i) {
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
                            PaceCategoryBadge(
                              category: cat,
                              size: 32,
                              iconSize: 16,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                item.title,
                                style: t.bodyLarge?.copyWith(fontSize: 14),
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
                                  color: item.isIncome ? c.sage : c.ink,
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
            ),
          ),
      ],
    );
  }
}

/// Minimal text switcher (`Month · Year · Cal`) matching the Stats showcase.
class _StatsModeTextSwitcher extends StatelessWidget {
  const _StatsModeTextSwitcher({
    required this.selectedIndex,
    required this.onChanged,
  });

  final int selectedIndex;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    const labels = ['Month', 'Year', 'Cal'];
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(labels.length, (i) {
        final active = i == selectedIndex;
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (i > 0)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text(
                  '·',
                  style: TextStyle(
                    color: c.muted.withValues(alpha: 0.5),
                    fontSize: 13,
                  ),
                ),
              ),
            GestureDetector(
              onTap: () {
                if (i != selectedIndex) HapticFeedback.selectionClick();
                onChanged(i);
              },
              child: Text(
                labels[i],
                style: TextStyle(
                  fontFamily: PaceTheme.fontFamily,
                  fontSize: 13,
                  fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                  color: active ? c.ink : c.muted,
                ),
              ),
            ),
          ],
        );
      }),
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
                height: 158,
                width: width,
                child: CustomPaint(
                  painter: _PaceCurvePainter(
                    points: points,
                    maxY: maxY * 1.12,
                    activeIndex: activeIdx,
                    idealColor: c.muted.withValues(alpha: 0.35),
                    actualColor: ahead ? c.sage : c.danger,
                    fillColor: (ahead ? c.sage : c.danger)
                        .withValues(alpha: c.isDark ? 0.24 : 0.16),
                    dotBorderColor: c.background,
                  ),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 6),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 8,
          children: [
            Text(
              DateFormat('MMM d').format(active.date),
              style: t.bodySmall?.copyWith(fontSize: 11.5),
            ),
            Text(
              ahead
                  ? '${ctrl.displayMoney(delta)} under pace'
                  : '${ctrl.displayMoney(delta.abs())} ahead of pace',
              style: t.bodySmall?.copyWith(
                fontSize: 11.5,
                color: ahead ? PaceTheme.mint(c.isDark) : c.danger,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Smooth curved pastel Money Flow Sankey card showing Income/Budget split.
class _MoneyFlowSankeyCard extends StatelessWidget {
  const _MoneyFlowSankeyCard({
    required this.controller,
    required this.month,
  });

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
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('MONEY FLOW', style: t.labelSmall),
              const Spacer(),
              Text(
                '${flow.savingsRatePct}% left',
                style: PaceTheme.tabular(
                  t.bodySmall!.copyWith(
                    color: c.sage,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: math.max(128.0, flow.targets.length * 40.0),
            child: Row(
              children: [
                // Left source node label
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
                // Curved pastel ribbons
                Expanded(
                  child: CustomPaint(
                    size: Size.infinite,
                    painter: _SankeyPainter(
                      flow: flow,
                      isDark: c.isDark,
                      sourceColor: c.ink.withValues(alpha: 0.72),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // Right target node labels
                SizedBox(
                  width: 96,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: flow.targets.map((target) {
                      final color = CategoryPalette.byKey(target.colorKey)
                          .accent(c.isDark);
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
                                  Icon(Icons.circle, color: color, size: 6),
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
                    }).toList(),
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
    final srcBarW = 6.0;
    final dstBarW = 6.0;
    final startX = srcBarW;
    final endX = size.width - dstBarW;

    double srcY = 0;
    double dstY = 0;

    for (final target in flow.targets) {
      final frac = (target.amount / total).clamp(0.03, 1.0);
      final bandH = math.max(5.0, usableH * frac);
      final color = CategoryPalette.byKey(target.colorKey).accent(isDark);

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

      final paint = Paint()
        ..style = PaintingStyle.fill
        ..color = color.withValues(alpha: isDark ? 0.52 : 0.44);
      canvas.drawPath(path, paint);

      // Rounded target cap bar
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

    // Source bar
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

/// Lifetime & monthly merchant spending memory card.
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
        Text('TOP MERCHANTS', style: t.labelSmall),
        const SizedBox(height: 10),
        ...List.generate(merchants.length, (i) {
          final m = merchants[i];
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 11),
                child: Row(
                  children: [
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
              if (i != merchants.length - 1) Divider(height: 1, color: c.divider),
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
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke;
    const dashLen = 5.0;
    const dashGap = 4.0;
    final p0 = Offset(xFor(0), yFor(points.first.idealCumulative));
    final p1 = Offset(xFor(points.length - 1), yFor(points.last.idealCumulative));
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
    final actualPath = Path();
    final fillPath = Path();
    var lastRealIdx = 0;
    for (var i = 0; i < points.length; i++) {
      final pt = points[i];
      if (pt.isFuture && i > 0) break;
      lastRealIdx = i;
      final x = xFor(i);
      final y = yFor(pt.actualCumulative);
      if (i == 0) {
        actualPath.moveTo(x, y);
        fillPath.moveTo(x, h);
        fillPath.lineTo(x, y);
      } else {
        actualPath.lineTo(x, y);
        fillPath.lineTo(x, y);
      }
    }
    fillPath.lineTo(xFor(lastRealIdx), h);
    fillPath.close();

    // Gradient fill beneath smooth bezier pace curve
    final gradient = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        fillColor,
        fillColor.withValues(alpha: 0.0),
      ],
    ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawPath(fillPath, Paint()..shader = gradient);
    canvas.drawPath(
      actualPath,
      Paint()
        ..color = actualColor
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke,
    );

    // Active scrub guide & dot
    final ax = xFor(activeIndex);
    final ay = yFor(points[activeIndex].actualCumulative);
    canvas.drawLine(
      Offset(ax, 0),
      Offset(ax, h),
      Paint()
        ..color = actualColor.withValues(alpha: 0.25)
        ..strokeWidth = 1.2,
    );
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

/// GitHub-style scrollable 53-week spending intensity dot heatmap.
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
      return c.sage.withValues(
        alpha: c.isDark ? 0.28 + ratio * 0.62 : 0.20 + ratio * 0.72,
      );
    }

    return PaceCard(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('YEAR HEATMAP', style: t.labelSmall),
              const Spacer(),
              Text(
                '${controller.currentNoSpendStreak}d streak',
                style: t.bodySmall?.copyWith(
                  color: c.sage,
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

      ),
    );
  }
}
