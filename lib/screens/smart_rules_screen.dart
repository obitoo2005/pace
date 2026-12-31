import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../state/pace_controller.dart';
import '../theme/pace_theme.dart';
import '../widgets/pace_widgets.dart';

class SmartRulesScreen extends StatelessWidget {
  const SmartRulesScreen({super.key, required this.controller});

  final PaceController controller;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final rules = controller.smartRules;

        return Scaffold(
          backgroundColor: c.background,
          appBar: AppBar(
            title: Text('Smart Rules', style: t.headlineSmall),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
              onPressed: () => Navigator.pop(context),
            ),
            actions: [
              IconButton(
                tooltip: 'Add rule',
                icon: Icon(Icons.add_rounded, color: c.ink, size: 25),
                onPressed: () => _openEditor(context, null),
              ),
              const SizedBox(width: 6),
            ],
          ),
          body: ListView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              24,
              12,
              24,
              math.max(40.0, MediaQuery.paddingOf(context).bottom + 24.0),
            ),
            children: [
              PaceCard(
                color: c.sageMist,
                borderColor: Colors.transparent,
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('OFFLINE RULES ENGINE', style: t.labelSmall),
                    const SizedBox(height: 6),
                    Text(
                      'Automatically categorizes or ignores auto-captured payments on-device (e.g. "UBER *" → Transport, or "< \$0.50" → Ignore).',
                      style: t.bodySmall?.copyWith(height: 1.4),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              if (rules.isEmpty)
                PaceCard(
                  padding: const EdgeInsets.all(26),
                  child: Column(
                    children: [
                      Icon(
                        Icons.auto_fix_high_rounded,
                        size: 34,
                        color: c.sage,
                      ),
                      const SizedBox(height: 10),
                      Text('No rules yet', style: t.titleSmall),
                      const SizedBox(height: 6),
                      Text(
                        'Create a keyword or micro-amount rule to keep your log spotless.',
                        textAlign: TextAlign.center,
                        style: t.bodySmall,
                      ),
                      const SizedBox(height: 14),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: c.ink,
                          foregroundColor: c.background,
                          shape: const StadiumBorder(),
                        ),
                        onPressed: () => _openEditor(context, null),
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text('New rule'),
                      ),
                    ],
                  ),
                )
              else
                ...rules.map((rule) {
                  final cat = controller.categoryById(rule.categoryId);
                  final isIgnore = rule.action == 'ignore';
                  final titleText = rule.pattern.trim().isNotEmpty
                      ? '"${rule.pattern.trim()}"'
                      : 'Any payment ≤ ${controller.displayMoney(rule.maxAmount ?? 0)}';
                  final subText = isIgnore
                      ? (rule.maxAmount != null &&
                                rule.pattern.trim().isNotEmpty
                            ? 'Ignore when ≤ ${controller.displayMoney(rule.maxAmount!)}'
                            : 'Ignore silently')
                      : 'Tag → ${cat?.name ?? 'Uncategorized'}';

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: PaceCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      onTap: () => _openEditor(context, rule),
                      child: Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: isIgnore ? c.dangerMist : c.sageMist,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              isIgnore
                                  ? Icons.block_rounded
                                  : Icons.label_outline_rounded,
                              size: 18,
                              color: isIgnore ? c.danger : c.sage,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  titleText,
                                  style: t.titleSmall,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  subText,
                                  style: t.bodySmall?.copyWith(fontSize: 11.5),
                                ),
                              ],
                            ),
                          ),
                          Switch(
                            value: rule.active,
                            onChanged: (v) => controller.saveSmartRule(
                              rule.copyWith(active: v),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
            ],
          ),
        );
      },
    );
  }

  void _openEditor(BuildContext context, SmartRule? editing) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    final patternCtrl = TextEditingController(text: editing?.pattern ?? '');
    final maxCtrl = TextEditingController(
      text: editing?.maxAmount != null
          ? editing!.maxAmount!.toStringAsFixed(2)
          : '',
    );
    var action = editing?.action ?? 'tag';
    var catId =
        editing?.categoryId ??
        (controller.categories.isNotEmpty
            ? controller.categories.first.id
            : null);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(ctx).bottom,
            ),
            child: Container(
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(28),
                ),
              ),
              padding: EdgeInsets.fromLTRB(
                24,
                16,
                24,
                MediaQuery.paddingOf(ctx).bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          editing != null ? 'Edit rule' : 'New smart rule',
                          style: t.headlineSmall,
                        ),
                        const Spacer(),
                        if (editing != null)
                          IconButton(
                            icon: Icon(
                              Icons.delete_outline_rounded,
                              color: c.danger,
                            ),
                            onPressed: () async {
                              await controller.deleteSmartRule(editing.id);
                              if (ctx.mounted) Navigator.pop(ctx);
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    PaceSegmentedToggle(
                      options: const ['Auto-tag', 'Ignore'],
                      selectedIndex: action == 'ignore' ? 1 : 0,
                      onChanged: (idx) => setSheetState(
                        () => action = idx == 1 ? 'ignore' : 'tag',
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: patternCtrl,
                      style: t.bodyLarge,
                      decoration: InputDecoration(
                        labelText: 'Merchant keyword (optional for ignore)',
                        hintText: 'e.g. UBER, SPOTIFY, BLUE BOTTLE',
                        filled: true,
                        fillColor: c.surfaceSubtle,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: maxCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      style: PaceTheme.tabular(t.bodyLarge!),
                      decoration: InputDecoration(
                        labelText:
                            'Max amount (${controller.currency.symbol}, optional)',
                        hintText: 'e.g. 0.50 to ignore card auth tests',
                        filled: true,
                        fillColor: c.surfaceSubtle,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    if (action == 'tag') ...[
                      const SizedBox(height: 14),
                      Text('ASSIGN CATEGORY', style: t.labelSmall),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: controller.categories.map((cat) {
                          return ChoiceChip(
                            label: Text(cat.name),
                            selected: catId == cat.id,
                            showCheckmark: false,
                            selectedColor: c.ink,
                            backgroundColor: c.surfaceSubtle,
                            side: BorderSide.none,
                            shape: const StadiumBorder(),
                            onSelected: (_) =>
                                setSheetState(() => catId = cat.id),
                          );
                        }).toList(),
                      ),
                    ],
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: c.ink,
                          foregroundColor: c.background,
                          shape: const StadiumBorder(),
                        ),
                        onPressed: () async {
                          final pat = patternCtrl.text.trim();
                          final maxAmt = double.tryParse(maxCtrl.text.trim());
                          if (pat.isEmpty && maxAmt == null) return;
                          HapticFeedback.mediumImpact();
                          await controller.saveSmartRule(
                            SmartRule(
                              id:
                                  editing?.id ??
                                  'rule_${DateTime.now().microsecondsSinceEpoch}',
                              pattern: pat,
                              categoryId: action == 'tag' ? catId : null,
                              action: action,
                              maxAmount: maxAmt,
                              active: editing?.active ?? true,
                            ),
                          );
                          if (ctx.mounted) Navigator.pop(ctx);
                        },
                        child: Text(
                          editing != null ? 'Save rule' : 'Create rule',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
