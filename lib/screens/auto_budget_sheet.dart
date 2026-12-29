import 'package:material_ui/material_ui.dart';

import '../services/pace_haptics.dart';
import '../state/pace_controller.dart';
import '../theme/pace_theme.dart';
import '../widgets/pace_widgets.dart';

Future<void> showAutoBudgetSheet(
  BuildContext context, {
  required PaceController controller,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _AutoBudgetSheet(controller: controller),
  );
}

class _AutoBudgetSheet extends StatefulWidget {
  const _AutoBudgetSheet({required this.controller});

  final PaceController controller;

  @override
  State<_AutoBudgetSheet> createState() => _AutoBudgetSheetState();
}

class _AutoBudgetSheetState extends State<_AutoBudgetSheet> {
  double _savingsPct = 15;
  int _lastTick = 15;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    final ctrl = widget.controller;
    final recs = ctrl.autoBudgetRecommendations(targetSavingsPct: _savingsPct);
    final oldTotal = recs.fold(0.0, (s, r) => s + r.currentLimit);
    final newTotal = recs.fold(0.0, (s, r) => s + r.recommendedLimit);

    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(
        24,
        14,
        24,
        MediaQuery.paddingOf(context).bottom + 20,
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
            const SizedBox(height: 16),
            Text('Zero-Decision Auto-Budget', style: t.headlineSmall),
            const SizedBox(height: 4),
            Text(
              'Tunes every category from your last 90 days of real spending.',
              style: t.bodySmall,
            ),
            const SizedBox(height: 18),

            Row(
              children: [
                Text('TARGET SAVINGS', style: t.labelSmall),
                const Spacer(),
                Text(
                  '${_savingsPct.round()}% cut',
                  style: PaceTheme.tabular(
                    t.titleSmall!.copyWith(color: c.sage),
                  ),
                ),
              ],
            ),
            Slider(
              value: _savingsPct,
              min: 0,
              max: 40,
              divisions: 8,
              activeColor: c.sage,
              inactiveColor: c.ringTrack,
              onChanged: (v) {
                if (v.round() != _lastTick) {
                  _lastTick = v.round();
                  PaceHaptics.dialTick();
                }
                setState(() => _savingsPct = v);
              },
            ),
            const SizedBox(height: 6),
            Divider(height: 1, color: c.divider),

            ...recs.map((r) {
              final changed = (r.recommendedLimit - r.currentLimit).abs() >= 1;
              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    child: Row(
                      children: [
                        PaceCategoryBadge(
                          category: r.category,
                          size: 30,
                          iconSize: 15,
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(r.category.name, style: t.titleSmall),
                              Text(
                                r.avgMonthlySpend > 0
                                    ? '90d avg: ${ctrl.displayMoney(r.avgMonthlySpend)}/mo'
                                    : 'No recent spend',
                                style: t.bodySmall?.copyWith(fontSize: 11.5),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          changed
                              ? '${ctrl.displayMoney(r.currentLimit)} → ${ctrl.displayMoney(r.recommendedLimit)}'
                              : ctrl.displayMoney(r.currentLimit),
                          style: PaceTheme.tabular(
                            t.bodySmall!.copyWith(
                              fontWeight: FontWeight.w600,
                              color: changed ? c.sage : c.muted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Divider(height: 1, color: c.divider),
                ],
              );
            }),

            const SizedBox(height: 14),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 8,
              runSpacing: 4,
              children: [
                Text('Monthly total', style: t.bodySmall),
                Text(
                  '${ctrl.displayMoney(oldTotal)} → ${ctrl.displayMoney(newTotal)}',
                  style: PaceTheme.tabular(
                    t.titleSmall!.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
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
                  PaceHaptics.saveConfirm();
                  await ctrl.applyAutoBudgets(recs);
                  if (context.mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Category budgets auto-tuned'),
                      ),
                    );
                  }
                },
                child: const Text('Apply limits'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
