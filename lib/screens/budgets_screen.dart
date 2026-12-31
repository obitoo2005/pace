import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../state/pace_controller.dart';
import '../theme/pace_theme.dart';
import '../widgets/pace_widgets.dart';
import 'auto_budget_sheet.dart';
import 'challenges_screen.dart';
import 'cooling_off_screen.dart';
import 'goals_screen.dart';
import 'recurring_screen.dart';
import 'subscriptions_screen.dart';
import 'wallets_screen.dart';

class BudgetsScreen extends StatelessWidget {
  const BudgetsScreen({super.key, required this.controller, this.onOpenLog});

  final PaceController controller;
  final VoidCallback? onOpenLog;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    final categories = controller.categories;
    final spentTotal = controller.monthSpent;
    final budgetTotal = controller.monthBudget;
    final remaining = budgetTotal - spentTotal;
    final isOver = remaining < -0.004;
    final recurringTotal = controller.recurringRules
        .where((r) => r.active && !r.isIncome)
        .fold(0.0, (s, r) => s + r.amount);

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
            18,
            PaceSpacing.screenH,
            PaceBottomBar.clearanceFor(context) + 14,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Header: Plan title + spent / budget summary
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    'Plan',
                    style: t.headlineMedium?.copyWith(
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.9,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '${controller.displayMoney(spentTotal)} / ${controller.displayMoney(budgetTotal)}',
                          style: PaceTheme.tabular(
                            t.bodySmall?.copyWith(
                              fontSize: 13,
                              color: c.muted,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          maxLines: 1,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // ── Matte obsidian virtual balance card
              _ObsidianBalanceCard(
                monthLabel: DateFormat('MMMM yyyy')
                    .format(controller.selectedMonth),
                remainingText: controller.displayMoney(remaining.abs()),
                isOver: isOver,
                spentText: controller.displayMoney(spentTotal),
                budgetText: controller.displayMoney(budgetTotal),
                progress: budgetTotal > 0 ? spentTotal / budgetTotal : 0.0,
              ),
              const SizedBox(height: 28),

              // ── Monthly budgets section
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'MONTHLY BUDGETS',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.labelSmall?.copyWith(
                        letterSpacing: 1.1,
                        fontWeight: FontWeight.w600,
                        color: c.muted,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _openCategoryEditor(context, null),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.add_rounded, size: 15, color: c.ink),
                            const SizedBox(width: 3),
                            Text(
                              'Add category',
                              style: t.bodySmall?.copyWith(
                                color: c.ink,
                                fontWeight: FontWeight.w600,
                                fontSize: 12.5,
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

              if (categories.isEmpty)
                PaceCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 34,
                  ),
                  child: Center(
                    child: Text(
                      'No categories yet. Add one below.',
                      style: t.bodyMedium?.copyWith(color: c.muted),
                    ),
                  ),
                )
              else
                PaceCard(
                  padding: EdgeInsets.zero,
                  radius: PaceRadii.xl,
                  child: Column(
                    children: List.generate(categories.length, (i) {
                      final cat = categories[i];
                      final spent = controller.spentForCategory(cat.id);
                      final left = cat.monthlyLimit - spent;
                      final over = left < -0.004;
                      final pct = cat.monthlyLimit > 0
                          ? spent / cat.monthlyLimit
                          : 0.0;
                      final isNear = !over && pct >= 0.85;
                      return Column(
                        children: [
                          InkWell(
                            onTap: () => _openCategoryEditor(context, cat),
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(
                                16,
                                15,
                                16,
                                15,
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  PaceCategoryBadge(
                                    category: cat,
                                    size: 42,
                                    iconSize: 20,
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.baseline,
                                          textBaseline: TextBaseline.alphabetic,
                                          children: [
                                            Expanded(
                                              child: Text(
                                                cat.name,
                                                style: t.titleSmall?.copyWith(
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            Text(
                                              over
                                                  ? '${controller.displayMoney(left.abs())} over'
                                                  : '${controller.displayMoney(left)} left',
                                              style: PaceTheme.tabular(
                                                TextStyle(
                                                  fontFamily:
                                                      PaceTheme.fontFamily,
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w600,
                                                  color: over
                                                      ? c.danger
                                                      : c.ink,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          isNear
                                              ? '${controller.displayMoney(spent)} of ${controller.displayMoney(cat.monthlyLimit)} · Near limit'
                                              : '${controller.displayMoney(spent)} of ${controller.displayMoney(cat.monthlyLimit)}',
                                          style: PaceTheme.tabular(
                                            t.bodySmall?.copyWith(
                                              fontSize: 12,
                                              color: over
                                                  ? c.danger
                                                  : (isNear
                                                        ? c.amber
                                                        : c.muted),
                                            ),
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 11),
                                        PaceProgressBar(
                                          progress: pct,
                                          color: over ? c.danger : c.ink,
                                          trackColor: c.ringTrack,
                                          height: 3,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (i != categories.length - 1)
                            Divider(
                              height: 1,
                              thickness: 1,
                              indent: 72,
                              color: c.divider,
                            ),
                        ],
                      );
                    }),
                  ),
                ),

              const SizedBox(height: 16),

              // ── Showcase pills: Recurring · Goals
              Row(
                children: [
                  Expanded(
                    child: _OutlinePill(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                RecurringScreen(controller: controller),
                          ),
                        );
                      },
                      child: Text(
                        'Recurring · ${controller.displayMoney(recurringTotal)}/mo',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: PaceTheme.tabular(
                          t.titleSmall?.copyWith(fontSize: 13),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _OutlinePill(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => GoalsScreen(controller: controller),
                          ),
                        );
                      },
                      child: Text(
                        'Goals · ${controller.savingsGoals.length} active',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: PaceTheme.tabular(
                          t.titleSmall?.copyWith(fontSize: 13),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // ── Calm secondary tools strip
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _PlanMiniChip(
                    icon: Icons.add_rounded,
                    label: 'Add category',
                    onTap: () => _openCategoryEditor(context, null),
                  ),
                  _PlanMiniChip(
                    icon: Icons.auto_fix_high_rounded,
                    label: 'Auto-tune',
                    accent: true,
                    onTap: () =>
                        showAutoBudgetSheet(context, controller: controller),
                  ),
                  _PlanMiniChip(
                    icon: Icons.radar_rounded,
                    label: 'Radar',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            SubscriptionsScreen(controller: controller),
                      ),
                    ),
                  ),
                  _PlanMiniChip(
                    icon: Icons.hourglass_bottom_rounded,
                    label: 'Vault',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            CoolingOffScreen(controller: controller),
                      ),
                    ),
                  ),
                  _PlanMiniChip(
                    icon: Icons.account_balance_wallet_outlined,
                    label: 'Wallets',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => WalletsScreen(controller: controller),
                      ),
                    ),
                  ),
                  _PlanMiniChip(
                    icon: Icons.bolt_rounded,
                    label: 'Challenges',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            ChallengesScreen(controller: controller),
                      ),
                    ),
                  ),
                  if (onOpenLog != null)
                    _PlanMiniChip(
                      icon: Icons.receipt_long_outlined,
                      label: 'All entries',
                      onTap: onOpenLog!,
                    ),
                ],
              ),

              if (controller.savingsGoals.isNotEmpty) ...[
                const SizedBox(height: 28),
                PaceSectionHeader(
                  label: 'SAVINGS GOALS',
                  trailing: 'Manage',
                  onTapTrailing: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => GoalsScreen(controller: controller),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                PaceCard(
                  padding: EdgeInsets.zero,
                  radius: PaceRadii.xl,
                  child: Column(
                    children: [
                      for (
                        var i = 0;
                        i < controller.savingsGoals.take(2).length;
                        i++
                      )
                        Builder(
                          builder: (_) {
                            final goals = controller.savingsGoals
                                .take(2)
                                .toList();
                            final g = goals[i];
                            return Column(
                              children: [
                                InkWell(
                                  onTap: () => Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) =>
                                          GoalsScreen(controller: controller),
                                    ),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                      16,
                                      15,
                                      16,
                                      15,
                                    ),
                                    child: Column(
                                      children: [
                                        Row(
                                          children: [
                                            Container(
                                              width: 38,
                                              height: 38,
                                              decoration: BoxDecoration(
                                                color: c.inkSoft,
                                                borderRadius:
                                                    BorderRadius.circular(11),
                                              ),
                                              child: Icon(
                                                g.icon,
                                                size: 18,
                                                color: Colors.white,
                                              ),
                                            ),
                                            const SizedBox(width: 13),
                                            Expanded(
                                              child: Text(
                                                g.name,
                                                style: t.titleSmall?.copyWith(
                                                  fontSize: 15,
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            Text(
                                              '${controller.displayMoney(g.savedAmount)} / ${controller.displayMoney(g.targetAmount)}',
                                              style: PaceTheme.tabular(
                                                t.bodySmall?.copyWith(
                                                  fontWeight: FontWeight.w600,
                                                  color: c.ink,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 12),
                                        PaceProgressBar(
                                          progress: g.progress,
                                          color: c.ink,
                                          height: 3,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                if (i != goals.length - 1)
                                  Divider(
                                    height: 1,
                                    thickness: 1,
                                    indent: 67,
                                    color: c.divider,
                                  ),
                              ],
                            );
                          },
                        ),
                    ],
                  ),
                ),
              ],

              if (controller.settings.monthlyBudgetOverride != null) ...[
                const SizedBox(height: 18),
                Center(
                  child: Text(
                    'Custom monthly cap active (${controller.displayMoney(budgetTotal)}) · Category sum is ${controller.displayMoney(controller.categoryBudgetSum)}',
                    textAlign: TextAlign.center,
                    style: t.bodySmall?.copyWith(fontSize: 12),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _openCategoryEditor(BuildContext context, BudgetCategory? editing) {
    HapticFeedback.selectionClick();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) =>
          _CategoryEditorSheet(controller: controller, editing: editing),
    );
  }
}

/// Matte obsidian virtual card preview of the month's balance.
class _ObsidianBalanceCard extends StatelessWidget {
  const _ObsidianBalanceCard({
    required this.monthLabel,
    required this.remainingText,
    required this.isOver,
    required this.spentText,
    required this.budgetText,
    required this.progress,
  });

  final String monthLabel;
  final String remainingText;
  final bool isOver;
  final String spentText;
  final String budgetText;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    return Container(
      height: 196,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(PaceRadii.xl),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [c.cardStart, c.cardEnd],
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.06),
          width: 1,
        ),
        boxShadow: PaceShadows.card(c.isDark),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(PaceRadii.xl),
        child: Stack(
          children: [
            // Whisper-soft light bloom in the top-right corner.
            Positioned(
              right: -46,
              top: -64,
              child: Container(
                width: 180,
                height: 180,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      Colors.white.withValues(alpha: 0.10),
                      Colors.white.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'PACE',
                        style: TextStyle(
                          fontFamily: PaceTheme.fontFamily,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 2.4,
                          color: c.cardText,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        monthLabel.toUpperCase(),
                        style: TextStyle(
                          fontFamily: PaceTheme.fontFamily,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.2,
                          color: c.cardMuted,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        Icons.contactless_outlined,
                        size: 19,
                        color: c.cardText.withValues(alpha: 0.8),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    isOver ? 'OVER BUDGET' : 'AVAILABLE TO SPEND',
                    style: TextStyle(
                      fontFamily: PaceTheme.fontFamily,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.3,
                      color: c.cardMuted,
                    ),
                  ),
                  const SizedBox(height: 5),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      remainingText,
                      maxLines: 1,
                      style: PaceTheme.tabular(
                        TextStyle(
                          fontFamily: PaceTheme.fontFamily,
                          fontSize: 38,
                          height: 1.05,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -1.2,
                          color: c.cardText,
                        ),
                      ),
                    ),
                  ),
                  const Spacer(),
                  // Ultra-thin progress track
                  ClipRRect(
                    borderRadius: BorderRadius.circular(PaceRadii.pill),
                    child: LinearProgressIndicator(
                      value: progress.clamp(0.0, 1.0),
                      minHeight: 2,
                      backgroundColor: Colors.white.withValues(alpha: 0.16),
                      valueColor: AlwaysStoppedAnimation<Color>(
                        Colors.white.withValues(alpha: 0.92),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _CardMetric(label: 'SPENT', value: spentText),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _CardMetric(label: 'BUDGET', value: budgetText),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CardMetric extends StatelessWidget {
  const _CardMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            label,
            maxLines: 1,
            style: TextStyle(
              fontFamily: PaceTheme.fontFamily,
              fontSize: 9.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.2,
              color: c.cardMuted,
            ),
          ),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            maxLines: 1,
            style: PaceTheme.tabular(
              TextStyle(
                fontFamily: PaceTheme.fontFamily,
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
                color: c.cardText,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _OutlinePill extends StatelessWidget {
  const _OutlinePill({required this.onTap, required this.child});

  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    return Material(
      color: c.surface,
      shape: StadiumBorder(side: BorderSide(color: c.border, width: 1)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Center(child: child),
        ),
      ),
    );
  }
}

class _PlanMiniChip extends StatelessWidget {
  const _PlanMiniChip({
    required this.icon,
    required this.label,
    required this.onTap,
    this.accent = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final fg = accent
        ? (c.isDark ? const Color(0xFF0B0B0D) : Colors.white)
        : c.ink;
    return Material(
      color: accent
          ? c.ink
          : (c.isDark ? c.surfaceSubtle : const Color(0xFFF5F6F8)),
      borderRadius: BorderRadius.circular(PaceRadii.pill),
      child: InkWell(
        borderRadius: BorderRadius.circular(PaceRadii.pill),
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: accent ? fg : c.muted),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontFamily: PaceTheme.fontFamily,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryEditorSheet extends StatefulWidget {
  const _CategoryEditorSheet({required this.controller, this.editing});

  final PaceController controller;
  final BudgetCategory? editing;

  @override
  State<_CategoryEditorSheet> createState() => _CategoryEditorSheetState();
}

class _CategoryEditorSheetState extends State<_CategoryEditorSheet> {
  late TextEditingController _nameCtrl;
  late TextEditingController _limitCtrl;
  late String _iconKey;
  late String _colorKey;

  @override
  void initState() {
    super.initState();
    final e = widget.editing;
    _nameCtrl = TextEditingController(text: e?.name ?? '');
    _limitCtrl = TextEditingController(
      text: e != null
          ? (e.monthlyLimit == e.monthlyLimit.roundToDouble()
                ? e.monthlyLimit.toStringAsFixed(0)
                : e.monthlyLimit.toStringAsFixed(2))
          : '',
    );
    _iconKey = e?.iconKey ?? 'other';
    _colorKey = e?.colorKey ?? 'sage';
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _limitCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    final limit = double.tryParse(_limitCtrl.text.trim()) ?? 0;
    if (name.isEmpty || limit <= 0) {
      HapticFeedback.heavyImpact();
      return;
    }
    HapticFeedback.mediumImpact();
    final cat = BudgetCategory(
      id: widget.editing?.id ?? 'cat_${DateTime.now().microsecondsSinceEpoch}',
      name: name,
      iconKey: _iconKey,
      colorKey: _colorKey,
      monthlyLimit: limit,
      sortOrder:
          widget.editing?.sortOrder ?? widget.controller.categories.length,
    );
    await widget.controller.saveCategory(cat);
    if (mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    final e = widget.editing;
    if (e == null) return;
    HapticFeedback.mediumImpact();
    await widget.controller.deleteCategory(e.id);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final bottomSafe = MediaQuery.paddingOf(context).bottom;
    final iconColor = c.isDark ? const Color(0xFF0B0B0D) : Colors.white;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(PaceRadii.xxl),
          ),
        ),
        padding: EdgeInsets.fromLTRB(
          PaceSpacing.screenH,
          10,
          PaceSpacing.screenH,
          bottomSafe > 0 ? bottomSafe + 16 : 22,
        ),
        child: SingleChildScrollView(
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
              const SizedBox(height: 10),
              // ── Cancel · centered title · delete
              Row(
                children: [
                  SizedBox(
                    width: 76,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: () => Navigator.pop(context),
                        style: TextButton.styleFrom(
                          foregroundColor: c.muted,
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          minimumSize: const Size(0, 40),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          textStyle: TextStyle(
                            fontFamily: PaceTheme.fontFamily,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        child: const FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text('Cancel'),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      widget.editing != null ? 'Edit category' : 'New category',
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.titleMedium?.copyWith(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 76,
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: widget.editing != null
                          ? IconButton(
                              onPressed: _delete,
                              visualDensity: VisualDensity.compact,
                              icon: Icon(
                                Icons.delete_outline_rounded,
                                color: c.danger,
                                size: 21,
                              ),
                              tooltip: 'Delete category',
                            )
                          : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // ── Hairline detail fields
              TextField(
                controller: _nameCtrl,
                textCapitalization: TextCapitalization.words,
                style: t.bodyLarge,
                decoration: InputDecoration(
                  hintText: 'Category name',
                  hintStyle: t.bodyLarge?.copyWith(color: c.mutedSoft),
                  filled: true,
                  fillColor: c.surfaceSubtle,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 15,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(PaceRadii.md),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(PaceRadii.md),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(PaceRadii.md),
                    borderSide: BorderSide(color: c.ink, width: 1.2),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _limitCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                style: PaceTheme.tabular(t.bodyLarge),
                decoration: InputDecoration(
                  hintText:
                      'Monthly limit (${widget.controller.currency.symbol})',
                  hintStyle: t.bodyLarge?.copyWith(color: c.mutedSoft),
                  filled: true,
                  fillColor: c.surfaceSubtle,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 15,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(PaceRadii.md),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(PaceRadii.md),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(PaceRadii.md),
                    borderSide: BorderSide(color: c.ink, width: 1.2),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // ── Color picker (feature keys preserved; rendered monochrome)
              Text('COLOR', style: t.labelSmall),
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: CategoryPalette.swatches.asMap().entries.map((entry) {
                  final s = entry.value;
                  final active = s.key == _colorKey;
                  final shades = [c.ink, c.muted, c.mutedSoft, c.ringTrack];
                  final dot = shades[entry.key % shades.length];
                  return GestureDetector(
                    key: ValueKey('category-color-${s.key}'),
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _colorKey = s.key);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: c.surfaceSubtle,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: active ? c.ink : Colors.transparent,
                          width: 2,
                        ),
                      ),
                      child: Center(
                        child: Container(
                          width: 13,
                          height: 13,
                          decoration: BoxDecoration(
                            color: dot,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),

              // ── Icon picker (monochrome obsidian selected tile)
              Text('ICON', style: t.labelSmall),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: CategoryIcons.all.entries.map((e) {
                  final active = e.key == _iconKey;
                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _iconKey = e.key);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: active
                            ? c.inkSoft
                            : (c.isDark
                                  ? c.surfaceSubtle
                                  : const Color(0xFFF5F6F8)),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: active ? c.ink : Colors.transparent,
                          width: 1.2,
                        ),
                      ),
                      child: Icon(
                        e.value,
                        size: 19,
                        color: active ? Colors.white : c.muted,
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),

              SizedBox(
                width: double.infinity,
                height: 54,
                child: FilledButton(
                  onPressed: _save,
                  style: FilledButton.styleFrom(
                    backgroundColor: c.ink,
                    foregroundColor: iconColor,
                    shape: const StadiumBorder(),
                    elevation: 0,
                  ),
                  child: Text(
                    widget.editing != null ? 'Save changes' : 'Create category',
                    style: const TextStyle(
                      fontFamily: PaceTheme.fontFamily,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
