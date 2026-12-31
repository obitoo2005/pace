import 'dart:io';
import 'dart:math' as math;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:local_auth/local_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../data/pace_database.dart';
import '../models/models.dart';
import '../services/pace_platform.dart';
import '../state/pace_controller.dart';
import '../theme/pace_theme.dart';
import '../widgets/pace_widgets.dart';
import 'app_icon_screen.dart';
import 'auto_budget_sheet.dart';
import 'auto_capture_screen.dart';
import 'challenges_screen.dart';
import 'coach_screen.dart';
import 'cooling_off_screen.dart';
import 'goals_screen.dart';
import 'lan_sync_screen.dart';
import 'nfc_logger_screen.dart';
import 'personal_cpi_screen.dart';
import 'places_screen.dart';
import 'receipt_split_sheet.dart';
import 'recurring_screen.dart';
import 'smart_rules_screen.dart';
import 'splits_screen.dart';
import 'subscriptions_screen.dart';
import 'wallets_screen.dart';
import 'wear_companion_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.controller});

  final PaceController controller;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final s = controller.settings;
        final supportsDynamic =
            controller.androidSdkInt >= 31 &&
            controller.dynamicAccentColor != null;

        return Scaffold(
          backgroundColor: c.background,
          appBar: AppBar(
            centerTitle: true,
            title: Text(
              'Profile',
              style: t.titleMedium?.copyWith(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            leading: IconButton(
              tooltip: 'Back',
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
              onPressed: () => Navigator.pop(context),
            ),
          ),
          body: ListView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              PaceSpacing.screenH,
              6,
              PaceSpacing.screenH,
              math.max(48.0, MediaQuery.paddingOf(context).bottom + 24.0),
            ),
            children: [
              // ── Centered monogram avatar · ledger name · subtitle
              _ProfileHeader(
                name: controller.activeProfile.name,
                subtitle:
                    '${controller.activeProfile.name} ledger · ${s.currency.code} · ${controller.transactions.length} entries',
                onTap: () => _openProfileSheet(context),
              ),
              const SizedBox(height: 26),

              Text('BUDGET', style: t.labelSmall),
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
                          ? controller.displayMoney(s.monthlyBudgetOverride!)
                          : 'Auto (${controller.displayMoney(controller.categoryBudgetSum)})',
                      onTap: () => _editBudgetCap(context),
                    ),
                    Divider(height: 1, indent: 56, color: c.divider),
                    _SettingsRow(
                      icon: Icons.calendar_today_outlined,
                      title: 'Budget reset day',
                      trailing: s.monthStartDay == 1
                          ? '1st (calendar)'
                          : 'Day ${s.monthStartDay}',
                      onTap: () => _pickResetDay(context),
                    ),
                    Divider(height: 1, indent: 56, color: c.divider),
                    _SettingsRow(
                      icon: Icons.autorenew_rounded,
                      title: 'Recurring bills',
                      trailing: controller.recurringRules.isEmpty
                          ? 'None'
                          : '${controller.recurringRules.length}',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              RecurringScreen(controller: controller),
                        ),
                      ),
                    ),
                    Divider(height: 1, indent: 56, color: c.divider),
                    _SettingsRow(
                      icon: Icons.savings_outlined,
                      title: 'Savings goals',
                      trailing: controller.savingsGoals.isEmpty
                          ? 'None'
                          : '${controller.savingsGoals.length}',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => GoalsScreen(controller: controller),
                        ),
                      ),
                    ),
                    Divider(height: 1, indent: 56, color: c.divider),
                    _SettingsRow(
                      icon: Icons.account_balance_wallet_outlined,
                      title: 'Wallets',
                      trailing: controller.wallets.isEmpty
                          ? 'None'
                          : '${controller.wallets.length}',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => WalletsScreen(controller: controller),
                        ),
                      ),
                    ),
                    Divider(height: 1, indent: 56, color: c.divider),
                    _SettingsRow(
                      icon: Icons.radar_rounded,
                      title: 'Subscription radar',
                      trailing: controller.subscriptionRadar.isEmpty
                          ? 'None'
                          : '${controller.subscriptionRadar.length}',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              SubscriptionsScreen(controller: controller),
                        ),
                      ),
                    ),
                    Divider(height: 1, indent: 56, color: c.divider),
                    _SettingsRow(
                      icon: Icons.hourglass_bottom_rounded,
                      title: 'Cooling-Off Vault',
                      trailing: controller.waitingCoolingOffItems.isEmpty
                          ? (controller.totalSavedBySkipping > 0
                                ? '${controller.displayMoney(controller.totalSavedBySkipping)} saved'
                                : 'Empty')
                          : '${controller.waitingCoolingOffItems.length} paused',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              CoolingOffScreen(controller: controller),
                        ),
                      ),
                    ),
                    Divider(height: 1, indent: 56, color: c.divider),
                    _SettingsRow(
                      icon: Icons.auto_fix_high_rounded,
                      title: 'Smart auto-rules',
                      trailing: controller.smartRules.isEmpty
                          ? 'None'
                          : '${controller.smartRules.length}',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              SmartRulesScreen(controller: controller),
                        ),
                      ),
                    ),
                    Divider(height: 1, indent: 56, color: c.divider),
                    _SettingsRow(
                      icon: Icons.handshake_outlined,
                      title: 'Splits & IOUs',
                      trailing: controller.totalOwedToMe > 0.01
                          ? controller.displayMoney(controller.totalOwedToMe)
                          : 'Settled',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => SplitsScreen(controller: controller),
                        ),
                      ),
                    ),
                    Divider(height: 1, indent: 56, color: c.divider),
                    _SettingsRow(
                      icon: Icons.notifications_active_outlined,
                      title: 'Auto-capture payments',
                      trailing: s.autoCaptureEnabled ? 'On' : 'Off',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              AutoCaptureScreen(controller: controller),
                        ),
                      ),
                    ),
                    Divider(height: 1, indent: 56, color: c.divider),
                    _SettingsRow(
                      icon: Icons.bolt_rounded,
                      title: 'No-Buy challenges',
                      trailing: controller.activeChallenges.isEmpty
                          ? 'None'
                          : '${controller.activeChallenges.length} active',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              ChallengesScreen(controller: controller),
                        ),
                      ),
                    ),
                    Divider(height: 1, indent: 56, color: c.divider),
                    _SettingsRow(
                      icon: Icons.show_chart_rounded,
                      title: 'Personal CPI',
                      trailing: controller.personalCpi.isEmpty
                          ? '—'
                          : '${controller.averagePersonalInflationPct >= 0 ? '+' : ''}${controller.averagePersonalInflationPct.toStringAsFixed(0)}%',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              PersonalCpiScreen(controller: controller),
                        ),
                      ),
                    ),
                    Divider(height: 1, indent: 56, color: c.divider),
                    _SettingsRow(
                      icon: Icons.auto_fix_high_outlined,
                      title: 'Zero-Decision Auto-Budget',
                      trailing: '90d tune',
                      onTap: () =>
                          showAutoBudgetSheet(context, controller: controller),
                    ),
                    Divider(height: 1, indent: 56, color: c.divider),
                    _SettingsRow(
                      icon: Icons.receipt_long_outlined,
                      title: 'Receipt line-item splitter',
                      trailing: 'Split',
                      onTap: () => showReceiptSplitSheet(
                        context,
                        controller: controller,
                      ),
                    ),
                    Divider(height: 1, indent: 56, color: c.divider),
                    _SettingsRow(
                      icon: Icons.location_on_outlined,
                      title: 'Smart places (offline)',
                      trailing: s.geofenceEnabled ? 'On' : 'Off',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => PlacesScreen(controller: controller),
                        ),
                      ),
                    ),
                    Divider(height: 1, indent: 56, color: c.divider),
                    _SettingsRow(
                      icon: Icons.person_outline_rounded,
                      title: 'Household ledger',
                      trailing: controller.activeProfile.name,
                      onTap: () => _openProfileSheet(context),
                    ),
                    Divider(height: 1, indent: 56, color: c.divider),
                    _SettingsRow(
                      icon: Icons.flight_takeoff_rounded,
                      title: 'Travel mode',
                      trailing: s.travelModeEnabled
                          ? '${s.travelCurrencyCode} · ${s.travelExchangeRate.toStringAsFixed(2)}'
                          : 'Off',
                      onTap: () => _editTravelMode(context),
                    ),
                    Divider(height: 1, indent: 56, color: c.divider),
                    _SettingsToggleRow(
                      icon: Icons.trending_flat_rounded,
                      title: 'Roll over unused balance',
                      subtitle: 'Carries positive leftover into next cycle',
                      value: s.rolloverEnabled,
                      onChanged: (v) => controller.updateSettings(
                        s.copyWith(rolloverEnabled: v),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 26),

              Text('LOOK & SECURITY', style: t.labelSmall),
              const SizedBox(height: 10),
              PaceCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.palette_outlined,
                                size: 20,
                                color: c.muted,
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Text('Theme', style: t.bodyLarge),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Padding(
                            padding: const EdgeInsets.only(left: 36),
                            child: PaceSegmentedToggle(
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
                                  s.copyWith(themeMode: nextMode),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                    Divider(height: 1, indent: 56, color: c.divider),
                    _SettingsRow(
                      icon: Icons.apps_rounded,
                      title: 'App icon',
                      trailing: AppIconChoice.byId(s.activeIconId).label,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => AppIconScreen(controller: controller),
                        ),
                      ),
                    ),
                    Divider(height: 1, indent: 56, color: c.divider),
                    _SettingsToggleRow(
                      icon: Icons.vibration_rounded,
                      title: 'Dial haptics',
                      subtitle: 'Crisp hardware detents on scrubbers',
                      value: s.dialHapticsEnabled,
                      onChanged: (v) => controller.updateSettings(
                        s.copyWith(dialHapticsEnabled: v),
                      ),
                    ),
                    Divider(height: 1, indent: 56, color: c.divider),
                    _SettingsToggleRow(
                      icon: Icons.volume_up_outlined,
                      title: 'Mechanical sound ticks',
                      subtitle: 'Subtle clicks when dialing or saving',
                      value: s.soundTicksEnabled,
                      onChanged: (v) => controller.updateSettings(
                        s.copyWith(soundTicksEnabled: v),
                      ),
                    ),
                    Divider(height: 1, indent: 56, color: c.divider),
                    _SettingsToggleRow(
                      icon: Icons.color_lens_outlined,
                      title: 'Wallpaper colors',
                      subtitle: supportsDynamic
                          ? 'Android 12+ Material You accent'
                          : 'Available on Android 12+',
                      value: s.dynamicColorEnabled,
                      onChanged: (v) => controller.updateSettings(
                        s.copyWith(dynamicColorEnabled: v),
                      ),
                    ),
                    Divider(height: 1, indent: 56, color: c.divider),
                    _SettingsToggleRow(
                      icon: Icons.fingerprint_rounded,
                      title: 'App lock',
                      subtitle: 'Require biometrics or device PIN',
                      value: s.biometricLockEnabled,
                      onChanged: (v) => _toggleBiometricLock(context, v),
                    ),
                    Divider(height: 1, indent: 56, color: c.divider),
                    _SettingsToggleRow(
                      icon: Icons.visibility_off_outlined,
                      title: 'Shake to hide amounts',
                      subtitle: 'Instantly masks figures in public',
                      value: s.shakeToBlurEnabled,
                      onChanged: (v) => controller.updateSettings(
                        s.copyWith(shakeToBlurEnabled: v),
                      ),
                    ),
                    Divider(height: 1, indent: 56, color: c.divider),
                    _SettingsRow(
                      icon: Icons.auto_awesome_outlined,
                      title: 'Smart Coach',
                      trailing: s.smartCoachEnabled
                          ? (controller.coachTips.isEmpty
                                ? 'On'
                                : '${controller.coachTips.length} tips')
                          : 'Off',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => CoachScreen(controller: controller),
                        ),
                      ),
                    ),
                    Divider(height: 1, indent: 56, color: c.divider),
                    _SettingsToggleRow(
                      icon: Icons.notifications_none_rounded,
                      title: 'Budget alerts',
                      subtitle: 'Nudge at 85% and 100% of a category limit',
                      value: s.paceAlertsEnabled,
                      onChanged: (v) => _togglePaceAlerts(context, v),
                    ),
                    Divider(height: 1, indent: 56, color: c.divider),
                    _SettingsToggleRow(
                      icon: Icons.schedule_rounded,
                      title: 'Daily reminder',
                      subtitle: s.dailyReminderEnabled
                          ? 'Every day at ${_formatTime(s.dailyReminderHour, s.dailyReminderMinute)}'
                          : 'Calm evening log nudge',
                      value: s.dailyReminderEnabled,
                      onChanged: (v) => _toggleDailyReminder(context, v),
                    ),
                    if (s.dailyReminderEnabled) ...[
                      Divider(height: 1, indent: 56, color: c.divider),
                      _SettingsRow(
                        icon: Icons.access_time_rounded,
                        title: 'Reminder time',
                        trailing: _formatTime(
                          s.dailyReminderHour,
                          s.dailyReminderMinute,
                        ),
                        onTap: () => _pickReminderTime(context),
                      ),
                    ],
                    Divider(height: 1, indent: 56, color: c.divider),
                    _SettingsToggleRow(
                      icon: Icons.notifications_on_outlined,
                      title: 'Lockscreen Live Pulse',
                      subtitle: 'Silent pinned bar with + Log & Scan',
                      value: s.livePulseEnabled,
                      onChanged: (v) async {
                        if (v) {
                          await PacePlatform.requestNotificationPermission();
                        }
                        await controller.updateSettings(
                          s.copyWith(livePulseEnabled: v),
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 26),

              Text('HARDWARE & SYNC', style: t.labelSmall),
              const SizedBox(height: 10),
              PaceCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    _SettingsRow(
                      icon: Icons.watch_outlined,
                      title: 'Watch & mini dot widget',
                      trailing: 'Preview',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              WearCompanionScreen(controller: controller),
                        ),
                      ),
                    ),
                    Divider(height: 1, indent: 56, color: c.divider),
                    _SettingsRow(
                      icon: Icons.nfc_rounded,
                      title: 'NFC tag logger',
                      trailing: 'Write tag',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              NfcLoggerScreen(controller: controller),
                        ),
                      ),
                    ),
                    Divider(height: 1, indent: 56, color: c.divider),
                    _SettingsRow(
                      icon: Icons.wifi_tethering_rounded,
                      title: 'Local Wi-Fi sync',
                      trailing: 'QR pair',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => LanSyncScreen(controller: controller),
                        ),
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
                      icon: Icons.upload_file_outlined,
                      title: 'Import CSV',
                      trailing: 'Import',
                      onTap: () => _importCsv(context),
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
                      icon: Icons.restore_rounded,
                      title: 'Restore backup',
                      trailing: 'JSON / .pace',
                      onTap: () => _importJsonBackup(context),
                    ),
                    Divider(height: 1, indent: 56, color: c.divider),
                    _SettingsRow(
                      icon: Icons.lock_outline_rounded,
                      title: 'Encrypted backup (.pace)',
                      trailing: 'AES-256',
                      onTap: () => _exportEncryptedBackup(context),
                    ),
                    Divider(height: 1, indent: 56, color: c.divider),
                    _SettingsToggleRow(
                      icon: Icons.cloud_done_outlined,
                      title: 'Local auto-backup',
                      subtitle: s.lastAutoBackupAt != null
                          ? 'Last: ${_formatBackupTimestamp(s.lastAutoBackupAt!)}'
                          : 'Silently saves JSON after changes',
                      value: s.autoBackupEnabled,
                      onChanged: (v) async {
                        await controller.updateSettings(
                          s.copyWith(autoBackupEnabled: v),
                        );
                        if (v) {
                          final saved = await controller.runAutoBackupNow();
                          if (context.mounted && saved != null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Local auto-backup enabled'),
                              ),
                            );
                          }
                        }
                      },
                    ),
                    if (s.autoBackupEnabled) ...[
                      Divider(height: 1, indent: 56, color: c.divider),
                      _SettingsRow(
                        icon: Icons.folder_open_outlined,
                        title: 'Backup folder',
                        trailing: s.autoBackupDir != null
                            ? 'Custom'
                            : 'App folder',
                        onTap: () => _pickBackupFolder(context),
                      ),
                      Divider(height: 1, indent: 56, color: c.divider),
                      _SettingsRow(
                        icon: Icons.history_rounded,
                        title: 'Restore auto-backup',
                        trailing: 'Latest',
                        onTap: () => _restoreLatestAutoBackup(context),
                      ),
                    ],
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
                    FutureBuilder<String?>(
                      future: PacePlatform.appVersion,
                      builder: (_, version) => Text(
                        version.hasData ? 'Pace · v${version.data}' : 'Pace',
                        style: t.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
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

  String _formatTime(int hour, int minute) {
    final dt = DateTime(2026, 1, 1, hour, minute);
    return DateFormat('h:mm a').format(dt);
  }

  void _openProfileSheet(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: c.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 14, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Household ledgers', style: t.headlineSmall),
              const SizedBox(height: 4),
              Text(
                'Each ledger is stored in its own isolated offline database.',
                style: t.bodySmall,
              ),
              const SizedBox(height: 12),
              ...controller.profiles.map((p) {
                final active = p.id == controller.activeProfile.id;
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    p.id == 'personal'
                        ? Icons.person_outline_rounded
                        : Icons.home_outlined,
                    color: active ? c.ink : c.muted,
                  ),
                  title: Text(p.name, style: t.titleSmall),
                  trailing: active
                      ? Icon(Icons.check_circle_rounded, color: c.ink)
                      : null,
                  onTap: () async {
                    await controller.switchToProfile(p.id);
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                );
              }),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('New ledger'),
                  style: FilledButton.styleFrom(
                    backgroundColor: c.ink,
                    foregroundColor: c.background,
                    shape: const StadiumBorder(),
                  ),
                  onPressed: () async {
                    Navigator.pop(ctx);
                    final nameCtrl = TextEditingController();
                    final created = await showDialog<String>(
                      context: context,
                      builder: (dCtx) => AlertDialog(
                        backgroundColor: c.surface,
                        title: Text('New ledger', style: t.titleMedium),
                        content: TextField(
                          controller: nameCtrl,
                          autofocus: true,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(
                            hintText: 'e.g. Shared House',
                          ),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(dCtx),
                            child: Text(
                              'Cancel',
                              style: TextStyle(color: c.muted),
                            ),
                          ),
                          FilledButton(
                            onPressed: () =>
                                Navigator.pop(dCtx, nameCtrl.text.trim()),
                            child: const Text('Create'),
                          ),
                        ],
                      ),
                    );
                    if (created != null && created.isNotEmpty) {
                      final prof = await controller.createProfile(created);
                      await controller.switchToProfile(prof.id);
                    }
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatBackupTimestamp(String iso) {
    final dt = DateTime.tryParse(iso);
    if (dt == null) return 'Recently';
    return DateFormat('MMM d, h:mm a').format(dt);
  }

  Future<void> _togglePaceAlerts(BuildContext context, bool enable) async {
    final s = controller.settings;
    if (!enable) {
      await controller.updateSettings(s.copyWith(paceAlertsEnabled: false));
      return;
    }
    await PacePlatform.requestNotificationPermission();
    await controller.updateSettings(s.copyWith(paceAlertsEnabled: true));
  }

  Future<void> _toggleDailyReminder(BuildContext context, bool enable) async {
    final s = controller.settings;
    if (!enable) {
      await controller.updateSettings(s.copyWith(dailyReminderEnabled: false));
      return;
    }
    await PacePlatform.requestNotificationPermission();
    await controller.updateSettings(s.copyWith(dailyReminderEnabled: true));
  }

  Future<void> _pickReminderTime(BuildContext context) async {
    final s = controller.settings;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: s.dailyReminderHour,
        minute: s.dailyReminderMinute,
      ),
    );
    if (picked != null) {
      await controller.updateSettings(
        s.copyWith(
          dailyReminderHour: picked.hour,
          dailyReminderMinute: picked.minute,
        ),
      );
    }
  }

  Future<void> _pickBackupFolder(BuildContext context) async {
    try {
      final uri = await FilePicker.pickDirectory(
        dialogTitle: 'Choose Pace auto-backup folder',
      );
      final path = uri?.toFilePath(windows: false);
      if (path != null && path.isNotEmpty) {
        await controller.updateSettings(
          controller.settings.copyWith(autoBackupDir: path),
        );
        await controller.runAutoBackupNow();
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Backup folder updated')),
          );
        }
      } else if (uri != null && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Using Pace app folder (Android storage limit)'),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Could not pick folder: $e')));
      }
    }
  }

  Future<void> _restoreLatestAutoBackup(BuildContext context) async {
    try {
      final backup = await controller.loadLatestAutoBackup();
      if (!context.mounted) return;
      if (backup == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No local auto-backup found yet')),
        );
        return;
      }
      final c = context.pace;
      final t = Theme.of(context).textTheme;
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: c.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: Text('Restore latest auto-backup?', style: t.headlineSmall),
          content: Text(
            'Found ${backup.categories.length} categories, ${backup.transactions.length} transactions, ${backup.recurringRules.length} recurring rules, and ${backup.savingsGoals.length} goals.',
            style: t.bodyMedium?.copyWith(color: c.muted),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text('Cancel', style: TextStyle(color: c.muted)),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: c.ink,
                foregroundColor: c.background,
                shape: const StadiumBorder(),
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Restore'),
            ),
          ],
        ),
      );
      if (ok == true) {
        await controller.restoreFromBackup(backup);
        if (context.mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Auto-backup restored')));
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Restore failed: $e')));
      }
    }
  }

  Future<void> _toggleBiometricLock(BuildContext context, bool enable) async {
    final s = controller.settings;
    if (!enable) {
      await controller.updateSettings(s.copyWith(biometricLockEnabled: false));
      return;
    }
    try {
      final auth = LocalAuthentication();
      final supported = await auth.isDeviceSupported();
      if (!supported) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No screen lock or biometrics set on device'),
            ),
          );
        }
        return;
      }
      final ok = await auth.authenticate(
        localizedReason: 'Confirm to enable Pace app lock',
        persistAcrossBackgrounding: true,
      );
      if (ok) {
        await controller.updateSettings(s.copyWith(biometricLockEnabled: true));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Could not enable lock: $e')));
      }
    }
  }

  void _pickResetDay(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: c.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 14, 24, 24),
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
              const SizedBox(height: 16),
              Text('Budget reset day', style: t.headlineSmall),
              const SizedBox(height: 6),
              Text(
                'Pick your payday or keep 1st for calendar months.',
                style: t.bodySmall,
              ),
              const SizedBox(height: 16),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                ),
                itemCount: 28,
                itemBuilder: (_, i) {
                  final day = i + 1;
                  final active = controller.settings.monthStartDay == day;
                  return Material(
                    color: active ? c.ink : c.surfaceSubtle,
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        HapticFeedback.selectionClick();
                        controller.updateSettings(
                          controller.settings.copyWith(monthStartDay: day),
                        );
                        Navigator.pop(ctx);
                      },
                      child: Center(
                        child: Text(
                          '$day',
                          style: PaceTheme.tabular(
                            TextStyle(
                              fontFamily: PaceTheme.fontFamily,
                              fontSize: 13.5,
                              fontWeight: active
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: active ? c.background : c.ink,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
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
                    Text(opt.symbol, style: PaceTheme.tabular(t.titleMedium!)),
                    if (active) ...[
                      const SizedBox(width: 8),
                      Icon(Icons.check_rounded, size: 19, color: c.ink),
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
              'Leave empty to automatically use the sum of your category limits (${controller.displayMoney(controller.categoryBudgetSum)}).',
              style: t.bodySmall,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: ctrl,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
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

  Future<void> _shareExport(
    BuildContext context, {
    required bool asJson,
  }) async {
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
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Export failed: $e')));
      }
    }
  }

  Future<void> _importCsv(BuildContext context) async {
    try {
      final file = await FilePicker.pickFile(
        dialogTitle: 'Select CSV file to import',
        type: FileType.custom,
        allowedExtensions: const ['csv', 'txt'],
      );
      if (file == null || file.path == null) return;
      final raw = await File(file.path!).readAsString();
      final parsed = PaceExportHelper.parseCsv(raw, controller.categories);
      if (!context.mounted) return;
      final c = context.pace;
      final t = Theme.of(context).textTheme;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: c.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: Text('Import CSV?', style: t.headlineSmall),
          content: Text(
            'Found ${parsed.transactions.length} entries'
            '${parsed.newCategories.isNotEmpty ? ' and ${parsed.newCategories.length} new categories' : ''}.\n\nThese will be added to your existing data.',
            style: t.bodyMedium?.copyWith(color: c.muted),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text('Cancel', style: TextStyle(color: c.muted)),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: c.ink,
                foregroundColor: c.background,
                shape: const StadiumBorder(),
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Import'),
            ),
          ],
        ),
      );
      if (confirmed == true) {
        await controller.importCsvData(
          newCategories: parsed.newCategories,
          transactions: parsed.transactions,
        );
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Imported ${parsed.transactions.length} entries'),
            ),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Could not import CSV: $e')));
      }
    }
  }

  Future<void> _editTravelMode(BuildContext context) async {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    final s = controller.settings;
    var enabled = s.travelModeEnabled;
    var selectedCode = s.travelCurrencyCode;
    var rateText = s.travelExchangeRate.toString();

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          backgroundColor: c.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          scrollable: true,
          title: Text('Travel mode', style: t.headlineSmall),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text('Enable trip currency', style: t.bodyLarge),
                  ),
                  Switch(
                    value: enabled,
                    onChanged: (v) => setD(() => enabled = v),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: selectedCode,
                decoration: InputDecoration(
                  labelText: 'Trip currency',
                  filled: true,
                  fillColor: c.surfaceSubtle,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
                items: CurrencyOption.all
                    .map(
                      (cur) => DropdownMenuItem(
                        value: cur.code,
                        child: Text('${cur.symbol} · ${cur.code}'),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setD(() => selectedCode = v);
                },
              ),
              const SizedBox(height: 10),
              TextFormField(
                initialValue: rateText,
                onChanged: (value) => rateText = value,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: '1 $selectedCode = ? ${s.currencyCode}',
                  filled: true,
                  fillColor: c.surfaceSubtle,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text('Cancel', style: TextStyle(color: c.muted)),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: c.ink,
                foregroundColor: c.background,
                shape: const StadiumBorder(),
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    if (saved == true) {
      final rate = double.tryParse(rateText.trim()) ?? s.travelExchangeRate;
      await controller.updateSettings(
        s.copyWith(
          travelModeEnabled: enabled,
          travelCurrencyCode: selectedCode,
          travelExchangeRate: rate > 0 ? rate : 1.0,
        ),
      );
    }
  }

  Future<String?> _promptPassword(
    BuildContext context, {
    required String title,
    required String actionLabel,
  }) async {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    var password = '';
    final res = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: c.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(title, style: t.headlineSmall),
        content: TextField(
          onChanged: (value) => password = value,
          obscureText: true,
          autofocus: true,
          decoration: InputDecoration(
            labelText: 'Password',
            filled: true,
            fillColor: c.surfaceSubtle,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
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
            onPressed: () => Navigator.pop(ctx, password),
            child: Text(actionLabel),
          ),
        ],
      ),
    );
    return (res != null && res.isNotEmpty) ? res : null;
  }

  Future<void> _exportEncryptedBackup(BuildContext context) async {
    final password = await _promptPassword(
      context,
      title: 'Encrypt backup',
      actionLabel: 'Encrypt & share',
    );
    if (password == null || !context.mounted) return;
    try {
      final encrypted = await PacePlatform.encryptBackup(
        controller.exportJson(),
        password,
      );
      final dir = await getTemporaryDirectory();
      final stamp = DateFormat('yyyy-MM-dd').format(controller.now);
      final file = File('${dir.path}/pace_backup_$stamp.pace');
      await file.writeAsString(encrypted);
      HapticFeedback.mediumImpact();
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          subject: 'Pace Encrypted Backup (.pace)',
        ),
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not encrypt backup: $e')));
      }
    }
  }

  Future<void> _importJsonBackup(BuildContext context) async {
    try {
      final file = await FilePicker.pickFile(
        dialogTitle: 'Select Pace backup (.json or .pace)',
        type: FileType.custom,
        allowedExtensions: const ['json', 'pace'],
      );
      if (file == null || file.path == null) return;
      var raw = await File(file.path!).readAsString();
      if (file.path!.toLowerCase().endsWith('.pace') ||
          raw.contains('"pace-enc"')) {
        if (!context.mounted) return;
        final pw = await _promptPassword(
          context,
          title: 'Unlock .pace backup',
          actionLabel: 'Decrypt',
        );
        if (pw == null) return;
        raw = await PacePlatform.decryptBackup(raw, pw);
      }
      final backup = PaceExportHelper.parseJsonBackup(raw);
      if (!context.mounted) return;
      final c = context.pace;
      final t = Theme.of(context).textTheme;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: c.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: Text('Restore backup?', style: t.headlineSmall),
          content: Text(
            'Found ${backup.categories.length} categories, ${backup.transactions.length} transactions, ${backup.recurringRules.length} recurring rules, and ${backup.savingsGoals.length} goals.\n\nThis will replace current data.',
            style: t.bodyMedium?.copyWith(color: c.muted),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text('Cancel', style: TextStyle(color: c.muted)),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: c.ink,
                foregroundColor: c.background,
                shape: const StadiumBorder(),
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Restore'),
            ),
          ],
        ),
      );
      if (confirmed == true) {
        await controller.restoreFromBackup(backup);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Backup restored successfully')),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not restore backup: $e')));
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
          'Replaces current data with clean sample categories and spending so you can explore Pace.',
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
          'This removes every logged expense and recurring rule. Your categories stay intact.',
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

