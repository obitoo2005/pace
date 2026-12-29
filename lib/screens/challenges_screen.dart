import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../services/pace_haptics.dart';
import '../state/pace_controller.dart';
import '../theme/pace_theme.dart';
import '../widgets/pace_widgets.dart';

class ChallengesScreen extends StatelessWidget {
  const ChallengesScreen({super.key, required this.controller});

  final PaceController controller;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final active = controller.activeChallenges;
        final done = controller.challenges.where((x) => x.completed).toList();
        final totalSaved = controller.totalChallengesSaved;
        final now = controller.now;

        return Scaffold(
          backgroundColor: c.background,
          appBar: AppBar(
            title: Text('No-Buy Arena', style: t.headlineSmall),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
              onPressed: () => Navigator.pop(context),
            ),
            actions: [
              IconButton(
                tooltip: 'New challenge',
                icon: Icon(Icons.add_rounded, color: c.ink, size: 25),
                onPressed: () => _openCreator(context),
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
              // Ultra-clean editorial hero header (no nested clutter)
              Text('SAVED BY PLEDGES', style: t.labelSmall),
              const SizedBox(height: 6),
              Text(
                controller.displayMoney(totalSaved),
                style: PaceTheme.tabular(
                  t.displayLarge!.copyWith(fontSize: 38, color: c.ink),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                active.isEmpty
                    ? 'Start a calm 7, 14, or 30-day no-buy pledge.'
                    : '${active.length} active ${active.length == 1 ? 'challenge' : 'challenges'} running',
                style: t.bodySmall,
              ),
              const SizedBox(height: 22),
              Divider(height: 1, color: c.divider),
              const SizedBox(height: 20),

              if (active.isEmpty) ...[
                Text('QUICK START', style: t.labelSmall),
                const SizedBox(height: 12),
                ...[
                  ('No takeout', 7, 18.0),
                  ('Zero impulse buys', 14, 15.0),
                  ('Brew coffee at home', 30, 5.5),
                ].map((tpl) => Column(
                      children: [
                        ListTile(
                          contentPadding:
                              const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
                          title: Text(tpl.$1, style: t.titleSmall),
                          subtitle: Text(
                            '${tpl.$2} days · est. ${controller.displayMoney(tpl.$3)}/day',
                            style: t.bodySmall?.copyWith(fontSize: 12),
                          ),
                          trailing: TextButton(
                            onPressed: () {
                              PaceHaptics.saveConfirm();
                              controller.saveChallenge(
                                NoBuyChallenge(
                                  id: 'ch_${DateTime.now().microsecondsSinceEpoch}',
                                  title: tpl.$1,
                                  targetDays: tpl.$2,
                                  dailySavingsEstimate: tpl.$3,
                                  startedAt: controller.now,
                                ),
                              );
                            },
                            child: Text('Start',
                                style: TextStyle(
                                    color: c.sage, fontWeight: FontWeight.w700)),
                          ),
                        ),
                        Divider(height: 1, color: c.divider),
                      ],
                    )),
              ] else ...[
                ...active.map((ch) {
                  final elapsed = ch.daysElapsed(now);
                  final cleanDays = (elapsed - ch.slips).clamp(0, ch.targetDays);
                  final capsules = math.min(ch.targetDays, 14);
                  final filledCapsules = ch.targetDays > 0
                      ? ((cleanDays / ch.targetDays) * capsules).round()
                      : 0;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${ch.title} · Day $elapsed of ${ch.targetDays}',
                                style: t.titleMedium?.copyWith(fontSize: 16),
                              ),
                            ),
                            Text(
                              controller.displayMoney(ch.savedSoFar(now)),
                              style: PaceTheme.tabular(
                                t.titleSmall!.copyWith(
                                  color: c.sage,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        // Sleek horizontal capsule strip matching the redesigned Pulse screen
                        Row(
                          children: List.generate(capsules, (i) {
                            final lit = i < filledCapsules;
                            return Expanded(
                              child: Container(
                                height: 7,
                                margin: EdgeInsets.only(
                                  right: i == capsules - 1 ? 0 : 4,
                                ),
                                decoration: BoxDecoration(
                                  color: lit ? c.sage : c.ringTrack,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                            );
                          }),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                ch.slips == 0
                                    ? 'Clean streak · ${controller.displayMoney(ch.dailySavingsEstimate)}/day'
                                    : '${ch.slips} ${ch.slips == 1 ? 'slip' : 'slips'} logged',
                                style: t.bodySmall?.copyWith(fontSize: 12),
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                PaceHaptics.dialTick();
                                controller.logChallengeSlip(ch.id);
                              },
                              child: Text('Slip',
                                  style: TextStyle(color: c.amber)),
                            ),
                            TextButton(
                              onPressed: () =>
                                  controller.completeChallenge(ch.id),
                              child: Text('Done',
                                  style: TextStyle(
                                      color: c.sage,
                                      fontWeight: FontWeight.w700)),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              icon: Icon(Icons.close_rounded,
                                  size: 16, color: c.muted),
                              onPressed: () =>
                                  controller.deleteChallenge(ch.id),
                            ),
                          ],
                        ),
                        Divider(height: 1, color: c.divider),
                      ],
                    ),
                  );
                }),
              ],

              if (done.isNotEmpty) ...[
                const SizedBox(height: 20),
                Text('COMPLETED', style: t.labelSmall),
                const SizedBox(height: 8),
                ...done.map((ch) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Row(
                        children: [
                          Icon(Icons.check_circle_outline_rounded,
                              size: 18, color: c.sage),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(ch.title, style: t.bodyMedium),
                          ),
                          Text(
                            controller.displayMoney(ch.savedSoFar(now)),
                            style: PaceTheme.tabular(
                              t.bodySmall!.copyWith(
                                  color: c.sage, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    )),
              ],
            ],
          ),
        );
      },
    );
  }

  void _openCreator(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    final titleCtrl = TextEditingController();
    final saveCtrl = TextEditingController(text: '15');
    var days = 7;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
          child: Container(
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(28)),
            ),
            padding: EdgeInsets.fromLTRB(
              24,
              18,
              24,
              MediaQuery.paddingOf(ctx).bottom + 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('New pledge', style: t.headlineSmall),
                const SizedBox(height: 14),
                TextField(
                  controller: titleCtrl,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: 'Challenge title',
                    hintText: 'e.g. No takeout',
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
                  controller: saveCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: 'Est. daily savings (${controller.currency.symbol})',
                    filled: true,
                    fillColor: c.surfaceSubtle,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                PaceSegmentedToggle(
                  options: const ['7 days', '14 days', '30 days'],
                  selectedIndex: days == 7 ? 0 : (days == 14 ? 1 : 2),
                  onChanged: (idx) {
                    PaceHaptics.dialTick();
                    setSheetState(
                      () => days = idx == 0 ? 7 : (idx == 1 ? 14 : 30),
                    );
                  },
                ),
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
                      final title = titleCtrl.text.trim();
                      final est = double.tryParse(saveCtrl.text.trim()) ?? 0;
                      if (title.isEmpty) return;
                      PaceHaptics.saveConfirm();
                      await controller.saveChallenge(
                        NoBuyChallenge(
                          id: 'ch_${DateTime.now().microsecondsSinceEpoch}',
                          title: title,
                          targetDays: days,
                          dailySavingsEstimate: est,
                          startedAt: controller.now,
                        ),
                      );
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                    child: const Text('Start challenge'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
