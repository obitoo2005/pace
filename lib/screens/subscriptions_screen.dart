import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../state/pace_controller.dart';
import '../theme/pace_theme.dart';
import '../widgets/pace_widgets.dart';
import 'recurring_screen.dart';

class SubscriptionsScreen extends StatelessWidget {
  const SubscriptionsScreen({super.key, required this.controller});

  final PaceController controller;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final subs = controller.subscriptionRadar;
        final yearlyBleed = controller.subscriptionYearlyBleed;
        final monthlyTotal = yearlyBleed / 12.0;
        final hikes = subs.where((s) => s.priceHikeDelta > 0.05).length;
        final zombies = subs.where((s) => s.isZombie).length;

        return Scaffold(
          backgroundColor: c.background,
          appBar: AppBar(
            title: Text('Subscription Radar', style: t.headlineSmall),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
              onPressed: () => Navigator.pop(context),
            ),
            actions: [
              IconButton(
                tooltip: 'Manage recurring rules',
                icon: Icon(Icons.tune_rounded, color: c.muted, size: 22),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => RecurringScreen(controller: controller),
                  ),
                ),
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
                color: (hikes > 0 || zombies > 0) ? c.amberMist : c.sageMist,
                borderColor: Colors.transparent,
                padding: const EdgeInsets.all(22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('ESTIMATED YEARLY BLEED', style: t.labelSmall),
                    const SizedBox(height: 6),
                    Text(
                      '${controller.displayMoney(yearlyBleed)} / yr',
                      style: PaceTheme.tabular(
                        t.headlineMedium!.copyWith(fontSize: 30, color: c.ink),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subs.isEmpty
                          ? 'No recurring charges detected yet.'
                          : '${controller.displayMoney(monthlyTotal)}/mo across ${subs.length} ${subs.length == 1 ? 'service' : 'services'}${hikes > 0 ? ' · $hikes price hike${hikes == 1 ? '' : 's'}' : ''}${zombies > 0 ? ' · $zombies stale' : ''}',
                      style: t.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              if (subs.isEmpty)
                PaceCard(
                  padding: const EdgeInsets.all(26),
                  child: Column(
                    children: [
                      Icon(Icons.radar_rounded, size: 36, color: c.sage),
                      const SizedBox(height: 10),
                      Text('All clear', style: t.titleSmall),
                      const SizedBox(height: 6),
                      Text(
                        'Pace scans your recurring rules and past payments offline to catch repeating charges and price hikes.',
                        textAlign: TextAlign.center,
                        style: t.bodySmall,
                      ),
                    ],
                  ),
                )
              else
                ...subs.map((sub) {
                  final cat = controller.categoryById(sub.categoryId);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: PaceCard(
                      padding: const EdgeInsets.all(16),
                      borderColor: sub.priceHikeDelta > 0.05
                          ? c.danger.withValues(alpha: 0.35)
                          : (sub.isZombie
                              ? c.amber.withValues(alpha: 0.35)
                              : null),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              PaceCategoryBadge(
                                category: cat,
                                size: 36,
                                iconSize: 18,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      sub.title,
                                      style: t.titleSmall,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Next ${DateFormat('MMM d').format(sub.nextRenewal)} · ${sub.source == 'rule' ? 'Tracked rule' : 'Auto-detected'}',
                                      style: t.bodySmall?.copyWith(fontSize: 11.5),
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    '${controller.displayMoney(sub.monthlyCost)}/mo',
                                    style: PaceTheme.tabular(
                                      t.titleSmall!.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '${controller.displayMoney(sub.yearlyCost)}/yr',
                                    style: PaceTheme.tabular(
                                      t.bodySmall!.copyWith(fontSize: 11),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          if (sub.priceHikeDelta > 0.05 ||
                              sub.isZombie ||
                              sub.source == 'detected') ...[
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                if (sub.priceHikeDelta > 0.05)
                                  _StatusPill(
                                    label:
                                        'Price hike +${controller.displayMoney(sub.priceHikeDelta)}',
                                    bg: c.dangerMist,
                                    fg: c.danger,
                                  ),
                                if (sub.isZombie)
                                  _StatusPill(
                                    label: 'Zombie? ${sub.daysSinceLast}d ago',
                                    bg: c.amberMist,
                                    fg: c.amber,
                                  ),
                                if (sub.source == 'detected')
                                  GestureDetector(
                                    onTap: () async {
                                      HapticFeedback.mediumImpact();
                                      await controller.saveRecurringRule(
                                        RecurringRule(
                                          id: 'rec_sub_${DateTime.now().microsecondsSinceEpoch}',
                                          title: sub.title,
                                          amount: sub.monthlyCost,
                                          isIncome: false,
                                          categoryId: sub.categoryId,
                                          dayOfMonth:
                                              sub.nextRenewal.day.clamp(1, 28),
                                        ),
                                      );
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              'Added "${sub.title}" to recurring bills',
                                            ),
                                          ),
                                        );
                                      }
                                    },
                                    child: _StatusPill(
                                      label: '+ Track as bill',
                                      bg: c.sageMist,
                                      fg: c.sage,
                                    ),
                                  ),
                              ],
                            ),
                          ],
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
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.label,
    required this.bg,
    required this.fg,
  });

  final String label;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: PaceTheme.fontFamily,
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }
}