/// Centered monogram identity block at the top of the Profile screen.
class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({
    required this.name,
    required this.subtitle,
    required this.onTap,
  });

  final String name;
  final String subtitle;
  final VoidCallback onTap;

  String _monogram(String value) {
    final parts = value
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'P';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
        .toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    return Center(
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        borderRadius: BorderRadius.circular(PaceRadii.xl),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
          child: Column(
            children: [
              Container(
                width: 78,
                height: 78,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [c.cardStart, c.cardEnd],
                  ),
                  boxShadow: PaceShadows.card(c.isDark),
                ),
                child: Center(
                  child: Text(
                    _monogram(name),
                    style: TextStyle(
                      fontFamily: PaceTheme.fontFamily,
                      fontSize: 26,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.4,
                      color: c.cardText,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: t.headlineSmall?.copyWith(
                  fontSize: 21,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: t.bodySmall?.copyWith(fontSize: 12.5, color: c.muted),
              ),
            ],
          ),
        ),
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
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
        child: Row(
          children: [
            Icon(icon, size: 20, color: isDanger ? c.danger : c.muted),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: t.bodyLarge?.copyWith(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w500,
                  color: isDanger ? c.danger : c.ink,
                ),
              ),
            ),
            if (trailing.isNotEmpty) ...[
              const SizedBox(width: 12),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.sizeOf(context).width * 0.34,
                ),
                child: Text(
                  trailing,
                  style: t.bodySmall?.copyWith(fontSize: 12.5, color: c.muted),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                ),
              ),
              const SizedBox(width: 4),
            ],
            Icon(Icons.chevron_right_rounded, size: 18, color: c.mutedSoft),
          ],
        ),
      ),
    );
  }
}

class _SettingsToggleRow extends StatelessWidget {
  const _SettingsToggleRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 12, 14, 12),
      child: Row(
        children: [
          Icon(icon, size: 20, color: c.muted),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: t.bodyLarge?.copyWith(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: t.bodySmall?.copyWith(fontSize: 11.5, color: c.muted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Transform.scale(
            scale: 0.82,
            alignment: Alignment.centerRight,
            child: Switch(
              value: value,
              activeTrackColor: c.ink,
              inactiveTrackColor: c.ringTrack,
              inactiveThumbColor: c.isDark
                  ? const Color(0xFFA1A1AA)
                  : Colors.white,
              onChanged: (v) {
                HapticFeedback.selectionClick();
                onChanged(v);
              },
            ),
          ),
        ],
      ),
    );
  }
}
