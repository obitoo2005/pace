import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../state/pace_controller.dart';
import '../theme/pace_theme.dart';
import '../widgets/pace_widgets.dart';
import 'cooling_off_screen.dart';
import 'log_screen.dart';
import 'recurring_screen.dart';

class CoachScreen extends StatelessWidget {
  const CoachScreen({super.key, required this.controller});

  final PaceController controller;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final s = controller.settings;
        final tips = s.smartCoachEnabled ? controller.coachTips : const <CoachTip>[];
        final mutedCount = s.mutedCoachTipKeys.length;

        return Scaffold(
          backgroundColor: c.background,
          appBar: AppBar(
            title: Text('Smart Coach', style: t.headlineSmall),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
              onPressed: () => Navigator.pop(context),
            ),
            actions: [
              if (mutedCount > 0)
                TextButton(
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    controller.resetMutedCoachTips();
                  },
                  child: Text(
                    'Reset ($mutedCount)',
                    style: t.bodySmall?.copyWith(
                      color: c.sage,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          body: ListView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              22,
              10,
              22,
              math.max(40.0, MediaQuery.paddingOf(context).bottom + 24.0),
            ),
            children: [
              // Calm overview banner
              PaceCard(
                color: c.sageMist,
                borderColor: Colors.transparent,
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('100% OFFLINE COACH', style: t.labelSmall),
                    const SizedBox(height: 6),
                    Text(
                      'Max 1 proactive nudge a day, 48h category cooldown, quiet hours ${_formatHour(s.coachQuietStartHour)}–${_formatHour(s.coachQuietEndHour)}.',
                      style: t.bodySmall?.copyWith(
                        height: 1.4,
                        color: c.ink.withValues(alpha: 0.78),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Active Recommendations
              Row(
                children: [
                  Text('RECOMMENDATIONS', style: t.labelSmall),
                  const Spacer(),
                  Text(
                    tips.isEmpty ? 'All clear' : '${tips.length} active',
                    style: t.bodySmall?.copyWith(fontSize: 12),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (tips.isEmpty)
                PaceCard(
                  padding: const EdgeInsets.all(22),
                  child: Row(
                    children: [
                      Icon(Icons.check_circle_outline_rounded,
                          size: 22, color: c.sage),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          s.smartCoachEnabled
                              ? 'Nothing needs attention right now — you are gliding smoothly.'
                              : 'Turn on Smart Coach below to see budget-aware suggestions.',
                          style: t.bodySmall?.copyWith(height: 1.35),
                        ),
                      ),
                    ],
                  ),
                )
              else
                ...tips.map(
                  (tip) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: CoachTipCard(
                      tip: tip,
                      onAction: () => handleCoachTipAction(
                        context,
                        controller: controller,
                        tip: tip,
                      ),
                      onMute: () {
                        HapticFeedback.selectionClick();
                        controller.muteCoachTip(tip.key);
                      },
                    ),
                  ),
                ),

              const SizedBox(height: 24),
              Text('SMART NUDGES', style: t.labelSmall),
              const SizedBox(height: 10),
              PaceCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    _CoachToggleRow(
                      icon: Icons.auto_awesome_outlined,
                      title: 'Smart Coach',
                      subtitle: 'Adaptive tips and calm notifications',
                      value: s.smartCoachEnabled,
                      onChanged: (v) => controller.updateSettings(
                        s.copyWith(smartCoachEnabled: v),
                      ),
                    ),
                    Divider(height: 1, indent: 52, color: c.divider),
                    _CoachToggleRow(
                      icon: Icons.wb_sunny_outlined,
                      title: 'Morning safe-to-spend brief',
                      subtitle: s.coachMorningBriefEnabled
                          ? 'Daily at ${_formatTime(s.coachMorningHour, s.coachMorningMinute)}'
                          : 'Off',
                      value: s.coachMorningBriefEnabled,
                      onChanged: (v) => controller.updateSettings(
                        s.copyWith(coachMorningBriefEnabled: v),
                      ),
                    ),
                    if (s.coachMorningBriefEnabled) ...[
                      Divider(height: 1, indent: 52, color: c.divider),
                      _CoachValueRow(
                        icon: Icons.access_time_rounded,
                        title: 'Morning brief time',
                        trailing: _formatTime(
                          s.coachMorningHour,
                          s.coachMorningMinute,
                        ),
                        onTap: () => _pickMorningTime(context),
                      ),
                    ],
                    Divider(height: 1, indent: 52, color: c.divider),
                    _CoachToggleRow(
                      icon: Icons.speed_rounded,
                      title: 'Burn-velocity alerts',
                      subtitle: 'Warns before a category hits 85%',
                      value: s.coachBurnVelocityEnabled,
                      onChanged: (v) => controller.updateSettings(
                        s.copyWith(coachBurnVelocityEnabled: v),
                      ),
                    ),
                    Divider(height: 1, indent: 52, color: c.divider),
                    _CoachToggleRow(
                      icon: Icons.weekend_outlined,
                      title: 'Weekend pre-warning',
                      subtitle: 'Fri–Sun cap based on your real habit',
                      value: s.coachWeekendAlertEnabled,
                      onChanged: (v) => controller.updateSettings(
                        s.copyWith(coachWeekendAlertEnabled: v),
                      ),
                    ),
                    Divider(height: 1, indent: 52, color: c.divider),
                    _CoachToggleRow(
                      icon: Icons.event_repeat_rounded,
                      title: 'Upcoming bill alerts',
                      subtitle: '24–48h before recurring bills hit',
                      value: s.coachBillAlertEnabled,
                      onChanged: (v) => controller.updateSettings(
                        s.copyWith(coachBillAlertEnabled: v),
                      ),
                    ),
                    Divider(height: 1, indent: 52, color: c.divider),
                    _CoachToggleRow(
                      icon: Icons.hourglass_bottom_rounded,
                      title: 'Cooling-Off unlock alerts',
                      subtitle: 'Notifies when 48h pause ends',
                      value: s.coachVaultUnlockEnabled,
                      onChanged: (v) => controller.updateSettings(
                        s.copyWith(coachVaultUnlockEnabled: v),
                      ),
                    ),
                    Divider(height: 1, indent: 52, color: c.divider),
                    _CoachToggleRow(
                      icon: Icons.emoji_events_outlined,
                      title: 'Streaks & positive wins',
                      subtitle: 'No-spend day locks & milestones',
                      value: s.coachStreakWinsEnabled,
                      onChanged: (v) => controller.updateSettings(
                        s.copyWith(coachStreakWinsEnabled: v),
                      ),
                    ),
                    Divider(height: 1, indent: 52, color: c.divider),
                    _CoachToggleRow(
                      icon: Icons.calendar_view_week_outlined,
                      title: 'Weekly Sunday digest',
                      subtitle: 'Calm recap every Sunday at 6:00 PM',
                      value: s.coachWeeklyDigestEnabled,
                      onChanged: (v) => controller.updateSettings(
                        s.copyWith(coachWeeklyDigestEnabled: v),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 22),
              Text('GUARDRAILS', style: t.labelSmall),
              const SizedBox(height: 10),
              PaceCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    _CoachValueRow(
                      icon: Icons.bedtime_outlined,
                      title: 'Quiet hours start',
                      trailing: _formatHour(s.coachQuietStartHour),
                      onTap: () => _pickQuietHour(context, isStart: true),
                    ),
                    Divider(height: 1, indent: 52, color: c.divider),
                    _CoachValueRow(
                      icon: Icons.alarm_on_outlined,
                      title: 'Quiet hours end',
                      trailing: _formatHour(s.coachQuietEndHour),
                      onTap: () => _pickQuietHour(context, isStart: false),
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

  Future<void> _pickMorningTime(BuildContext context) async {
    final s = controller.settings;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: s.coachMorningHour,
        minute: s.coachMorningMinute,
      ),
    );
    if (picked == null) return;
    await controller.updateSettings(
      s.copyWith(
        coachMorningHour: picked.hour,
        coachMorningMinute: picked.minute,
      ),
    );
  }

  Future<void> _pickQuietHour(
    BuildContext context, {
    required bool isStart,
  }) async {
    final s = controller.settings;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: isStart ? s.coachQuietStartHour : s.coachQuietEndHour,
        minute: 0,
      ),
    );
    if (picked == null) return;
    await controller.updateSettings(
      isStart
          ? s.copyWith(coachQuietStartHour: picked.hour)
          : s.copyWith(coachQuietEndHour: picked.hour),
    );
  }

  static String _formatHour(int hour) => _formatTime(hour, 0);

  static String _formatTime(int hour, int minute) {
    final dt = DateTime(2026, 1, 1, hour.clamp(0, 23), minute.clamp(0, 59));
    return DateFormat('h:mm a').format(dt);
  }
}

class CoachTipCard extends StatelessWidget {
  const CoachTipCard({
    super.key,
    required this.tip,
    this.onTap,
    this.onAction,
    this.onMute,
    this.compact = false,
  });

  final CoachTip tip;
  final VoidCallback? onTap;
  final VoidCallback? onAction;
  final VoidCallback? onMute;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    final accent = tip.isPositive
        ? PaceTheme.mint(c.isDark)
        : (tip.kind == CoachTipKind.duplicate ||
                tip.kind == CoachTipKind.rebalance ||
                tip.kind == CoachTipKind.burnVelocity
            ? c.amber
            : c.sage);
    final icon = switch (tip.kind) {
      CoachTipKind.rebalance => Icons.swap_horiz_rounded,
      CoachTipKind.goalSweep => Icons.savings_outlined,
      CoachTipKind.burnVelocity => Icons.speed_rounded,
      CoachTipKind.anomaly => Icons.trending_up_rounded,
      CoachTipKind.duplicate => Icons.content_copy_rounded,
      CoachTipKind.promoteRecurring => Icons.autorenew_rounded,
      CoachTipKind.smallLeak => Icons.water_drop_outlined,
      CoachTipKind.weekendWarning => Icons.weekend_outlined,
      CoachTipKind.upcomingBill => Icons.event_outlined,
      CoachTipKind.vaultReady => Icons.hourglass_top_rounded,
      CoachTipKind.noSpendWin => Icons.emoji_events_outlined,
      CoachTipKind.weeklyDigest => Icons.calendar_view_week_outlined,
    };

    return PaceCard(
      onTap: onTap,
      padding: EdgeInsets.fromLTRB(16, compact ? 12 : 14, 10, compact ? 12 : 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            margin: const EdgeInsets.only(top: 1),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: c.isDark ? 0.16 : 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 17, color: accent),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tip.title,
                  style: t.titleSmall?.copyWith(fontSize: 13.5),
                  maxLines: compact ? 1 : 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Text(
                  tip.body,
                  style: t.bodySmall?.copyWith(
                    fontSize: 12,
                    height: 1.32,
                  ),
                  maxLines: compact ? 2 : 3,
                  overflow: TextOverflow.ellipsis,
                ),
                if (tip.actionLabel != null && onAction != null) ...[
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 30,
                    child: FilledButton.tonal(
                      style: FilledButton.styleFrom(
                        backgroundColor: c.sageMist,
                        foregroundColor: c.sage,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        shape: const StadiumBorder(),
                        visualDensity: VisualDensity.compact,
                      ),
                      onPressed: onAction,
                      child: Text(
                        tip.actionLabel!,
                        style: const TextStyle(
                          fontFamily: PaceTheme.fontFamily,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (onMute != null)
            IconButton(
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
              tooltip: 'Mute tip',
              icon: Icon(Icons.close_rounded, size: 16, color: c.muted),
              onPressed: onMute,
            ),
        ],
      ),
    );
  }
}

Future<void> handleCoachTipAction(
  BuildContext context, {
  required PaceController controller,
  required CoachTip tip,
}) async {
  HapticFeedback.selectionClick();
  final messenger = ScaffoldMessenger.maybeOf(context);
  switch (tip.kind) {
    case CoachTipKind.rebalance:
      final ok = await controller.applyCoachRebalance(tip);
      if (ok) {
        messenger?.showSnackBar(
          SnackBar(content: Text('Moved ${controller.displayMoney(tip.amount ?? 0)}')),
        );
      }
    case CoachTipKind.goalSweep:
      final ok = await controller.applyCoachGoalSweep(tip);
      if (ok) {
        messenger?.showSnackBar(
          SnackBar(
            content: Text('Swept ${controller.displayMoney(tip.amount ?? 0)} to goal'),
          ),
        );
      }
    case CoachTipKind.promoteRecurring:
      final ok = await controller.promoteCoachRecurring(tip);
      if (ok) {
        messenger?.showSnackBar(
          SnackBar(content: Text('Tracking "${tip.recurringTitle}" as recurring')),
        );
      }
    case CoachTipKind.noSpendWin:
      await controller.lockNoSpendDay();
      messenger?.showSnackBar(
        const SnackBar(content: Text('No-Spend Day locked')),
      );
    case CoachTipKind.vaultReady:
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => CoolingOffScreen(controller: controller),
        ),
      );
    case CoachTipKind.upcomingBill:
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => RecurringScreen(controller: controller),
        ),
      );
    case CoachTipKind.duplicate:
    case CoachTipKind.anomaly:
    case CoachTipKind.burnVelocity:
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => LogScreen(
            controller: controller,
            initialCategoryId: tip.sourceCategoryId,
            showBackButton: true,
          ),
        ),
      );
    case CoachTipKind.smallLeak:
    case CoachTipKind.weekendWarning:
    case CoachTipKind.weeklyDigest:
      await controller.muteCoachTip(tip.key);
  }
}

class _CoachToggleRow extends StatelessWidget {
  const _CoachToggleRow({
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
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Icon(icon, size: 20, color: c.muted),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: t.bodyLarge?.copyWith(fontSize: 15)),
                const SizedBox(height: 1),
                Text(subtitle, style: t.bodySmall?.copyWith(fontSize: 12)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Switch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}

class _CoachValueRow extends StatelessWidget {
  const _CoachValueRow({
    required this.icon,
    required this.title,
    required this.trailing,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(icon, size: 20, color: c.muted),
            const SizedBox(width: 14),
            Expanded(
              child: Text(title, style: t.bodyLarge?.copyWith(fontSize: 15)),
            ),
            Text(
              trailing,
              style: t.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: c.ink,
              ),
            ),
            const SizedBox(width: 4),
            Icon(Icons.chevron_right_rounded, size: 18, color: c.muted),
          ],
        ),
      ),
    );
  }
}
