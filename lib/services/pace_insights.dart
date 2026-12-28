import 'dart:math' as math;

import '../models/models.dart';

/// Pure-Dart analytics engine powering Pace v1.5:
/// Subscription Radar, Should I Buy? simulator, Merchant Memory,
/// Money Flow Sankey data, and Smart Auto-Rules matcher.
class PaceInsights {
  PaceInsights._();

  static List<SubscriptionRadarEntry> buildSubscriptionRadar({
    required List<TransactionItem> transactions,
    required List<RecurringRule> recurringRules,
    required DateTime now,
  }) {
    final results = <SubscriptionRadarEntry>[];
    final coveredKeys = <String>{};

    // 1. Explicit active recurring expense rules
    for (final rule in recurringRules) {
      if (!rule.active || rule.isIncome) continue;
      final key = rule.title.trim().toLowerCase();
      coveredKeys.add(key);

      final matchingTxs = transactions
          .where((t) =>
              !t.isIncome && t.title.trim().toLowerCase() == key)
          .toList()
        ..sort((a, b) => b.date.compareTo(a.date));

      double hike = 0;
      if (matchingTxs.length >= 2) {
        final diff = matchingTxs[0].amount - matchingTxs[1].amount;
        if (diff > 0.05) hike = diff;
      }
      final daysSince = matchingTxs.isNotEmpty
          ? now.difference(matchingTxs.first.date).inDays.clamp(0, 999)
          : 0;
      final nextDay = DateTime(now.year, now.month, rule.dayOfMonth);
      final nextRenewal = nextDay.isBefore(DateTime(now.year, now.month, now.day))
          ? DateTime(now.year, now.month + 1, rule.dayOfMonth)
          : nextDay;

      results.add(
        SubscriptionRadarEntry(
          title: rule.title,
          monthlyCost: rule.amount,
          yearlyCost: rule.amount * 12,
          nextRenewal: nextRenewal,
          categoryId: rule.categoryId,
          source: 'rule',
          priceHikeDelta: hike,
          daysSinceLast: daysSince,
          isZombie: matchingTxs.isNotEmpty && daysSince >= 45,
        ),
      );
    }

    // 2. Auto-detect repeating monthly merchants from history
    final byTitle = <String, List<TransactionItem>>{};
    for (final tx in transactions) {
      if (tx.isIncome || tx.isReimbursable) continue;
      final key = tx.title.trim().toLowerCase();
      if (key.length < 3 || coveredKeys.contains(key)) continue;
      byTitle.putIfAbsent(key, () => []).add(tx);
    }

    for (final entry in byTitle.entries) {
      final list = entry.value..sort((a, b) => b.date.compareTo(a.date));
      if (list.length < 2) continue;

      final latest = list[0];
      final prev = list[1];
      final gapDays = latest.date.difference(prev.date).inDays.abs();
      final looksMonthly = gapDays >= 20 && gapDays <= 42;
      final similarAmount =
          prev.amount > 0 && (latest.amount - prev.amount).abs() / prev.amount <= 0.35;
      final isSubKeyword = RegExp(
        r'(spotify|netflix|icloud|apple|youtube|adobe|prime|chatgpt|openai|hulu|disney|gym|internet|fiber|wifi|rent|insurance|membership|pro|plus)',
        caseSensitive: false,
      ).hasMatch(latest.title);

      if ((looksMonthly && similarAmount) || isSubKeyword) {
        final hike = latest.amount - prev.amount > 0.05
            ? latest.amount - prev.amount
            : 0.0;
        final daysSince = now.difference(latest.date).inDays.clamp(0, 999);
        final nextRenewal = latest.date.add(const Duration(days: 30));
        results.add(
          SubscriptionRadarEntry(
            title: latest.title,
            monthlyCost: latest.amount,
            yearlyCost: latest.amount * 12,
            nextRenewal: nextRenewal.isBefore(now)
                ? DateTime(now.year, now.month + 1, latest.date.day.clamp(1, 28))
                : nextRenewal,
            categoryId: latest.categoryId,
            source: 'detected',
            priceHikeDelta: hike,
            daysSinceLast: daysSince,
            isZombie: daysSince >= 45,
          ),
        );
      }
    }

    results.sort((a, b) => b.yearlyCost.compareTo(a.yearlyCost));
    return results;
  }

