import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../state/pace_controller.dart';
import '../theme/pace_theme.dart';
import '../widgets/pace_widgets.dart';

class GoalsScreen extends StatelessWidget {
  const GoalsScreen({super.key, required this.controller});

  final PaceController controller;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final goals = controller.savingsGoals;
        final saved = controller.totalGoalsSaved;
        final target = controller.totalGoalsTarget;

        return Scaffold(
          backgroundColor: c.background,
          appBar: AppBar(
            title: Text('Goals', style: t.headlineSmall),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
              onPressed: () => Navigator.pop(context),
            ),
            actions: [
              IconButton(
                onPressed: () => _openEditor(context, null),
                icon: Icon(Icons.add_rounded, color: c.ink, size: 25),
                tooltip: 'New goal',
              ),
              const SizedBox(width: 6),
            ],
          ),
          body: ListView(
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 48),
            children: [
              PaceCard(
                color: c.sageMist,
                borderColor: Colors.transparent,
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('TOTAL SAVED', style: t.labelSmall),
                    const SizedBox(height: 6),
                    Text(
                      controller.displayMoney(saved),
                      style: PaceTheme.tabular(
                        t.headlineMedium!.copyWith(color: c.ink),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      goals.isEmpty
                          ? 'Create calm savings envelopes for anything ahead.'
                          : 'of ${controller.displayMoney(target)} across ${goals.length} ${goals.length == 1 ? 'goal' : 'goals'}',
                      style: t.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              if (goals.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 42),
                  child: Column(
                    children: [
                      Icon(
                        Icons.savings_outlined,
                        size: 38,
                        color: c.muted.withValues(alpha: 0.45),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'No savings goals yet',
                        style: t.bodyLarge?.copyWith(color: c.muted),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Set aside funds for a laptop, trip, or safety cushion.',
                        style: t.bodySmall,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                )
              else
                ...goals.map((goal) {
                  final accent = c.ink;
                  final badgeIcon = c.isDark
                      ? const Color(0xFF0B0B0D)
                      : Colors.white;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: PaceCard(
                      padding: const EdgeInsets.all(18),
                      onTap: () => _openEditor(context, goal),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: accent,
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                child: Icon(
                                  goal.icon,
                                  size: 19,
                                  color: badgeIcon,
                                ),
                              ),
                              const SizedBox(width: 13),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      goal.name,
                                      style: t.titleMedium?.copyWith(
                                        fontSize: 15,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      goal.isComplete
                                          ? 'Goal reached'
                                          : '${controller.displayMoney(goal.remaining)} to go',
                                      style: t.bodySmall?.copyWith(
                                        color: goal.isComplete
                                            ? c.sage
                                            : c.muted,
                                        fontWeight: goal.isComplete
                                            ? FontWeight.w600
                                            : FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                '${controller.displayMoney(goal.savedAmount)} / ${controller.displayMoney(goal.targetAmount)}',
                                style: PaceTheme.tabular(
                                  TextStyle(
                                    fontFamily: PaceTheme.fontFamily,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: c.ink,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          PaceProgressBar(
                            progress: goal.progress,
                            color: accent,
                            trackColor: c.ringTrack,
                            height: 3,
                          ),
                          const SizedBox(height: 14),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              _GoalActionChip(
                                label: '+ Deposit',
                                tint: c.sageMist,
                                color: c.sage,
                                onTap: () => _openAdjustDialog(
                                  context,
                                  goal: goal,
                                  isDeposit: true,
                                ),
                              ),
                              _GoalActionChip(
                                label: 'Withdraw',
                                tint: c.surfaceSubtle,
                                color: c.muted,
                                onTap: () => _openAdjustDialog(
                                  context,
                                  goal: goal,
                                  isDeposit: false,
                                ),
                              ),
                              Text(
                                '${(goal.progress * 100).round()}%',
                                style: PaceTheme.tabular(
                                  t.bodySmall!.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: accent,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              const SizedBox(height: 8),
              Center(
                child: TextButton.icon(
                  onPressed: () => _openEditor(context, null),
                  icon: Icon(Icons.add_rounded, size: 19, color: c.ink),
                  label: Text(
                    'Add goal',
                    style: t.titleSmall?.copyWith(color: c.ink),
                  ),
                  style: TextButton.styleFrom(
                    backgroundColor: c.surfaceSubtle,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    shape: const StadiumBorder(),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _openAdjustDialog(
    BuildContext context, {
    required SavingsGoal goal,
    required bool isDeposit,
  }) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    final ctrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: c.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          isDeposit ? 'Add to ${goal.name}' : 'Withdraw from ${goal.name}',
          style: t.headlineSmall?.copyWith(fontSize: 19),
        ),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: PaceTheme.tabular(t.bodyLarge!),
          decoration: InputDecoration(
            prefixText: '${controller.currency.symbol} ',
            hintText: '100',
            filled: true,
            fillColor: c.surfaceSubtle,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel', style: TextStyle(color: c.muted)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: c.ink,
              foregroundColor: c.background,
              shape: const StadiumBorder(),
            ),
            onPressed: () async {
              final amt = double.tryParse(ctrl.text.trim()) ?? 0;
              if (amt > 0) {
                HapticFeedback.mediumImpact();
                await controller.adjustGoalBalance(
                  goal.id,
                  isDeposit ? amt : -amt,
                );
              }
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text(isDeposit ? 'Deposit' : 'Withdraw'),
          ),
        ],
      ),
    );
  }

  void _openEditor(BuildContext context, SavingsGoal? editing) {
    HapticFeedback.selectionClick();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) =>
          _GoalEditorSheet(controller: controller, editing: editing),
    );
  }
}

class _GoalActionChip extends StatelessWidget {
  const _GoalActionChip({
    required this.label,
    required this.tint,
    required this.color,
    required this.onTap,
  });

  final String label;
  final Color tint;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: tint,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: PaceTheme.fontFamily,
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ),
    );
  }
}

class _GoalEditorSheet extends StatefulWidget {
  const _GoalEditorSheet({required this.controller, this.editing});

  final PaceController controller;
  final SavingsGoal? editing;

  @override
  State<_GoalEditorSheet> createState() => _GoalEditorSheetState();
}

class _GoalEditorSheetState extends State<_GoalEditorSheet> {
  late TextEditingController _nameCtrl;
  late TextEditingController _targetCtrl;
  late TextEditingController _savedCtrl;
  late String _iconKey;
  late String _colorKey;

  @override
  void initState() {
    super.initState();
    final e = widget.editing;
    _nameCtrl = TextEditingController(text: e?.name ?? '');
    _targetCtrl = TextEditingController(
      text: e != null
          ? (e.targetAmount == e.targetAmount.roundToDouble()
                ? e.targetAmount.toStringAsFixed(0)
                : e.targetAmount.toStringAsFixed(2))
          : '',
    );
    _savedCtrl = TextEditingController(
      text: e != null && e.savedAmount > 0
          ? (e.savedAmount == e.savedAmount.roundToDouble()
                ? e.savedAmount.toStringAsFixed(0)
                : e.savedAmount.toStringAsFixed(2))
          : '',
    );
    _iconKey = e?.iconKey ?? 'savings';
    _colorKey = e?.colorKey ?? 'sage';
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _targetCtrl.dispose();
    _savedCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    final target = double.tryParse(_targetCtrl.text.trim()) ?? 0;
    final saved = double.tryParse(_savedCtrl.text.trim()) ?? 0;
    if (name.isEmpty || target <= 0) {
      HapticFeedback.heavyImpact();
      return;
    }
    HapticFeedback.mediumImpact();
    final goal = SavingsGoal(
      id: widget.editing?.id ?? 'goal_${DateTime.now().microsecondsSinceEpoch}',
      name: name,
      targetAmount: target,
      savedAmount: saved < 0 ? 0 : saved,
      iconKey: _iconKey,
      colorKey: _colorKey,
      sortOrder:
          widget.editing?.sortOrder ?? widget.controller.savingsGoals.length,
    );
    await widget.controller.saveSavingsGoal(goal);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final bottomSafe = MediaQuery.paddingOf(context).bottom;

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
                    widget.editing != null ? 'Edit goal' : 'New goal',
                    style: t.headlineSmall,
                  ),
                  const Spacer(),
                  if (widget.editing != null)
                    IconButton(
                      onPressed: () async {
                        await widget.controller.deleteSavingsGoal(
                          widget.editing!.id,
                        );
                        if (context.mounted) Navigator.pop(context);
                      },
                      icon: Icon(Icons.delete_outline_rounded, color: c.danger),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _nameCtrl,
                textCapitalization: TextCapitalization.words,
                style: t.bodyLarge,
                decoration: InputDecoration(
                  labelText: 'Goal name (e.g., Laptop, Trip)',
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
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _targetCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      style: PaceTheme.tabular(t.bodyLarge!),
                      decoration: InputDecoration(
                        labelText:
                            'Target (${widget.controller.currency.symbol})',
                        labelStyle: t.bodySmall,
                        filled: true,
                        fillColor: c.surfaceSubtle,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(18),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _savedCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      style: PaceTheme.tabular(t.bodyLarge!),
                      decoration: InputDecoration(
                        labelText: 'Saved so far',
                        labelStyle: t.bodySmall,
                        filled: true,
                        fillColor: c.surfaceSubtle,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(18),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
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
              const SizedBox(height: 18),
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
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: active ? c.ink : c.surfaceSubtle,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Icon(
                        e.value,
                        size: 19,
                        color: active
                            ? (c.isDark
                                  ? const Color(0xFF0B0B0D)
                                  : Colors.white)
                            : c.muted,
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
                    widget.editing != null ? 'Save changes' : 'Create goal',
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
