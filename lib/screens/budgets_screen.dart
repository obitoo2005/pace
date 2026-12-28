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
  const BudgetsScreen({super.key, required this.controller});

  final PaceController controller;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    final categories = controller.categories;
    final spentTotal = controller.monthSpent;
    final budgetTotal = controller.monthBudget;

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
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text('Budgets', style: t.headlineMedium),
                const SizedBox(width: 12),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '${controller.formatMoney(spentTotal)} of ${controller.formatMoney(budgetTotal)}',
                        style: PaceTheme.tabular(
                          t.bodySmall!.copyWith(fontSize: 13),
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
              ...categories.map((cat) {
                final spent = controller.spentForCategory(cat.id);
                final left = cat.monthlyLimit - spent;
                final isOver = left < -0.004;
                final pct =
                    cat.monthlyLimit > 0 ? spent / cat.monthlyLimit : 0.0;
                final isNear = !isOver && pct >= 0.85;
                final barColor = isOver
                    ? c.danger
                    : (isNear ? c.amber : cat.swatch.accent(c.isDark));
                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: PaceCard(
                    padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
                    borderColor: isNear
                        ? c.amber.withValues(alpha: 0.4)
                        : (isOver ? c.danger.withValues(alpha: 0.35) : null),
                    onTap: () => _openCategoryEditor(context, cat),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            PaceCategoryBadge(
                              category: cat,
                              size: 38,
                              iconSize: 19,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    cat.name,
                                    style: t.titleMedium?.copyWith(
                                      fontSize: 15,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    isNear
                                        ? '${controller.formatMoney(spent)} / ${controller.formatMoney(cat.monthlyLimit)} · Near limit'
                                        : '${controller.formatMoney(spent)} / ${controller.formatMoney(cat.monthlyLimit)}',
                                    style: PaceTheme.tabular(
                                      t.bodySmall!.copyWith(
                                        fontSize: 12.5,
                                        color: isNear ? c.amber : c.muted,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              isOver
                                  ? '${controller.formatMoney(left.abs())} over'
                                  : '${controller.formatMoney(left)} left',
                              style: PaceTheme.tabular(
                                TextStyle(
                                  fontFamily: PaceTheme.fontFamily,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: isOver
                                      ? c.danger
                                      : (isNear ? c.amber : c.ink),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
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

            const SizedBox(height: 6),
            Center(
              child: Wrap(
                spacing: 10,
                runSpacing: 10,
                alignment: WrapAlignment.center,
                children: [
                  TextButton.icon(
                    onPressed: () => _openCategoryEditor(context, null),
                    icon: Icon(Icons.add_rounded, size: 19, color: c.ink),
                    label: Text(
                      'Add category',
                      style: t.titleSmall?.copyWith(color: c.ink),
                    ),
                    style: TextButton.styleFrom(
                      backgroundColor: c.surfaceSubtle,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                      shape: const StadiumBorder(),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              RecurringScreen(controller: controller),
                        ),
                      );
                    },
                    icon: Icon(Icons.autorenew_rounded, size: 18, color: c.sage),
                    label: Text(
                      'Recurring',
                      style: t.titleSmall?.copyWith(color: c.sage),
                    ),
                    style: TextButton.styleFrom(
                      backgroundColor: c.sageMist,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                      shape: const StadiumBorder(),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => GoalsScreen(controller: controller),
                        ),
                      );
                    },
                    icon: Icon(Icons.savings_outlined, size: 18, color: c.ink),
                    label: Text(
                      'Goals',
                      style: t.titleSmall?.copyWith(color: c.ink),
                    ),
                    style: TextButton.styleFrom(
                      backgroundColor: c.surfaceSubtle,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                      shape: const StadiumBorder(),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              SubscriptionsScreen(controller: controller),
                        ),
                      );
                    },
                    icon: Icon(Icons.radar_rounded, size: 18, color: c.ink),
                    label: Text(
                      'Radar',
                      style: t.titleSmall?.copyWith(color: c.ink),
                    ),
                    style: TextButton.styleFrom(
                      backgroundColor: c.surfaceSubtle,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                      shape: const StadiumBorder(),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              CoolingOffScreen(controller: controller),
                        ),
                      );
                    },
                    icon: Icon(Icons.hourglass_bottom_rounded,
                        size: 18, color: c.amber),
                    label: Text(
                      'Vault',
                      style: t.titleSmall?.copyWith(color: c.amber),
                    ),
                    style: TextButton.styleFrom(
                      backgroundColor: c.amberMist,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                      shape: const StadiumBorder(),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              WalletsScreen(controller: controller),
                        ),
                      );
                    },
                    icon: Icon(Icons.account_balance_wallet_outlined,
                        size: 18, color: c.ink),
                    label: Text(
                      'Wallets',
                      style: t.titleSmall?.copyWith(color: c.ink),
                    ),
                    style: TextButton.styleFrom(
                      backgroundColor: c.surfaceSubtle,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                      shape: const StadiumBorder(),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      showAutoBudgetSheet(context, controller: controller);
                    },
                    icon: Icon(Icons.auto_fix_high_rounded,
                        size: 18, color: c.sage),
                    label: Text(
                      'Auto-tune',
                      style: t.titleSmall?.copyWith(color: c.sage),
                    ),
                    style: TextButton.styleFrom(
                      backgroundColor: c.sageMist,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                      shape: const StadiumBorder(),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              ChallengesScreen(controller: controller),
                        ),
                      );
                    },
                    icon: Icon(Icons.bolt_rounded, size: 18, color: c.ink),
                    label: Text(
                      'Challenges',
                      style: t.titleSmall?.copyWith(color: c.ink),
                    ),
                    style: TextButton.styleFrom(
                      backgroundColor: c.surfaceSubtle,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                      shape: const StadiumBorder(),
                    ),
                  ),
                ],
              ),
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
                                  '${controller.formatMoney(g.savedAmount)} / ${controller.formatMoney(g.targetAmount)}',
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
                  'Custom monthly cap active (${controller.formatMoney(budgetTotal)}) · Category sum is ${controller.formatMoney(controller.categoryBudgetSum)}',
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
                  Text(
                    widget.editing != null ? 'Edit category' : 'New category',
                    style: t.headlineSmall,
                  ),
                  const Spacer(),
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
