import 'package:flutter/services.dart';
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
  const BudgetsScreen({
    super.key,
    required this.controller,
    this.onOpenLog,
  });

  final PaceController controller;
  final VoidCallback? onOpenLog;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    final categories = controller.categories;
    final spentTotal = controller.monthSpent;
    final budgetTotal = controller.monthBudget;
    final recurringTotal = controller.recurringRules
        .where((r) => r.active && !r.isIncome)
        .fold(0.0, (s, r) => s + r.amount);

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
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text('Plan', style: t.headlineMedium),
                const SizedBox(width: 12),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '${controller.displayMoney(spentTotal)} / ${controller.displayMoney(budgetTotal)}',
                        style: PaceTheme.tabular(
                          t.bodySmall!.copyWith(fontSize: 13.5),
                        ),
                        maxLines: 1,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),

            if (categories.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 48),
                child: Center(
                  child: Text(
                    'No categories yet. Add one below.',
                    style: t.bodyMedium?.copyWith(color: c.muted),
                  ),
                ),
              )
            else
              ...List.generate(categories.length, (i) {
                final cat = categories[i];
                final spent = controller.spentForCategory(cat.id);
                final left = cat.monthlyLimit - spent;
                final isOver = left < -0.004;
                final pct =
                    cat.monthlyLimit > 0 ? spent / cat.monthlyLimit : 0.0;
                final isNear = !isOver && pct >= 0.85;
                final barColor = isOver
                    ? c.danger
                    : (isNear
                        ? c.amber
                        : (i == 1 ? c.sage : c.ink));
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: PaceCard(
                    padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                    radius: 22,
                    borderColor: isOver
                        ? c.danger.withValues(alpha: 0.35)
                        : null,
                    onTap: () => _openCategoryEditor(context, cat),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Expanded(
                              child: Text(
                                cat.name,
                                style: t.titleMedium?.copyWith(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w600,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              isOver
                                  ? '${controller.displayMoney(left.abs())} over'
                                  : '${controller.displayMoney(left)} left',
                              style: PaceTheme.tabular(
                                TextStyle(
                                  fontFamily: PaceTheme.fontFamily,
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w600,
                                  color: isOver
                                      ? c.danger
                                      : (isNear ? c.amber : c.ink),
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
                            t.bodySmall!.copyWith(
                              fontSize: 12,
                              color: isNear ? c.amber : c.muted,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        PaceProgressBar(
                          progress: pct,
                          color: barColor,
                          trackColor: c.ringTrack,
                          height: 5,
                        ),
                      ],
                    ),
                  ),
                );
              }),

            const SizedBox(height: 6),
            // Primary showcase side-by-side summary pills
            Row(
              children: [
                Expanded(
                  child: PaceCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 13,
                    ),
                    radius: 999,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              RecurringScreen(controller: controller),
                        ),
                      );
                    },
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          'Recurring · ${controller.displayMoney(recurringTotal)}/mo',
                          maxLines: 1,
                          style: PaceTheme.tabular(
                            t.titleSmall!.copyWith(fontSize: 13),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: PaceCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 13,
                    ),
                    radius: 999,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => GoalsScreen(controller: controller),
                        ),
                      );
                    },
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          'Goals · ${controller.savingsGoals.length} active',
                          maxLines: 1,
                          style: PaceTheme.tabular(
                            t.titleSmall!.copyWith(fontSize: 13),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Calm secondary tools strip
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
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
                  onTap: () => showAutoBudgetSheet(
                    context,
                    controller: controller,
                  ),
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
                      builder: (_) => CoolingOffScreen(controller: controller),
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
                      builder: (_) => ChallengesScreen(controller: controller),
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
              const SizedBox(height: 22),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Row(
                  children: [
                    Text('SAVINGS GOALS', style: t.labelSmall),
                    const Spacer(),
                    GestureDetector(
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => GoalsScreen(controller: controller),
                        ),
                      ),
                      child: Text(
                        'Manage',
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
              ...controller.savingsGoals.take(2).map(
                    (g) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: PaceCard(
                        padding: const EdgeInsets.all(16),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => GoalsScreen(controller: controller),
                          ),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 30,
                                  height: 30,
                                  decoration: BoxDecoration(
                                    color: g.swatch.tint(c.isDark),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    g.icon,
                                    size: 16,
                                    color: g.swatch.accent(c.isDark),
                                  ),
                                ),
                                const SizedBox(width: 11),
                                Expanded(
                                  child: Text(
                                    g.name,
                                    style: t.titleSmall,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  '${controller.displayMoney(g.savedAmount)} / ${controller.displayMoney(g.targetAmount)}',
                                  style: PaceTheme.tabular(
                                    t.bodySmall!.copyWith(
                                      fontWeight: FontWeight.w600,
                                      color: c.ink,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            PaceProgressBar(
                              progress: g.progress,
                              color: g.isComplete
                                  ? c.sage
                                  : g.swatch.accent(c.isDark),
                              height: 5,
                            ),
                          ],
                        ),
                      ),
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
    );
  }

  void _openCategoryEditor(BuildContext context, BudgetCategory? editing) {
    HapticFeedback.selectionClick();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _CategoryEditorSheet(
        controller: controller,
        editing: editing,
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
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
        decoration: BoxDecoration(
          color: accent ? c.sageMist : c.surface,
          borderRadius: BorderRadius.circular(999),
          border: c.isDark ? Border.all(color: c.border, width: 0.7) : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: accent ? c.sage : c.muted),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontFamily: PaceTheme.fontFamily,
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: accent ? c.sage : c.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryEditorSheet extends StatefulWidget {
  const _CategoryEditorSheet({
    required this.controller,
    this.editing,
  });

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
      id: widget.editing?.id ??
          'cat_${DateTime.now().microsecondsSinceEpoch}',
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
    final swatch = CategoryPalette.byKey(_colorKey);

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        ),
        padding: EdgeInsets.fromLTRB(
          24,
          14,
          24,
          bottomSafe > 0 ? bottomSafe + 16 : 24,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: c.divider,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.editing != null ? 'Edit category' : 'New category',
                      style: t.headlineSmall,
                    ),
                  ),
                  if (widget.editing != null)
                    IconButton(
                      onPressed: _delete,
                      icon: Icon(Icons.delete_outline_rounded, color: c.danger),
                      tooltip: 'Delete category',
                    ),
                ],
              ),
              const SizedBox(height: 18),

              // Name & Limit fields
              TextField(
                controller: _nameCtrl,
                textCapitalization: TextCapitalization.words,
                style: t.bodyLarge,
                decoration: InputDecoration(
                  labelText: 'Name',
                  labelStyle: t.bodySmall,
                  filled: true,
                  fillColor: c.surfaceSubtle,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _limitCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                style: PaceTheme.tabular(t.bodyLarge!),
                decoration: InputDecoration(
                  labelText:
                      'Monthly limit (${widget.controller.currency.symbol})',
                  labelStyle: t.bodySmall,
                  filled: true,
                  fillColor: c.surfaceSubtle,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Pastel Color Picker
              Text('COLOR', style: t.labelSmall),
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: CategoryPalette.swatches.map((s) {
                  final active = s.key == _colorKey;
                  return GestureDetector(
                    key: ValueKey('category-color-${s.key}'),
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _colorKey = s.key);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: s.tint(c.isDark),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: active ? s.accent(c.isDark) : Colors.transparent,
                          width: 2.4,
                        ),
                      ),
                      child: Center(
                        child: Container(
                          width: 14,
                          height: 14,
                          decoration: BoxDecoration(
                            color: s.accent(c.isDark),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),

              // Icon Picker
              Text('ICON', style: t.labelSmall),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: CategoryIcons.all.entries.map((e) {
                  final active = e.key == _iconKey;
                  return GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _iconKey = e.key);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: active ? swatch.tint(c.isDark) : c.surfaceSubtle,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: active
                              ? swatch.accent(c.isDark)
                              : Colors.transparent,
                          width: 1.5,
                        ),
                      ),
                      child: Icon(
                        e.value,
                        size: 20,
                        color: active ? swatch.accent(c.isDark) : c.muted,
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  onPressed: _save,
                  style: FilledButton.styleFrom(
                    backgroundColor: c.ink,
                    foregroundColor: c.background,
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
