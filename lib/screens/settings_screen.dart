import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/models.dart';
import '../state/pace_controller.dart';
import '../theme/pace_theme.dart';
import '../widgets/pace_widgets.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.controller});

  final PaceController controller;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    final settings = controller.settings;

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final s = controller.settings;
        return Scaffold(
          backgroundColor: c.background,
          appBar: AppBar(
            title: Text('Settings', style: t.headlineSmall),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
              onPressed: () => Navigator.pop(context),
            ),
          ),
          body: ListView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 48),
            children: [
              Text('PREFERENCES', style: t.labelSmall),
              const SizedBox(height: 10),
              PaceCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    _SettingsRow(
                      icon: Icons.attach_money_rounded,
                      title: 'Currency',
                      trailing: '${s.currency.symbol} · ${s.currency.code}',
                      onTap: () => _pickCurrency(context),
                    ),
                    Divider(height: 1, indent: 56, color: c.divider),
                    _SettingsRow(
                      icon: Icons.track_changes_rounded,
                      title: 'Monthly budget cap',
                      trailing: s.monthlyBudgetOverride != null
                          ? controller.formatMoney(s.monthlyBudgetOverride!)
                          : 'Auto (${controller.formatMoney(controller.categoryBudgetSum)})',
                      onTap: () => _editBudgetCap(context),
                    ),
                    Divider(height: 1, indent: 56, color: c.divider),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
                      child: Row(
                        children: [
                          Icon(Icons.palette_outlined, size: 20, color: c.muted),
                          const SizedBox(width: 16),
                          Expanded(child: Text('Theme', style: t.bodyLarge)),
                          PaceSegmentedToggle(
                            options: const ['Auto', 'Light', 'Dark'],
                            compact: true,
                            selectedIndex: s.themeMode == ThemeMode.system
                                ? 0
                                : (s.themeMode == ThemeMode.light ? 1 : 2),
                            onChanged: (idx) {
                              final nextMode = idx == 0
                                  ? ThemeMode.system
                                  : (idx == 1
                                      ? ThemeMode.light
                                      : ThemeMode.dark);
                              controller.updateSettings(
                                settings.copyWith(themeMode: nextMode),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 26),

              Text('DATA & BACKUP', style: t.labelSmall),
              const SizedBox(height: 10),
              PaceCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    _SettingsRow(
                      icon: Icons.ios_share_rounded,
                      title: 'Export CSV',
                      trailing: 'Share',
                      onTap: () => _shareExport(context, asJson: false),
                    ),
                    Divider(height: 1, indent: 56, color: c.divider),
                    _SettingsRow(
                      icon: Icons.data_object_rounded,
                      title: 'Backup JSON',
                      trailing: 'Share',
                      onTap: () => _shareExport(context, asJson: true),
                    ),
                    Divider(height: 1, indent: 56, color: c.divider),
                    _SettingsRow(
                      icon: Icons.auto_awesome_outlined,
                      title: 'Load sample data',
                      trailing: '',
                      onTap: () => _confirmSampleData(context),
                    ),
                    Divider(height: 1, indent: 56, color: c.divider),
                    _SettingsRow(
                      icon: Icons.delete_outline_rounded,
                      title: 'Clear all transactions',
                      trailing: '',
                      isDanger: true,
                      onTap: () => _confirmClear(context),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 36),

              Center(
                child: Column(
                  children: [
                    Text(
                      'Pace · v1.0.0',
                      style: t.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '100% offline · Your data stays on your device',
                      style: t.bodySmall?.copyWith(fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _pickCurrency(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: c.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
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
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text('Currency', style: t.headlineSmall),
            ),
            const SizedBox(height: 10),
            ...CurrencyOption.all.map((opt) {
              final active = opt.code == controller.settings.currencyCode;
              return ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                title: Text(opt.label, style: t.bodyLarge),
                subtitle: Text(opt.code, style: t.bodySmall),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      opt.symbol,
                      style: PaceTheme.tabular(t.titleMedium!),
                    ),
                    if (active) ...[
                      const SizedBox(width: 8),
                      Icon(Icons.check_rounded, size: 19, color: c.sage),
                    ],
                  ],
                ),
                onTap: () {
                  HapticFeedback.selectionClick();
                  controller.updateSettings(
                    controller.settings.copyWith(currencyCode: opt.code),
                  );
                  Navigator.pop(ctx);
                },
              );
            }),
          ],
        ),
      ),
    );
  }

  void _editBudgetCap(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    final existing = controller.settings.monthlyBudgetOverride;
    final ctrl = TextEditingController(
      text: existing != null ? existing.toStringAsFixed(0) : '',
    );
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: c.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text('Monthly budget cap', style: t.headlineSmall),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Leave empty to automatically use the sum of your category limits (${controller.formatMoney(controller.categoryBudgetSum)}).',
              style: t.bodySmall,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: ctrl,
              autofocus: true,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              style: PaceTheme.tabular(t.bodyLarge!),
              decoration: InputDecoration(
                hintText: 'Auto',
                prefixText: '${controller.currency.symbol} ',
                filled: true,
                fillColor: c.surfaceSubtle,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              controller.updateSettings(
                controller.settings.copyWith(clearBudgetOverride: true),
              );
              Navigator.pop(ctx);
            },
            child: Text('Use Auto', style: TextStyle(color: c.muted)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: c.ink,
              foregroundColor: c.background,
              shape: const StadiumBorder(),
            ),
            onPressed: () {
              final raw = ctrl.text.trim();
              final val = double.tryParse(raw);
              if (raw.isEmpty || val == null || val <= 0) {
                controller.updateSettings(
                  controller.settings.copyWith(clearBudgetOverride: true),
                );
              } else {
                controller.updateSettings(
                  controller.settings.copyWith(monthlyBudgetOverride: val),
                );
              }
              Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _shareExport(BuildContext context,
      {required bool asJson}) async {
    try {
      final dir = await getTemporaryDirectory();
      final ext = asJson ? 'json' : 'csv';
      final content = asJson ? controller.exportJson() : controller.exportCsv();
      final file = File('${dir.path}/pace_backup.$ext');
      await file.writeAsString(content);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          subject: 'Pace Budget Export ($ext)',
        ),
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export failed: $e')),
        );
      }
    }
  }

  void _confirmSampleData(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: c.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text('Load sample data?', style: t.headlineSmall),
        content: Text(
          'Replaces current data with clean sample categories and December-style spending so you can explore Pace.',
          style: t.bodyMedium?.copyWith(color: c.muted),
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
              await controller.loadSampleData();
              if (ctx.mounted) Navigator.pop(ctx);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Sample data loaded')),
                );
              }
            },
            child: const Text('Load'),
          ),
        ],
      ),
    );
  }

  void _confirmClear(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: c.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text('Clear all transactions?', style: t.headlineSmall),
        content: Text(
          'This removes every logged expense and income entry. Your categories stay intact.',
          style: t.bodyMedium?.copyWith(color: c.muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel', style: TextStyle(color: c.muted)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: c.danger,
              foregroundColor: Colors.white,
              shape: const StadiumBorder(),
            ),
            onPressed: () async {
              await controller.clearAllData();
              if (ctx.mounted) Navigator.pop(ctx);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('All transactions cleared')),
                );
              }
            },
            child: const Text('Clear'),
          ),
        ],
      ),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.icon,
    required this.title,
    required this.trailing,
    required this.onTap,
    this.isDanger = false,
  });

  final IconData icon;
  final String title;
  final String trailing;
  final VoidCallback onTap;
  final bool isDanger;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        child: Row(
          children: [
            Icon(
              icon,
              size: 20,
              color: isDanger ? c.danger : c.muted,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                title,
                style: t.bodyLarge?.copyWith(
                  color: isDanger ? c.danger : c.ink,
                ),
              ),
            ),
            if (trailing.isNotEmpty) ...[
              Text(trailing, style: t.bodySmall),
              const SizedBox(width: 4),
            ],
            Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: c.muted.withValues(alpha: 0.6),
            ),
          ],
        ),
      ),
    );
  }
}
