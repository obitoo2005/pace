import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../state/pace_controller.dart';
import '../theme/pace_theme.dart';
import '../widgets/pace_widgets.dart';
import 'should_i_buy_sheet.dart';

class CoolingOffScreen extends StatelessWidget {
  const CoolingOffScreen({super.key, required this.controller});

  final PaceController controller;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final waiting = controller.waitingCoolingOffItems;
        final history = controller.coolingOffItems
            .where((i) => !i.isWaiting)
            .take(12)
            .toList();
        final saved = controller.totalSavedBySkipping;
        final now = controller.now;

        return Scaffold(
          backgroundColor: c.background,
          appBar: AppBar(
            title: Text('Cooling-Off Vault', style: t.headlineSmall),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
              onPressed: () => Navigator.pop(context),
            ),
            actions: [
              IconButton(
                tooltip: 'Test a purchase',
                icon: Icon(Icons.add_rounded, color: c.ink, size: 25),
                onPressed: () =>
                    showShouldIBuySheet(context, controller: controller),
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
                padding: const EdgeInsets.all(22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('SAVED BY SKIPPING', style: t.labelSmall),
                    const SizedBox(height: 6),
                    Text(
                      controller.displayMoney(saved),
                      style: PaceTheme.tabular(
                        t.headlineMedium!.copyWith(fontSize: 32, color: c.ink),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      waiting.isEmpty
                          ? 'Pause impulse buys for 48 hours before deciding.'
                          : '${waiting.length} ${waiting.length == 1 ? 'item' : 'items'} cooling off right now',
                      style: t.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              if (waiting.isEmpty)
                PaceCard(
                  padding: const EdgeInsets.all(26),
                  child: Column(
                    children: [
                      Icon(Icons.hourglass_empty_rounded,
                          size: 34, color: c.sage),
                      const SizedBox(height: 10),
                      Text('Vault is empty', style: t.titleSmall),
                      const SizedBox(height: 6),
                      Text(
                        'Use "Should I buy?" to park temptations behind a 48h countdown.',
                        textAlign: TextAlign.center,
                        style: t.bodySmall,
                      ),
                      const SizedBox(height: 14),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: c.ink,
                          foregroundColor: c.background,
                          shape: const StadiumBorder(),
                        ),
                        onPressed: () => showShouldIBuySheet(
                          context,
                          controller: controller,
                        ),
                        child: const Text('Simulate a purchase'),
                      ),
                    ],
                  ),
                )
              else
                ...waiting.map((item) {
                  final progress = item.progressAt(now);
                  final ready = item.isReady(now);
                  final left = item.expiresAt.difference(now);
                  final countdownText = ready
                      ? 'Ready to decide'
                      : (left.inHours >= 1
                          ? '${left.inHours}h ${left.inMinutes.remainder(60)}m left'
                          : '${math.max(1, left.inMinutes)}m left');

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: PaceCard(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              PaceProgressRing(
                                progress: progress,
                                activeColor: ready ? c.sage : c.amber,
                                trackColor: c.ringTrack,
                                size: 46,
                                strokeWidth: 4.5,
                                child: Icon(
                                  ready
                                      ? Icons.check_rounded
                                      : Icons.hourglass_bottom_rounded,
                                  size: 18,
                                  color: ready ? c.sage : c.amber,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.title,
                                      style: t.titleSmall,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '$countdownText · ${item.hoursOfWork > 0 ? '${item.hoursOfWork.toStringAsFixed(1)}h work' : '48h rule'}',
                                      style: t.bodySmall?.copyWith(
                                        fontSize: 11.5,
                                        color: ready ? c.sage : c.muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                controller.displayMoney(item.amount),
                                style: PaceTheme.tabular(
                                  t.titleMedium!.copyWith(fontWeight: FontWeight.w700),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: FilledButton.tonal(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: c.sageMist,
                                    foregroundColor: c.sage,
                                    shape: const StadiumBorder(),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  onPressed: () {
                                    HapticFeedback.mediumImpact();
                                    controller.skipCoolingOffItem(item.id);
                                  },
                                  child: const Text('Skip & save'),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    side: BorderSide(color: c.border),
                                    foregroundColor: c.ink,
                                    shape: const StadiumBorder(),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  onPressed: () {
                                    HapticFeedback.mediumImpact();
                                    controller.buyCoolingOffItem(item.id);
                                  },
                                  child: const Text('Buy & log'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                }),

              if (history.isNotEmpty) ...[
                const SizedBox(height: 24),
                Text('DECIDED', style: t.labelSmall),
                const SizedBox(height: 10),
                PaceCard(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  child: Column(
                    children: List.generate(history.length, (i) {
                      final h = history[i];
                      return Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 11),
                            child: Row(
                              children: [
                                Icon(
                                  h.isSkipped
                                      ? Icons.savings_outlined
                                      : Icons.shopping_bag_outlined,
                                  size: 18,
                                  color: h.isSkipped ? c.sage : c.muted,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    h.title,
                                    style: t.bodyMedium,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                Text(
                                  h.isSkipped
                                      ? 'Saved ${controller.displayMoney(h.amount)}'
                                      : 'Bought ${controller.displayMoney(h.amount)}',
                                  style: PaceTheme.tabular(
                                    t.bodySmall!.copyWith(
                                      color: h.isSkipped ? c.sage : c.muted,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (i != history.length - 1)
                            Divider(height: 1, color: c.divider),
                        ],
                      );
                    }),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
