import 'dart:math' as math;

import 'package:intl/intl.dart';

import '../models/models.dart';

/// Pure-Dart, 100% offline Smart Coach engine for Pace v2.1.
/// Produces calm, actionable recommendations and enforces anti-spam guardrails
/// (daily cap, quiet hours, 48h category cooldown, per-tip muting).
class PaceCoach {
  PaceCoach._();

  static String dateKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// Returns true when [now] falls inside [quietStartHour]..[quietEndHour].
  /// Supports overnight windows like 22 -> 8 as well as daytime windows.
  static bool isInQuietHours({
    required DateTime now,
    required int quietStartHour,
    required int quietEndHour,
  }) {
    final start = quietStartHour.clamp(0, 23);
    final end = quietEndHour.clamp(0, 23);
    if (start == end) return false;
    final h = now.hour;
    if (start > end) {
      return h >= start || h < end;
    }
    return h >= start && h < end;
  }

  /// Returns true if a proactive coach notification is permitted right now.
  static bool canSendProactiveNotification({
    required DateTime now,
    required PaceSettings settings,
    String? categoryId,
    bool ignoreDailyCap = false,
  }) {
    if (!settings.smartCoachEnabled) return false;
    if (isInQuietHours(
      now: now,
      quietStartHour: settings.coachQuietStartHour,
      quietEndHour: settings.coachQuietEndHour,
    )) {
      return false;
    }
    if (!ignoreDailyCap && settings.lastCoachNotifDate == dateKey(now)) {
      return false;
    }
    if (categoryId != null) {
      final lastMs = settings.coachCategoryCooldowns[categoryId];
      if (lastMs != null) {
        final elapsedMs = now.millisecondsSinceEpoch - lastMs;
        if (elapsedMs >= 0 &&
            elapsedMs < const Duration(hours: 48).inMilliseconds) {
          return false;
        }
      }
    }
    return true;
  }

