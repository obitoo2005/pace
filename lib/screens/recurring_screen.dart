import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../models/models.dart';
import '../state/pace_controller.dart';
import '../theme/pace_theme.dart';
import '../widgets/pace_widgets.dart';

class RecurringScreen extends StatelessWidget {
  const RecurringScreen({super.key, required this.controller});

  final PaceController controller;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final rules = controller.recurringRules;
        final activeMonthlyTotal = rules
            .where((r) => r.active && !r.isIncome)
            .fold(0.0, (s, r) => s + r.amount);

        return Scaffold(
          backgroundColor: c.background,
          appBar: AppBar(
            title: Text('Recurring', style: t.headlineSmall),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
              onPressed: () => Navigator.pop(context),
            ),
            actions: [
              IconButton(
                onPressed: () => _openEditor(context, null),
                icon: Icon(Icons.add_rounded, color: c.ink, size: 25),
                tooltip: 'Add recurring item',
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
                    Text('MONTHLY COMMITTED', style: t.labelSmall),
                    const SizedBox(height: 6),
                    Text(
                      controller.displayMoney(activeMonthlyTotal),
                      style: PaceTheme.tabular(
                        t.headlineMedium!.copyWith(color: c.ink),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Automatically logged once each month on its due day.',
                      style: t.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              if (rules.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 42),
                  child: Column(
                    children: [
                      Icon(
                        Icons.autorenew_rounded,
                        size: 38,
                        color: c.muted.withValues(alpha: 0.45),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'No recurring bills yet',
                        style: t.bodyLarge?.copyWith(color: c.muted),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Add rent, internet, or subscriptions once.',
                        style: t.bodySmall,
                      ),
                    ],
                  ),
                )
              else
                ...rules.map((rule) {
                  final cat = controller.categoryById(rule.categoryId);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: PaceCard(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                      onTap: () => _openEditor(context, rule),
                      child: Row(
                        children: [
                          PaceCategoryBadge(
                            category: cat,
                            size: 36,
                            iconSize: 18,
                          ),
                          const SizedBox(width: 13),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  rule.title,
                                  style: t.titleMedium?.copyWith(
                                    fontSize: 15,
                                    color: rule.active ? c.ink : c.muted,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Day ${rule.dayOfMonth} · ${rule.isIncome ? 'Income' : (cat?.name ?? 'Uncategorized')}',
                                  style: t.bodySmall,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            rule.isIncome
                                ? '+${controller.displayMoney(rule.amount)}'
                                : controller.displayMoney(rule.amount),
                            style: PaceTheme.tabular(
                              TextStyle(
                                fontFamily: PaceTheme.fontFamily,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: !rule.active
                                    ? c.muted
                                    : (rule.isIncome ? c.sage : c.ink),
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Transform.scale(
                            scale: 0.82,
                            alignment: Alignment.centerRight,
                            child: Switch(
                              value: rule.active,
                              activeTrackColor: c.sage,
                              onChanged: (v) {
                                HapticFeedback.selectionClick();
                                controller.saveRecurringRule(
                                  rule.copyWith(active: v),
                                );
                              },
                            ),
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
                    'Add recurring',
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

  void _openEditor(BuildContext context, RecurringRule? editing) {
    HapticFeedback.selectionClick();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) =>
          _RecurringEditorSheet(controller: controller, editing: editing),
    );
  }
}

class _RecurringEditorSheet extends StatefulWidget {
  const _RecurringEditorSheet({required this.controller, this.editing});

  final PaceController controller;
  final RecurringRule? editing;

  @override
  State<_RecurringEditorSheet> createState() => _RecurringEditorSheetState();
}

class _RecurringEditorSheetState extends State<_RecurringEditorSheet> {
  late TextEditingController _titleCtrl;
  late TextEditingController _amountCtrl;
  late bool _isIncome;
  late int _dayOfMonth;
  late String? _categoryId;

  @override
  void initState() {
    super.initState();
    final e = widget.editing;
    final cats = widget.controller.categories;
    _titleCtrl = TextEditingController(text: e?.title ?? '');
    _amountCtrl = TextEditingController(
      text: e != null
          ? (e.amount == e.amount.roundToDouble()
                ? e.amount.toStringAsFixed(0)
                : e.amount.toStringAsFixed(2))
          : '',
    );
    _isIncome = e?.isIncome ?? false;
    _dayOfMonth = e?.dayOfMonth ?? 1;
    _categoryId = e?.categoryId ?? (cats.isNotEmpty ? cats.first.id : null);
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final title = _titleCtrl.text.trim();
    final amount = double.tryParse(_amountCtrl.text.trim()) ?? 0;
    if (title.isEmpty || amount <= 0) {
      HapticFeedback.heavyImpact();
      return;
    }
    HapticFeedback.mediumImpact();
    final rule = RecurringRule(
      id: widget.editing?.id ?? 'rec_${DateTime.now().microsecondsSinceEpoch}',
      title: title,
      amount: amount,
      isIncome: _isIncome,
      categoryId: _isIncome ? null : _categoryId,
      dayOfMonth: _dayOfMonth,
      active: widget.editing?.active ?? true,
      lastAppliedPeriod: widget.editing?.lastAppliedPeriod,
    );
    await widget.controller.saveRecurringRule(rule);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final bottomSafe = MediaQuery.paddingOf(context).bottom;
    final cats = widget.controller.categories;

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
                      widget.editing != null
                          ? 'Edit recurring'
                          : 'New recurring',
                      style: t.headlineSmall,
                    ),
                  ),
                  if (widget.editing != null)
                    IconButton(
                      onPressed: () async {
                        await widget.controller.deleteRecurringRule(
                          widget.editing!.id,
                        );
                        if (context.mounted) Navigator.pop(context);
                      },
                      icon: Icon(Icons.delete_outline_rounded, color: c.danger),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Center(
                child: PaceSegmentedToggle(
                  options: const ['Expense', 'Income'],
                  selectedIndex: _isIncome ? 1 : 0,
                  compact: true,
                  onChanged: (idx) => setState(() => _isIncome = idx == 1),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _titleCtrl,
                textCapitalization: TextCapitalization.words,
                style: t.bodyLarge,
                decoration: InputDecoration(
                  labelText: 'Title (e.g., Rent, Spotify)',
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
                    flex: 3,
                    child: TextField(
                      controller: _amountCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      style: PaceTheme.tabular(t.bodyLarge!),
                      decoration: InputDecoration(
                        labelText:
                            'Amount (${widget.controller.currency.symbol})',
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
                    flex: 2,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: c.surfaceSubtle,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<int>(
                          value: _dayOfMonth,
                          isExpanded: true,
                          dropdownColor: c.surface,
                          items: List.generate(
                            28,
                            (i) => DropdownMenuItem(
                              value: i + 1,
                              child: Text('Day ${i + 1}', style: t.bodyMedium),
                            ),
                          ),
                          onChanged: (v) {
                            if (v != null) setState(() => _dayOfMonth = v);
                          },
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (!_isIncome && cats.isNotEmpty) ...[
                const SizedBox(height: 18),
                Text('CATEGORY', style: t.labelSmall),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: cats.map((cat) {
                    final active = cat.id == _categoryId;
                    final onInk = c.isDark
                        ? const Color(0xFF0B0B0D)
                        : Colors.white;
                    return GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _categoryId = cat.id);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: active ? c.ink : c.surfaceSubtle,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          cat.name,
                          style: TextStyle(
                            fontFamily: PaceTheme.fontFamily,
                            fontSize: 12.5,
                            fontWeight: active
                                ? FontWeight.w600
                                : FontWeight.w500,
                            color: active ? onInk : c.muted,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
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
                    widget.editing != null ? 'Save changes' : 'Add recurring',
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
