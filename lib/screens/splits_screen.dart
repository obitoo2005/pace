import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../state/pace_controller.dart';
import '../theme/pace_theme.dart';
import '../widgets/pace_widgets.dart';

class SplitsScreen extends StatelessWidget {
  const SplitsScreen({super.key, required this.controller});

  final PaceController controller;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final items = controller.pendingSplitTransactions;
        final totalOwed = controller.totalOwedToMe;

        return Scaffold(
          backgroundColor: c.background,
          appBar: AppBar(
            title: Text('Splits & IOUs', style: t.headlineSmall),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
              onPressed: () => Navigator.pop(context),
            ),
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
                color: totalOwed > 0.01 ? c.amberMist : c.sageMist,
                borderColor: Colors.transparent,
                padding: const EdgeInsets.all(22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'TOTAL OWED TO YOU',
                      style: t.labelSmall?.copyWith(
                        color: totalOwed > 0.01 ? c.amber : c.sage,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      controller.displayMoney(totalOwed),
                      style: PaceTheme.tabular(
                        t.headlineMedium!.copyWith(
                          fontSize: 30,
                          color: totalOwed > 0.01 ? c.amber : c.ink,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      items.isEmpty
                          ? 'All settled up. Tag an expense Pending or Split to track IOUs.'
                          : '${items.length} open ${items.length == 1 ? 'item' : 'items'} excluded from your safe-to-spend',
                      style: t.bodySmall?.copyWith(fontSize: 12),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              if (items.isEmpty)
                PaceCard(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    children: [
                      Icon(Icons.handshake_outlined, size: 34, color: c.sage),
                      const SizedBox(height: 10),
                      Text(
                        'Zero pending splits',
                        style: t.titleSmall,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Tap Pending inside Add Expense to split a bill with friends.',
                        textAlign: TextAlign.center,
                        style: t.bodySmall,
                      ),
                    ],
                  ),
                )
              else
                ...items.map((tx) {
                  final cat = controller.categoryById(tx.categoryId);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: PaceCard(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              PaceCategoryBadge(
                                category: cat,
                                size: 34,
                                iconSize: 17,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      tx.title,
                                      style: t.bodyLarge?.copyWith(
                                        fontWeight: FontWeight.w600,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    Text(
                                      DateFormat('MMM d, yyyy').format(tx.date),
                                      style: t.bodySmall?.copyWith(fontSize: 11.5),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                controller.displayMoney(tx.amount),
                                style: PaceTheme.tabular(t.titleSmall!),
                              ),
                            ],
                          ),
                          if (tx.splits.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            Divider(height: 1, color: c.divider),
                            const SizedBox(height: 8),
                            ...List.generate(tx.splits.length, (idx) {
                              final split = tx.splits[idx];
                              return InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  controller.settleSplit(tx.id, idx);
                                },
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                    horizontal: 4,
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        split.settled
                                            ? Icons.check_circle_rounded
                                            : Icons.radio_button_unchecked_rounded,
                                        size: 20,
                                        color: split.settled ? c.sage : c.muted,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          split.name,
                                          style: t.bodyMedium?.copyWith(
                                            decoration: split.settled
                                                ? TextDecoration.lineThrough
                                                : null,
                                            color: split.settled ? c.muted : c.ink,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        controller.displayMoney(split.amount),
                                        style: PaceTheme.tabular(
                                          t.bodyMedium!.copyWith(
                                            fontWeight: FontWeight.w600,
                                            color: split.settled ? c.muted : c.ink,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }),
                          ],
                          const SizedBox(height: 10),
                          Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: c.ink,
                                  side: BorderSide(color: c.border),
                                  shape: const StadiumBorder(),
                                  visualDensity: VisualDensity.compact,
                                ),
                                onPressed: () {
                                  final msg = _buildReminderMessage(tx);
                                  Clipboard.setData(ClipboardData(text: msg));
                                  HapticFeedback.selectionClick();
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Reminder copied to clipboard'),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.copy_rounded, size: 15),
                                label: const Text('Copy reminder'),
                              ),
                              TextButton(
                                onPressed: () {
                                  HapticFeedback.mediumImpact();
                                  controller.markTransactionSettled(tx.id);
                                },
                                child: Text(
                                  'Mark settled',
                                  style: TextStyle(
                                    color: c.sage,
                                    fontWeight: FontWeight.w600,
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
            ],
          ),
        );
      },
    );
  }

  String _buildReminderMessage(dynamic tx) {
    final splits = tx.splits as List;
    if (splits.isEmpty) {
      return 'Hey! Quick reminder for ${tx.title} (${controller.formatMoney(tx.amount)}). No rush!';
    }
    final lines = splits
        .where((s) => !s.settled)
        .map((s) => '• ${s.name}: ${controller.formatMoney(s.amount)}')
        .join('\n');
    return 'Hey! Split for ${tx.title} (${controller.formatMoney(tx.amount)}):\n$lines\nNo rush!';
  }
}