  static AffordSimulation simulatePurchase({
    required double amount,
    required double monthBudget,
    required double monthSpent,
    required int daysLeft,
    required double projectedMonthEnd,
    required double? hourlyRate,
    required double inferredMonthlyIncome,
    required List<SavingsGoal> goals,
  }) {
    final safeDays = math.max(1, daysLeft);
    final remBefore = monthBudget - monthSpent;
    final remAfter = remBefore - amount;
    final effectiveHourly = (hourlyRate != null && hourlyRate > 0)
        ? hourlyRate
        : (inferredMonthlyIncome > 0
            ? inferredMonthlyIncome / 160.0
            : (monthBudget > 0 ? monthBudget / 120.0 : 25.0));
    final hours = effectiveHourly > 0 ? amount / effectiveHourly : 0.0;

    final activeGoal = goals.where((g) => !g.isComplete).firstOrNull;
    final dailySavingsRate = math.max(5.0, (monthBudget * 0.15) / 30.0);
    final goalDelayDays =
        activeGoal != null ? (amount / dailySavingsRate).ceil() : 0;

    return AffordSimulation(
      amount: amount,
      dailyBefore: remBefore / safeDays,
      dailyAfter: remAfter / safeDays,
      monthEndBefore: projectedMonthEnd,
      monthEndAfter: projectedMonthEnd - amount,
      hoursOfWork: hours,
      goalName: activeGoal?.name,
      goalDelayDays: goalDelayDays,
      ringProgressBefore:
          monthBudget > 0 ? (monthSpent / monthBudget).clamp(0.0, 1.0) : 0.0,
      ringProgressAfter: monthBudget > 0
          ? ((monthSpent + amount) / monthBudget).clamp(0.0, 1.0)
          : 0.0,
    );
  }

  static List<MerchantInsight> buildMerchantMemory({
    required List<TransactionItem> transactions,
    required DateTime selectedMonth,
  }) {
    final groups = <String, List<TransactionItem>>{};
    for (final tx in transactions) {
      if (tx.isIncome || tx.isReimbursable) continue;
      final key = tx.title.trim().toLowerCase();
      if (key.isEmpty) continue;
      groups.putIfAbsent(key, () => []).add(tx);
    }

    final insights = <MerchantInsight>[];
    for (final entry in groups.entries) {
      final list = entry.value..sort((a, b) => b.date.compareTo(a.date));
      final lifetime = list.fold(0.0, (s, t) => s + t.amount);
      final thisMonth = list
          .where((t) =>
              t.date.year == selectedMonth.year &&
              t.date.month == selectedMonth.month)
          .fold(0.0, (s, t) => s + t.amount);
      double hike = 0.0;
      if (list.length >= 2 && list[0].amount - list[1].amount > 0.05) {
        hike = list[0].amount - list[1].amount;
      }
      insights.add(
        MerchantInsight(
          title: list.first.title,
          thisMonthTotal: thisMonth,
          lifetimeTotal: lifetime,
          visitCount: list.length,
          averageAmount: lifetime / list.length,
          lastDate: list.first.date,
          categoryId: list.first.categoryId,
          priceHikeDelta: hike,
        ),
      );
    }

    insights.sort((a, b) {
      final byMonth = b.thisMonthTotal.compareTo(a.thisMonthTotal);
      if (byMonth != 0) return byMonth;
      return b.lifetimeTotal.compareTo(a.lifetimeTotal);
    });
    return insights.take(15).toList();
  }

  static MoneyFlowData buildMoneyFlow({
    required double monthIncome,
    required double monthBudget,
    required List<BudgetCategory> categories,
    required Map<String, double> categorySpent,
    required double totalGoalsSaved,
  }) {
    final sourceIsIncome = monthIncome > 0.01;
    final sourceAmt = math.max(
      sourceIsIncome ? monthIncome : monthBudget,
      categorySpent.values.fold(0.0, (s, v) => s + v),
    );
    if (sourceAmt <= 0.01) {
      return const MoneyFlowData(
        sourceLabel: 'Budget',
        sourceAmount: 0,
        targets: [],
        savingsRatePct: 0,
      );
    }

    final targets = <MoneyFlowTarget>[];
    final sortedCats = categories
        .map((c) => MapEntry(c, categorySpent[c.id] ?? 0.0))
        .where((e) => e.value > 0.01)
        .toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    double totalOut = 0.0;
    for (final e in sortedCats.take(4)) {
      targets.add(
        MoneyFlowTarget(
          label: e.key.name.split(' ').first,
          amount: e.value,
          colorKey: e.key.colorKey,
        ),
      );
      totalOut += e.value;
    }

    if (sortedCats.length > 4) {
      final rest = sortedCats
          .skip(4)
          .fold(0.0, (s, e) => s + e.value);
      if (rest > 0.01) {
        targets.add(
          MoneyFlowTarget(label: 'Other', amount: rest, colorKey: 'slate'),
        );
        totalOut += rest;
      }
    }

    final leftover = math.max(0.0, sourceAmt - totalOut);
    if (leftover > 0.01) {
      targets.add(
        MoneyFlowTarget(label: 'Left', amount: leftover, colorKey: 'sage'),
      );
    }

    final savingsRate = ((leftover / sourceAmt) * 100).round().clamp(0, 100);
    return MoneyFlowData(
      sourceLabel: sourceIsIncome ? 'Income' : 'Budget',
      sourceAmount: sourceAmt,
      targets: targets,
      savingsRatePct: savingsRate,
    );
  }