  static List<CoachTip> generateTips({
    required DateTime now,
    required PeriodBounds currentBounds,
    required PaceSettings settings,
    required List<BudgetCategory> categories,
    required List<TransactionItem> transactions,
    required List<TransactionItem> monthTransactions,
    required List<RecurringRule> recurringRules,
    required List<SavingsGoal> goals,
    required List<CoolingOffItem> coolingOffItems,
    required Map<String, double> categorySpent,
    required double monthBudget,
    required double monthSpent,
    required double weekendMultiplier,
    required int noSpendStreak,
    required String Function(double) formatMoney,
  }) {
    final muted = settings.mutedCoachTipKeys.toSet();
    final tips = <CoachTip>[];
    final today = DateTime(now.year, now.month, now.day);
    final totalDays = math.max(1, currentBounds.totalDays);
    final elapsedDays =
        (today.difference(DateTime(currentBounds.start.year, currentBounds.start.month, currentBounds.start.day)).inDays + 1)
            .clamp(1, totalDays);
    final daysLeft = math.max(0, totalDays - elapsedDays + 1);
    final elapsedPct = elapsedDays / totalDays;
    final periodKey = '${currentBounds.start.year}-${currentBounds.start.month}';

    // 1. Cooling-Off Vault unlocked items ready for decision
    if (settings.coachVaultUnlockEnabled) {
      for (final item in coolingOffItems) {
        if (!item.isWaiting || !item.isReady(now)) continue;
        final key = 'vault_ready:${item.id}';
        if (muted.contains(key)) continue;
        tips.add(
          CoachTip(
            key: key,
            kind: CoachTipKind.vaultReady,
            title: '${item.title} finished cooling off',
            body:
                '48h check-in complete — skip it to bank ${formatMoney(item.amount)} in your Vault?',
            priority: 100,
            actionLabel: 'Review',
            amount: item.amount,
            coolingOffId: item.id,
            isPositive: true,
          ),
        );
      }
    }

    // 2. Duplicate charge spotter (similar amount + same title within 15 min)
    final recentExpenses = monthTransactions
        .where((t) => !t.isIncome && !t.isReimbursable)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    for (var i = 0; i < recentExpenses.length && i < 12; i++) {
      for (var j = i + 1; j < recentExpenses.length && j < 15; j++) {
        final a = recentExpenses[i];
        final b = recentExpenses[j];
        final sameTitle =
            a.title.trim().toLowerCase() == b.title.trim().toLowerCase();
        final sameAmount = (a.amount - b.amount).abs() <= 0.01;
        final closeInTime =
            a.createdAt.difference(b.createdAt).abs().inMinutes <= 15;
        if (sameTitle && sameAmount && closeInTime) {
          final key = 'dup:${a.id}:${b.id}';
          if (!muted.contains(key)) {
            tips.add(
              CoachTip(
                key: key,
                kind: CoachTipKind.duplicate,
                title: 'Possible duplicate: ${a.title}',
                body:
                    'Logged ${formatMoney(a.amount)} twice within 15 min — double-check your Log.',
                priority: 95,
                actionLabel: 'Review',
                amount: a.amount,
                transactionId: a.id,
              ),
            );
          }
          break;
        }
      }
    }

    // 3. One-Tap Envelope Rebalance (over category ← category with surplus)
    final overCats = <({BudgetCategory cat, double over})>[];
    final surplusCats = <({BudgetCategory cat, double unused})>[];
    for (final cat in categories) {
      if (cat.monthlyLimit <= 0) continue;
      final spent = categorySpent[cat.id] ?? 0.0;
      final diff = cat.monthlyLimit - spent;
      if (diff < -1.0) {
        overCats.add((cat: cat, over: diff.abs()));
      } else if (diff > 5.0 && (spent / cat.monthlyLimit) < 0.7) {
        surplusCats.add((cat: cat, unused: diff));
      }
    }
    overCats.sort((a, b) => b.over.compareTo(a.over));
    surplusCats.sort((a, b) => b.unused.compareTo(a.unused));
    if (overCats.isNotEmpty && surplusCats.isNotEmpty) {
      final overEntry = overCats.first;
      final donorEntry = surplusCats.first;
      final shift = math.min(overEntry.over.ceilToDouble(), donorEntry.unused * 0.5);
      final roundedShift = math.max(1.0, shift.ceilToDouble());
      if (roundedShift <= donorEntry.unused && roundedShift > 0) {
        final key =
            'rebalance:$periodKey:${overEntry.cat.id}:${donorEntry.cat.id}';
        if (!muted.contains(key)) {
          tips.add(
            CoachTip(
              key: key,
              kind: CoachTipKind.rebalance,
              title: 'Rebalance ${overEntry.cat.name}',
              body:
                  '${overEntry.cat.name} is ${formatMoney(overEntry.over)} over while ${donorEntry.cat.name} has ${formatMoney(donorEntry.unused)} left. Shift ${formatMoney(roundedShift)}?',
              priority: 90,
              actionLabel: 'Move',
              amount: roundedShift,
              sourceCategoryId: donorEntry.cat.id,
              targetCategoryId: overEntry.cat.id,
            ),
          );
        }
      }
    }

    // 4. Burn-Velocity Warning (category burning 20%+ faster than elapsed month)
    if (settings.coachBurnVelocityEnabled && elapsedDays >= 3 && elapsedPct < 0.9) {
      for (final cat in categories) {
        if (cat.monthlyLimit <= 0) continue;
        final spent = categorySpent[cat.id] ?? 0.0;
        final usedPct = spent / cat.monthlyLimit;
        if (usedPct >= 0.35 && usedPct < 1.0 && usedPct - elapsedPct >= 0.20) {
          final dailyRate = spent / elapsedDays;
          final daysUntilEmpty =
              dailyRate > 0 ? ((cat.monthlyLimit - spent) / dailyRate).floor() : 0;
          final dryDate = today.add(Duration(days: math.max(1, daysUntilEmpty)));
          final key = 'burn:$periodKey:${cat.id}';
          if (!muted.contains(key)) {
            tips.add(
              CoachTip(
                key: key,
                kind: CoachTipKind.burnVelocity,
                title: '${cat.name} burning fast',
                body:
                    '${(usedPct * 100).round()}% used in ${(elapsedPct * 100).round()}% of the cycle — runs dry around ${DateFormat('MMM d').format(dryDate)}.',
                priority: 82,
                actionLabel: 'View',
                sourceCategoryId: cat.id,
              ),
            );
            break;
          }
        }
      }
    }

    // 5. Upcoming Bill / Renewal Alert (next 1–2 days)
    if (settings.coachBillAlertEnabled) {
      for (final rule in recurringRules) {
        if (!rule.active || rule.isIncome) continue;
        final dueThisMonth = DateTime(now.year, now.month, rule.dayOfMonth);
        final diffDays = dueThisMonth.difference(today).inDays;
        if (diffDays == 1 || diffDays == 2) {
          final key = 'bill:$periodKey:${rule.id}';
          if (!muted.contains(key)) {
            final when = diffDays == 1 ? 'tomorrow' : 'in 2 days';
            tips.add(
              CoachTip(
                key: key,
                kind: CoachTipKind.upcomingBill,
                title: '${rule.title} due $when',
                body:
                    '${formatMoney(rule.amount)} scheduled on day ${rule.dayOfMonth} — still using it?',
                priority: 78,
                actionLabel: 'Manage',
                amount: rule.amount,
              ),
            );
            break;
          }
        }
      }
    }

    // 6. End-of-Month Goal Sweep (under pace with <= 5 days left)
    final remaining = monthBudget - monthSpent;
    final activeGoal = goals.where((g) => !g.isComplete).firstOrNull;
    if (activeGoal != null && daysLeft <= 5 && remaining >= 20) {
      final sweep = math.min(remaining * 0.6, activeGoal.remaining);
      final roundedSweep = (sweep / 5.0).floor() * 5.0;
      final finalSweep = roundedSweep >= 5 ? roundedSweep : sweep.floorToDouble();
      if (finalSweep >= 5) {
        final key = 'sweep:$periodKey:${activeGoal.id}';
        if (!muted.contains(key)) {
          tips.add(
            CoachTip(
              key: key,
              kind: CoachTipKind.goalSweep,
              title: 'Sweep ${formatMoney(finalSweep)} to ${activeGoal.name}',
              body:
                  'You have ${formatMoney(remaining)} left with $daysLeft ${daysLeft == 1 ? 'day' : 'days'} to go. Tuck part of it away?',
              priority: 76,
              actionLabel: 'Sweep',
              amount: finalSweep,
              goalId: activeGoal.id,
              isPositive: true,
            ),
          );
        }
      }
    }

    // 7. Anomaly Spotter (35%+ above category historical average for single tx)
    final histByTitle = <String, List<TransactionItem>>{};
    for (final tx in transactions) {
      if (tx.isIncome || tx.isReimbursable) continue;
      final tKey = tx.title.trim().toLowerCase();
      if (tKey.length < 3) continue;
      histByTitle.putIfAbsent(tKey, () => []).add(tx);
    }
    for (final entry in histByTitle.entries) {
      final list = entry.value..sort((a, b) => b.date.compareTo(a.date));
      if (list.length < 3) continue;
      final latest = list.first;
      if (latest.date.isBefore(currentBounds.start)) continue;
      final prevAvg =
          list.skip(1).take(4).fold(0.0, (s, t) => s + t.amount) /
              math.min(4, list.length - 1);
      if (prevAvg > 5 && latest.amount >= prevAvg * 1.35) {
        final pctUp = (((latest.amount - prevAvg) / prevAvg) * 100).round();
        final key = 'anomaly:${latest.id}';
        if (!muted.contains(key)) {
          tips.add(
            CoachTip(
              key: key,
              kind: CoachTipKind.anomaly,
              title: '${latest.title} is $pctUp% higher',
              body:
                  '${formatMoney(latest.amount)} vs your ${formatMoney(prevAvg)} usual average.',
              priority: 72,
              actionLabel: 'Review',
              amount: latest.amount,
              transactionId: latest.id,
            ),
          );
          break;
        }
      }
    }

    // 8. Auto-Promote Recurring Bills (logged in 2+ distinct months around same day)
    final ruleTitles =
        recurringRules.map((r) => r.title.trim().toLowerCase()).toSet();
    for (final entry in histByTitle.entries) {
      if (ruleTitles.contains(entry.key)) continue;
      final list = entry.value..sort((a, b) => b.date.compareTo(a.date));
      final months = list
          .map((t) => '${t.date.year}-${t.date.month}')
          .toSet();
      if (months.length >= 2) {
        final latest = list.first;
        final key = 'promote:${entry.key}';
        if (!muted.contains(key)) {
          tips.add(
            CoachTip(
              key: key,
              kind: CoachTipKind.promoteRecurring,
              title: 'Track "${latest.title}" as recurring?',
              body:
                  'Seen in ${months.length} months around day ${latest.date.day.clamp(1, 28)} (${formatMoney(latest.amount)}).',
              priority: 65,
              actionLabel: 'Track',
              amount: latest.amount,
              sourceCategoryId: latest.categoryId,
              recurringTitle: latest.title,
              recurringDay: latest.date.day.clamp(1, 28),
            ),
          );
          break;
        }
      }
    }

    // 9. Weekend Pre-Warning (Thu/Fri/Sat when user spends >= 1.25x on weekends)
    if (settings.coachWeekendAlertEnabled &&
        weekendMultiplier >= 1.25 &&
        (now.weekday == DateTime.thursday ||
            now.weekday == DateTime.friday ||
            now.weekday == DateTime.saturday)) {
      final safeWeekendCap = daysLeft > 0
          ? math.max(0.0, (remaining / daysLeft) * 3.0)
          : 0.0;
      final key = 'weekend:${now.year}-w${_weekOfYear(now)}';
      if (!muted.contains(key) && safeWeekendCap > 0) {
        tips.add(
          CoachTip(
            key: key,
            kind: CoachTipKind.weekendWarning,
            title: 'Weekend heads-up',
            body:
                'Your weekends run ${weekendMultiplier.toStringAsFixed(1)}× higher. Staying under ${formatMoney(safeWeekendCap)} Fri–Sun keeps you on pace.',
            priority: 60,
          ),
        );
      }
    }

    // 10. Small-Leak Translator (frequent merchant this cycle)
    final merchantCounts = <String, ({String title, int count, double total})>{};
    for (final tx in monthTransactions) {
      if (tx.isIncome || tx.isReimbursable) continue;
      final k = tx.title.trim().toLowerCase();
      if (k.length < 3) continue;
      final cur = merchantCounts[k];
      merchantCounts[k] = (
        title: tx.title,
        count: (cur?.count ?? 0) + 1,
        total: (cur?.total ?? 0) + tx.amount,
      );
    }
    final topFreq = merchantCounts.values
        .where((m) => m.count >= 4)
        .toList()
      ..sort((a, b) => b.count.compareTo(a.count));
    if (topFreq.isNotEmpty) {
      final m = topFreq.first;
      final avgVisit = m.total / m.count;
      final yearlySaved = avgVisit * 52;
      final goalPart =
          activeGoal != null ? ' for ${activeGoal.name}' : '';
      final key = 'leak:$periodKey:${m.title.toLowerCase()}';
      if (!muted.contains(key)) {
        tips.add(
          CoachTip(
            key: key,
            kind: CoachTipKind.smallLeak,
            title: '${m.title}: ${m.count} visits this cycle',
            body:
                '1 fewer per week frees ~${formatMoney(yearlySaved)}/yr$goalPart.',
            priority: 52,
            amount: yearlySaved,
          ),
        );
      }
    }

    // 11. No-Spend Day / Streak Positive Win
    final todayKey = dateKey(today);
    final spentToday = monthTransactions
        .where((t) =>
            !t.isIncome &&
            !t.isReimbursable &&
            t.date.year == today.year &&
            t.date.month == today.month &&
            t.date.day == today.day)
        .fold(0.0, (s, t) => s + t.amount);
    final lockedToday = settings.lockedNoSpendDates.contains(todayKey);
    if (settings.coachStreakWinsEnabled && spentToday <= 0.004 && !lockedToday) {
      final key = 'nospend:$todayKey';
      if (!muted.contains(key)) {
        tips.add(
          CoachTip(
            key: key,
            kind: CoachTipKind.noSpendWin,
            title: noSpendStreak >= 2
                ? '$noSpendStreak-day no-spend streak'
                : 'Zero spend logged today',
            body: 'Lock today as a calm No-Spend Day to keep your momentum.',
            priority: 45,
            actionLabel: 'Lock day',
            isPositive: true,
          ),
        );
      }
    }

    // 12. Weekly Digest (always available inside Coach sheet on Sundays or anytime)
    final weekStart = today.subtract(const Duration(days: 6));
    final prevWeekStart = today.subtract(const Duration(days: 13));
    final prevWeekEnd = today.subtract(const Duration(days: 7));
    double thisWeek = 0;
    double lastWeek = 0;
    for (final tx in transactions) {
      if (tx.isIncome || tx.isReimbursable) continue;
      final d = DateTime(tx.date.year, tx.date.month, tx.date.day);
      if (!d.isBefore(weekStart) && !d.isAfter(today)) thisWeek += tx.amount;
      if (!d.isBefore(prevWeekStart) && !d.isAfter(prevWeekEnd)) {
        lastWeek += tx.amount;
      }
    }
    if (thisWeek > 0 || lastWeek > 0) {
      final key = 'digest:${now.year}-w${_weekOfYear(now)}';
      if (!muted.contains(key)) {
        String deltaText;
        if (lastWeek > 0.01) {
          final pct = (((thisWeek - lastWeek) / lastWeek) * 100).round();
          deltaText = pct <= 0
              ? '${pct.abs()}% less than last week'
              : '$pct% more than last week';
        } else {
          deltaText = 'first active week tracked';
        }
        tips.add(
          CoachTip(
            key: key,
            kind: CoachTipKind.weeklyDigest,
            title: 'Weekly wrap: ${formatMoney(thisWeek)} spent',
            body: 'That is $deltaText.',
            priority: now.weekday == DateTime.sunday ? 74 : 25,
            isPositive: lastWeek > 0 && thisWeek <= lastWeek,
          ),
        );
      }
    }

    tips.sort((a, b) => b.priority.compareTo(a.priority));
    return tips;
  }

  static int _weekOfYear(DateTime date) {
    final firstDay = DateTime(date.year, 1, 1);
    return (date.difference(firstDay).inDays ~/ 7) + 1;
  }
}
