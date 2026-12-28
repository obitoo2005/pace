import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../state/pace_controller.dart';
import '../theme/pace_theme.dart';
import '../widgets/pace_widgets.dart';

class SummaryScreen extends StatefulWidget {
  const SummaryScreen({super.key, required this.controller});

  final PaceController controller;

  @override
  State<SummaryScreen> createState() => _SummaryScreenState();
}

class _SummaryScreenState extends State<SummaryScreen> {
  bool _yearly = false;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    final ctrl = widget.controller;
    final month = ctrl.selectedMonth;
    final periodLabel =
        _yearly ? '${month.year}' : DateFormat('MMMM').format(month);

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
            20,
            24,
            PaceBottomBar.clearanceFor(context) + 18,
          ),
          children: [
            Text('Summary', style: t.headlineMedium),
            const SizedBox(height: 16),

            // Switcher row: < December >   [Month | Year]
            Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: PacePeriodSwitcher(
                        label: periodLabel,
                        onPrev: () => _yearly
                            ? ctrl.setMonth(
                                DateTime(month.year - 1, month.month, 1))
                            : ctrl.shiftMonth(-1),
                        onNext: () => _yearly
                            ? ctrl.setMonth(
                                DateTime(month.year + 1, month.month, 1))
                            : ctrl.shiftMonth(1),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                PaceSegmentedToggle(
                  options: const ['Month', 'Year'],
                  selectedIndex: _yearly ? 1 : 0,
                  compact: true,
                  onChanged: (idx) => setState(() => _yearly = idx == 1),
                ),
              ],
            ),
            const SizedBox(height: 22),

            AnimatedSwitcher(
              duration: const Duration(milliseconds: 240),
              child: _yearly
                  ? _buildYearView(context, month.year)
                  : _buildMonthView(context),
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
    final pct = budget > 0 ? (spent / budget * 100).round() : 0;
    final spentMap = ctrl.categorySpentMap(ctrl.selectedMonth);
    final maxVal = ctrl.categories.fold<double>(
      1.0,
      (m, cat) => math.max(m, math.max(spentMap[cat.id] ?? 0, cat.monthlyLimit)),
    );
    final top = ctrl.topCategory;

    return Column(
      key: const ValueKey('month_view'),
      children: [
        // Calm sage (or blush) hero card
        PaceCard(
          color: isOver ? c.dangerMist : c.sageMist,
          borderColor: Colors.transparent,
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
          child: SizedBox(
            width: double.infinity,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isOver
                      ? '${ctrl.formatMoney(remaining.abs())} over'
                      : '${ctrl.formatMoney(remaining)} left',
                  style: PaceTheme.tabular(
                    t.headlineMedium!.copyWith(
                      fontSize: 30,
                      color: isOver ? c.danger : c.ink,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  isOver
                      ? 'Over budget · $pct% spent'
                      : 'Under budget · $pct% spent',
                  style: t.bodyMedium?.copyWith(
                    color: isOver ? c.danger : c.sage,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 22),

        // Clean pastel horizontal bar chart (no gridlines, no clutter)
        PaceCard(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('BY CATEGORY', style: t.labelSmall),
              const SizedBox(height: 18),
              if (ctrl.categories.isEmpty)
                Text('Add categories to see your breakdown.', style: t.bodySmall)
              else
                ...List.generate(ctrl.categories.length, (i) {
                  final cat = ctrl.categories[i];
                  final val = spentMap[cat.id] ?? 0;
                  final ratio = maxVal > 0 ? val / maxVal : 0.0;
                  final isCatOver =
                      cat.monthlyLimit > 0 && val > cat.monthlyLimit;
                  return Padding(
                    padding: EdgeInsets.only(
                      bottom: i == ctrl.categories.length - 1 ? 0 : 16,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                cat.name,
                                style: t.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w500,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Text(
                              ctrl.formatMoney(val),
                              style: PaceTheme.tabular(
                                TextStyle(
                                  fontFamily: PaceTheme.fontFamily,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: isCatOver ? c.danger : c.ink,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        PaceProgressBar(
                          progress: ratio,
                          color: isCatOver
                              ? c.danger
                              : cat.swatch.accent(c.isDark),
                          trackColor: c.surfaceSubtle,
                          height: 10,
                        ),
                      ],
                    ),
                  );
                }),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Two calm side-by-side metric tiles (equal height)
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: PaceCard(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('AVG / DAY', style: t.labelSmall),
                      const SizedBox(height: 8),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          ctrl.formatMoney(ctrl.avgDailySpend),
                          maxLines: 1,
                          style: PaceTheme.tabular(
                            t.titleMedium!.copyWith(fontSize: 18),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: PaceCard(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('TOP CATEGORY', style: t.labelSmall),
                      const SizedBox(height: 8),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          top != null
                              ? '${top.key.name.split(' ').first} · ${ctrl.formatMoney(top.value)}'
                              : '—',
                          maxLines: 1,
                          style: PaceTheme.tabular(
                            t.titleMedium!.copyWith(fontSize: 16),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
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
                  ctrl.formatMoney(totalSpent),
                  style: PaceTheme.tabular(
                    t.headlineMedium!.copyWith(fontSize: 30, color: c.ink),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  activeMonths > 0
                      ? 'Spent in $year · ${ctrl.formatMoney(avgMonthly)} / month avg'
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
                          setState(() => _yearly = false);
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
                              ctrl.formatMoney(val),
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
}