  /// Evaluates user-defined Smart Auto-Rules against a payment title & amount.
  /// Returns `SmartRule` match (either `ignore` or `tag` with categoryId), or null.
  static SmartRule? matchRule({
    required List<SmartRule> rules,
    required String title,
    required double amount,
  }) {
    final lower = title.toLowerCase();
    for (final rule in rules) {
      if (!rule.active) continue;
      if (rule.action == 'ignore' &&
          rule.maxAmount != null &&
          rule.pattern.trim().isEmpty &&
          amount <= rule.maxAmount!) {
        return rule;
      }
      final pat = rule.pattern.trim().toLowerCase().replaceAll('*', '');
      if (pat.isEmpty) continue;
      if (lower.contains(pat)) {
        if (rule.maxAmount != null && amount > rule.maxAmount!) continue;
        return rule;
      }
    }
    return null;
  }

  // ---- v1.6: Personal CPI / Inflation Tracker ----

  static List<PersonalCpiItem> buildPersonalCpi({
    required List<TransactionItem> transactions,
  }) {
    final groups = <String, List<TransactionItem>>{};
    for (final tx in transactions) {
      if (tx.isIncome || tx.isReimbursable) continue;
      final key = tx.title.trim().toLowerCase();
      if (key.length < 2) continue;
      groups.putIfAbsent(key, () => []).add(tx);
    }

    final items = <PersonalCpiItem>[];
    for (final entry in groups.entries) {
      final list = entry.value..sort((a, b) => a.date.compareTo(b.date));
      if (list.length < 2) continue;
      final first = list.first.amount;
      final latest = list.last.amount;
      if (first <= 0.01) continue;
      final changePct = ((latest - first) / first) * 100.0;
      items.add(
        PersonalCpiItem(
          title: list.last.title,
          firstAmount: first,
          latestAmount: latest,
          changePct: changePct,
          purchaseCount: list.length,
          categoryId: list.last.categoryId,
        ),
      );
    }

    items.sort((a, b) => b.changePct.abs().compareTo(a.changePct.abs()));
    return items;
  }

  static double averagePersonalInflationPct(List<PersonalCpiItem> items) {
    if (items.isEmpty) return 0.0;
    return items.fold(0.0, (s, i) => s + i.changePct) / items.length;
  }

  // ---- v1.6: Zero-Decision Auto-Budget (last 90 days) ----

  static List<AutoBudgetRecommendation> computeAutoBudgets({
    required List<BudgetCategory> categories,
    required List<TransactionItem> transactions,
    required DateTime now,
    double targetSavingsPct = 15,
  }) {
    final cutoff = now.subtract(const Duration(days: 90));
    final recent = transactions.where(
      (t) => !t.isIncome && !t.isReimbursable && !t.date.isBefore(cutoff),
    );

    final byCat = <String, double>{};
    for (final tx in recent) {
      if (tx.categoryId == null) continue;
      byCat[tx.categoryId!] = (byCat[tx.categoryId!] ?? 0) + tx.amount;
    }

    // Divide by actual active months covered (1..3) so new users still get sane numbers.
    final distinctMonths = recent
        .map((t) => '${t.date.year}-${t.date.month}')
        .toSet()
        .length
        .clamp(1, 3);
    final keepRatio = (1.0 - (targetSavingsPct / 100.0)).clamp(0.4, 1.0);

    return categories.map((cat) {
      final total90 = byCat[cat.id] ?? 0.0;
      final avgMonthly = total90 / distinctMonths;
      double suggested;
      if (avgMonthly <= 0.01) {
        suggested = cat.monthlyLimit;
      } else {
        // Round neatly to nearest 5 for crisp limits.
        final raw = avgMonthly * keepRatio;
        suggested = math.max(10.0, (raw / 5.0).round() * 5.0);
      }
      return AutoBudgetRecommendation(
        category: cat,
        currentLimit: cat.monthlyLimit,
        recommendedLimit: suggested,
        avgMonthlySpend: avgMonthly,
      );
    }).toList();
  }

  // ---- v1.6: Offline Geofence Matcher (Haversine distance in meters) ----

  static SavedPlace? matchNearestPlace({
    required List<SavedPlace> places,
    required double lat,
    required double lng,
  }) {
    SavedPlace? best;
    double bestDist = double.infinity;
    for (final p in places) {
      final d = distanceMeters(lat, lng, p.lat, p.lng);
      if (d <= p.radiusMeters && d < bestDist) {
        bestDist = d;
        best = p;
      }
    }
    return best;
  }

  static double distanceMeters(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    const earthRadius = 6371000.0;
    final dLat = _degToRad(lat2 - lat1);
    final dLng = _degToRad(lng2 - lng1);
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_degToRad(lat1)) *
            math.cos(_degToRad(lat2)) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadius * c;
  }

  static double _degToRad(double deg) => deg * (math.pi / 180.0);
}
