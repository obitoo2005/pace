import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/models.dart';
import '../state/pace_controller.dart';
import '../theme/pace_theme.dart';

Future<void> showWrappedSheet(
  BuildContext context, {
  required PaceController controller,
  required WrappedStats stats,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _WrappedSheet(controller: controller, stats: stats),
  );
}

class _WrappedSheet extends StatefulWidget {
  const _WrappedSheet({required this.controller, required this.stats});

  final PaceController controller;
  final WrappedStats stats;

  @override
  State<_WrappedSheet> createState() => _WrappedSheetState();
}

class _WrappedSheetState extends State<_WrappedSheet> {
  final GlobalKey _cardKey = GlobalKey();
  bool _exporting = false;

  Future<void> _sharePng() async {
    setState(() => _exporting = true);
    try {
      final boundary =
          _cardKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return;
      final image = await boundary.toImage(pixelRatio: 3.0);
      final bytes = await image
          .toByteData(format: ui.ImageByteFormat.png)
          .whenComplete(image.dispose);
      if (bytes == null) return;
      final dir = await getTemporaryDirectory();
      final slug = widget.stats.periodLabel.toLowerCase().replaceAll(
        RegExp(r'[^a-z0-9]+'),
        '_',
      );
      final file = File('${dir.path}/pace_$slug.png');
      await file.writeAsBytes(bytes.buffer.asUint8List());
      HapticFeedback.mediumImpact();
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          text: 'My ${widget.stats.periodLabel} on Pace',
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Could not export card: $e')));
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    final s = widget.stats;
    final ctrl = widget.controller;
    final underBudget = s.totalSaved >= -0.004;

    return Container(
      decoration: BoxDecoration(
        color: c.background,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(
        22,
        12,
        22,
        MediaQuery.paddingOf(context).bottom + 22,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: c.divider,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 18),

            // Renderable minimalist Scandinavian recap card
            RepaintBoundary(
              key: _cardKey,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(26),
                decoration: BoxDecoration(
                  color: c.surface,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: c.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: c.ink,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'PACE RECAP',
                          style: t.labelSmall?.copyWith(letterSpacing: 1.2),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            s.periodLabel.toUpperCase(),
                            textAlign: TextAlign.end,
                            style: t.labelSmall,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    Text(
                      underBudget ? 'You stayed on pace' : 'Month snapshot',
                      style: t.bodyMedium?.copyWith(color: c.muted),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      underBudget
                          ? '${ctrl.displayMoney(s.totalSaved)} saved'
                          : '${ctrl.displayMoney(s.totalSaved.abs())} over',
                      style: PaceTheme.tabular(
                        t.displayLarge!.copyWith(
                          fontSize: 38,
                          color: underBudget ? c.ink : c.danger,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${ctrl.displayMoney(s.totalSpent)} spent across ${s.entryCount} entries',
                      style: t.bodySmall,
                    ),
                    const SizedBox(height: 22),

                    Row(
                      children: [
                        Expanded(
                          child: _StatBox(
                            label: 'NO-SPEND DAYS',
                            value: '${s.noSpendDays}',
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _StatBox(
                            label: 'BEST STREAK',
                            value: '${s.longestNoSpendStreak}d',
                          ),
                        ),
                      ],
                    ),
                    if (s.topMerchant != null) ...[
                      const SizedBox(height: 10),
                      _StatBox(
                        label: 'TOP SPOT',
                        value:
                            '${s.topMerchant} · ${ctrl.displayMoney(s.topMerchantTotal)}',
                      ),
                    ],
                    if (s.biggestExpense != null) ...[
                      const SizedBox(height: 10),
                      _StatBox(
                        label: 'BIGGEST SPLURGE',
                        value:
                            '${s.biggestExpense!.title} · ${ctrl.displayMoney(s.biggestExpense!.amount)}',
                      ),
                    ],
                    if (s.topCategories.isNotEmpty) ...[
                      const SizedBox(height: 18),
                      Row(
                        children: s.topCategories.asMap().entries.map((
                          indexed,
                        ) {
                          final entry = indexed.value;
                          final shade = [
                            c.ink,
                            c.muted,
                            c.mutedSoft,
                            c.ringTrack,
                          ][indexed.key % 4];
                          final share = s.totalSpent > 0
                              ? (entry.value / s.totalSpent).clamp(0.08, 1.0)
                              : 0.25;
                          return Expanded(
                            flex: (share * 100).round(),
                            child: Container(
                              height: 8,
                              margin: const EdgeInsets.only(right: 4),
                              decoration: BoxDecoration(
                                color: shade,
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 12,
                        runSpacing: 6,
                        children: s.topCategories.asMap().entries.map((
                          indexed,
                        ) {
                          final entry = indexed.value;
                          final shade = [
                            c.ink,
                            c.muted,
                            c.mutedSoft,
                            c.ringTrack,
                          ][indexed.key % 4];
                          return Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 7,
                                height: 7,
                                decoration: BoxDecoration(
                                  color: shade,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                '${entry.key.name} ${ctrl.displayMoney(entry.value)}',
                                style: t.bodySmall?.copyWith(fontSize: 11),
                              ),
                            ],
                          );
                        }).toList(),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: c.ink,
                  foregroundColor: c.isDark ? c.background : Colors.white,
                  shape: const StadiumBorder(),
                ),
                onPressed: _exporting ? null : _sharePng,
                icon: _exporting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.ios_share_rounded, size: 18),
                label: Text(_exporting ? 'Rendering...' : 'Share recap PNG'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  const _StatBox({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: c.surfaceSubtle,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: t.labelSmall?.copyWith(fontSize: 10)),
          const SizedBox(height: 3),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: PaceTheme.tabular(t.titleSmall!),
          ),
        ],
      ),
    );
  }
}
