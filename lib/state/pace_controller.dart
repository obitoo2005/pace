import 'dart:async';
import 'dart:math' as math;

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../data/pace_database.dart';
import '../models/models.dart';
import '../services/pace_backup_service.dart';
import '../services/pace_coach.dart';
import '../services/pace_haptics.dart';
import '../services/pace_insights.dart';
import '../services/pace_parsers.dart';
import '../services/pace_platform.dart';
import '../theme/pace_theme.dart';

class PaceController extends ChangeNotifier {
  PaceController({
    PaceRepository? repository,
    DateTime Function()? clock,
    int? initialAndroidSdkInt,
  })  : _repo = repository ?? SqflitePaceRepository(),
        _clock = clock ?? DateTime.now,
        _androidSdkInt = initialAndroidSdkInt ?? 0 {
    final now = _clock();
    _selectedMonth = DateTime(now.year, now.month, 1);
  }

  final PaceRepository _repo;
  final DateTime Function() _clock;
  int _androidSdkInt;
  Color? _dynamicAccentColor;

  int get androidSdkInt => _androidSdkInt;
  Color? get dynamicAccentColor => _dynamicAccentColor;

  PaceColors colorsFor({required bool isDark}) {
    if (_settings.dynamicColorEnabled && _dynamicAccentColor != null) {
      return PaceColors.fromDynamicAccent(_dynamicAccentColor!, isDark: isDark);
    }
    return isDark ? PaceColors.dark : PaceColors.light;
  }

  bool _isReady = false;
  bool get isReady => _isReady;

  List<BudgetCategory> _categories = [];
  List<BudgetCategory> get categories => List.unmodifiable(_categories);

  List<TransactionItem> _transactions = [];
  List<TransactionItem> get transactions => List.unmodifiable(_transactions);

  List<RecurringRule> _recurringRules = [];
  List<RecurringRule> get recurringRules => List.unmodifiable(_recurringRules);

  List<SavingsGoal> _savingsGoals = [];
  List<SavingsGoal> get savingsGoals => List.unmodifiable(_savingsGoals);

  List<WalletAccount> _wallets = [];
  List<WalletAccount> get wallets => List.unmodifiable(_wallets);

  List<CoolingOffItem> _coolingOffItems = [];
  List<CoolingOffItem> get coolingOffItems => List.unmodifiable(_coolingOffItems);

  List<SmartRule> _smartRules = [];
  List<SmartRule> get smartRules => List.unmodifiable(_smartRules);

  List<NoBuyChallenge> _challenges = [];
  List<NoBuyChallenge> get challenges => List.unmodifiable(_challenges);

  List<SavedPlace> _places = [];
  List<SavedPlace> get places => List.unmodifiable(_places);

  List<LedgerProfile> _profiles = const [
    LedgerProfile(id: 'personal', name: 'Personal'),
  ];
  List<LedgerProfile> get profiles => List.unmodifiable(_profiles);

  SavedPlace? _nearbyPlace;
  SavedPlace? get nearbyPlace => _nearbyPlace;

  LedgerProfile get activeProfile => _profiles.firstWhere(
        (p) => p.id == _settings.activeProfileId,
        orElse: () => _profiles.first,
      );

  List<CapturedPayment> _pendingCaptures = [];
  List<CapturedPayment> get pendingCaptures => List.unmodifiable(_pendingCaptures);

  final Set<String> _alertedThresholds = {};
  Timer? _autoBackupTimer;

  PaceSettings _settings = const PaceSettings();
  PaceSettings get settings => _settings;

  late DateTime _selectedMonth;
  DateTime get selectedMonth => _selectedMonth;

  CurrencyOption get currency => _settings.currency;
  DateTime get now => _clock();

  Future<void> init() async {
    final fetchPlatform = _androidSdkInt == 0;
    if (fetchPlatform) {
      _profiles = await SqflitePaceRepository.loadProfiles();
    }
    final initialSettings = await _repo.loadSettings();
    final activeProf = _profiles.firstWhere(
      (p) => p.id == initialSettings.activeProfileId,
      orElse: () => _profiles.first,
    );
    await _repo.switchProfile(activeProf.dbFileName);
    await _loadAllFromRepo(initialSettings, fetchPlatform: fetchPlatform);
  }

  Future<void> _loadAllFromRepo(
    PaceSettings loadedSettings, {
    required bool fetchPlatform,
  }) async {
    final results = await Future.wait([
      _repo.loadCategories(),
      _repo.loadTransactions(),
      _repo.loadRecurringRules(),
      _repo.loadSavingsGoals(),
      _repo.loadWallets(),
      _repo.loadCoolingOffItems(),
      _repo.loadSmartRules(),
      _repo.loadChallenges(),
      _repo.loadPlaces(),
      if (fetchPlatform) PacePlatform.getSdkInt(),
      if (fetchPlatform) PacePlatform.getDynamicAccentColor(),
    ]);
    _categories = results[0] as List<BudgetCategory>;
    _transactions = results[1] as List<TransactionItem>;
    _recurringRules = results[2] as List<RecurringRule>;
    _savingsGoals = results[3] as List<SavingsGoal>;
    _wallets = results[4] as List<WalletAccount>;
    _coolingOffItems = results[5] as List<CoolingOffItem>;
    _smartRules = results[6] as List<SmartRule>;
    _challenges = results[7] as List<NoBuyChallenge>;
    _places = results[8] as List<SavedPlace>;
    _settings = loadedSettings;
    PaceHaptics.hapticsEnabled = _settings.dialHapticsEnabled;
    PaceHaptics.soundTicksEnabled = _settings.soundTicksEnabled;
    if (fetchPlatform && results.length > 10) {
      _androidSdkInt = (results[9] as int?) ?? 0;
      final rawColor = results[10] as int?;
      _dynamicAccentColor = rawColor != null ? Color(rawColor) : null;
    }

    if (_categories.isEmpty && !_settings.hasCompletedOnboarding) {
      _categories = defaultPaceCategories();
      await _repo.replaceAllCategories(_categories);
    }

    // Align selected period to the current payday cycle.
    _selectedMonth = periodAnchorFor(now);

    // Apply any due recurring bills/income cleanly (idempotent).
    await applyDueRecurringRules(silent: true);

    _sortData();
    _isReady = true;
    notifyListeners();
    _syncWidget();
    if (_settings.dailyReminderEnabled) {
      PacePlatform.scheduleDailyReminder(
        hour: _settings.dailyReminderHour,
        minute: _settings.dailyReminderMinute,
      );
    }
    if (_settings.smartCoachEnabled && _settings.coachMorningBriefEnabled) {
      PacePlatform.scheduleMorningBrief(
        hour: _settings.coachMorningHour,
        minute: _settings.coachMorningMinute,
      );
    }
    if (_settings.smartCoachEnabled && _settings.coachWeeklyDigestEnabled) {
      PacePlatform.scheduleWeeklyDigest();
    }
    if (fetchPlatform) {
      await syncPlatformQueues();
      if (_settings.geofenceEnabled && _places.isNotEmpty) {
        unawaited(refreshNearbyPlace());
      }
    }
  }

  /// Imports any expenses logged silently via notification [Log] action or
  /// home-screen preset widget pills, and refreshes pending auto-captures.
  Future<int> syncPlatformQueues() async {
    var imported = 0;
    final autoLogged = await PacePlatform.consumeAutoLoggedPayments();
    for (final raw in autoLogged) {
      final amount = (raw['amount'] as num?)?.toDouble() ?? 0;
      if (amount <= 0) continue;
      final title = (raw['title'] as String?)?.trim().isNotEmpty == true
          ? (raw['title'] as String).trim()
          : 'Payment';
      final isIncome = raw['isIncome'] == true;
      final tsMs = (raw['timestampMs'] as num?)?.toInt() ??
          DateTime.now().millisecondsSinceEpoch;
      final matchedRule = isIncome
          ? null
          : PaceInsights.matchRule(
              rules: _smartRules,
              title: title,
              amount: amount,
            );
      if (matchedRule != null && matchedRule.action == 'ignore') {
        continue;
      }
      final providedCat = raw['categoryId'] as String?;
      final ruledCat = matchedRule?.categoryId;
      final catId = isIncome
          ? null
          : (ruledCat != null && _categories.any((c) => c.id == ruledCat)
              ? ruledCat
              : (providedCat != null && _categories.any((c) => c.id == providedCat)
                  ? providedCat
                  : NaturalExpenseParser.guessCategoryId(
                      title,
                      categories: _categories,
                      history: _transactions,
                    )));
      final tx = TransactionItem(
        id: (raw['id'] as String?) ?? 'cap_${DateTime.now().microsecondsSinceEpoch}',
        title: title,
        amount: amount,
        isIncome: isIncome,
        categoryId: catId,
        date: DateTime.fromMillisecondsSinceEpoch(tsMs),
        note: (raw['rawText'] as String?) ?? '',
        createdAt: DateTime.now(),
      );
      _transactions.insert(0, tx);
      await _repo.upsertTransaction(tx);
      imported++;
    }
    final pending = await PacePlatform.getPendingCaptures();
    _pendingCaptures = List.of(pending);
    if (imported > 0) {
      _sortData();
      _syncWidget();
      _scheduleAutoBackup();
    }
    notifyListeners();
    return imported;
  }

  Future<void> approveCapture(CapturedPayment cap, {String? categoryId}) async {
    final matchedRule = cap.isIncome
        ? null
        : PaceInsights.matchRule(
            rules: _smartRules,
            title: cap.title,
            amount: cap.amount,
          );
    if (matchedRule != null && matchedRule.action == 'ignore') {
      await dismissCapture(cap.id);
      return;
    }
    final ruledCat = matchedRule?.categoryId;
    final resolvedCat = cap.isIncome
        ? null
        : (categoryId ??
            (ruledCat != null && _categories.any((c) => c.id == ruledCat)
                ? ruledCat
                : NaturalExpenseParser.guessCategoryId(
                    cap.title,
                    categories: _categories,
                    history: _transactions,
                  )));
    final tx = TransactionItem(
      id: 'tx_${cap.id}',
      title: cap.title,
      amount: cap.amount,
      isIncome: cap.isIncome,
      categoryId: resolvedCat,
      date: cap.timestamp,
      note: 'Captured from ${cap.appLabel}',
      createdAt: DateTime.now(),
    );
    await saveTransaction(tx);
    await dismissCapture(cap.id);
  }

  Future<void> dismissCapture(String id) async {
    _pendingCaptures.removeWhere((c) => c.id == id);
    notifyListeners();
    await PacePlatform.dismissCapture(id);
  }

  Future<void> togglePrivacyBlur() async {
    await updateSettings(
      _settings.copyWith(privacyBlurEnabled: !_settings.privacyBlurEnabled),
    );
  }

  @override
  void dispose() {
    _autoBackupTimer?.cancel();
    super.dispose();
  }

  void _sortData() {
    _categories.sort((a, b) {
      final order = a.sortOrder.compareTo(b.sortOrder);
      return order != 0 ? order : a.name.compareTo(b.name);
    });
    _transactions.sort((a, b) {
      final byDate = b.date.compareTo(a.date);
      return byDate != 0 ? byDate : b.createdAt.compareTo(a.createdAt);
    });
    _recurringRules.sort((a, b) {
      final byDay = a.dayOfMonth.compareTo(b.dayOfMonth);
      return byDay != 0 ? byDay : a.title.compareTo(b.title);
    });
    _savingsGoals.sort((a, b) {
      final order = a.sortOrder.compareTo(b.sortOrder);
      return order != 0 ? order : a.name.compareTo(b.name);
    });
    _wallets.sort((a, b) {
      final order = a.sortOrder.compareTo(b.sortOrder);
      return order != 0 ? order : a.name.compareTo(b.name);
    });
    _coolingOffItems.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    _challenges.sort((a, b) => b.startedAt.compareTo(a.startedAt));
    _places.sort((a, b) => a.name.compareTo(b.name));
  }

  // ---- Period & Payday Cycle Math ----

  /// Maps any calendar date to its budget period anchor (year, month, 1).
  /// When `monthStartDay == 1`, exact calendar month.
  /// When `monthStartDay > 1`, dates >= startDay belong to that month's cycle.
  DateTime periodAnchorFor(DateTime date) {
    final startDay = _settings.monthStartDay;
    if (startDay == 1) {
      return DateTime(date.year, date.month, 1);
    }
    if (date.day >= startDay) {
      return DateTime(date.year, date.month, 1);
    }
    return DateTime(date.year, date.month - 1, 1);
  }

  PeriodBounds periodBounds(DateTime anchor) {
    final startDay = _settings.monthStartDay;
    final start = DateTime(anchor.year, anchor.month, startDay, 0, 0, 0);
    if (startDay == 1) {
      final end = DateTime(anchor.year, anchor.month + 1, 0, 23, 59, 59, 999);
      return PeriodBounds(start: start, end: end);
    }
    final nextStart = DateTime(anchor.year, anchor.month + 1, startDay);
    final endDay = nextStart.subtract(const Duration(days: 1));
    final end =
        DateTime(endDay.year, endDay.month, endDay.day, 23, 59, 59, 999);
    return PeriodBounds(start: start, end: end);
  }

  String periodKey(DateTime anchor) =>
      '${anchor.year}-${anchor.month.toString().padLeft(2, '0')}';

  String formatPeriodRange(DateTime anchor) {
    final b = periodBounds(anchor);
    return '${DateFormat('MMM d').format(b.start)} – ${DateFormat('MMM d').format(b.end)}';
  }

  // ---- Navigation & Filters ----

  void setMonth(DateTime month) {
    _selectedMonth = DateTime(month.year, month.month, 1);
    notifyListeners();
  }

  void shiftMonth(int delta) {
    _selectedMonth =
        DateTime(_selectedMonth.year, _selectedMonth.month + delta, 1);
    notifyListeners();
  }

  // ---- Budget Math ----

  List<TransactionItem> transactionsForMonth(DateTime month) {
    final bounds = periodBounds(month);
    return _transactions.where((t) => bounds.contains(t.date)).toList();
  }

  double get categoryBudgetSum =>
      _categories.fold(0.0, (sum, c) => sum + c.monthlyLimit);

  double get baseMonthBudget =>
      _settings.monthlyBudgetOverride ?? categoryBudgetSum;

  /// Optional unused positive balance from the immediately previous period.
  double rolloverForMonth(DateTime anchor) {
    if (!_settings.rolloverEnabled) return 0.0;
    final prevAnchor = DateTime(anchor.year, anchor.month - 1, 1);
    final prevTxs = transactionsForMonth(prevAnchor);
    if (prevTxs.isEmpty) return 0.0;
    final prevSpent = prevTxs
        .where((t) => !t.isIncome && !t.isReimbursable)
        .fold(0.0, (sum, t) => sum + t.amount);
    final unused = baseMonthBudget - prevSpent;
    return unused > 0 ? unused : 0.0;
  }

  double get monthRollover => rolloverForMonth(_selectedMonth);

  double get monthBudget => baseMonthBudget + monthRollover;

  double spentInMonth(DateTime month) {
    return transactionsForMonth(month)
        .where((t) => !t.isIncome && !t.isReimbursable)
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  double get monthPendingReimbursable => transactionsForMonth(_selectedMonth)
      .where((t) => !t.isIncome && t.isReimbursable)
      .fold(0.0, (sum, t) => sum + t.amount);

  double incomeInMonth(DateTime month) {
    return transactionsForMonth(month)
        .where((t) => t.isIncome)
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  double get monthSpent => spentInMonth(_selectedMonth);
  double get monthIncome => incomeInMonth(_selectedMonth);
  double get monthRemaining => monthBudget - monthSpent;

  double get monthProgress {
    if (monthBudget <= 0) return monthSpent > 0 ? 1.0 : 0.0;
    return (monthSpent / monthBudget).clamp(0.0, 1.5);
  }

  int get daysInSelectedMonth => periodBounds(_selectedMonth).totalDays;

  PeriodBounds get _currentBounds => periodBounds(periodAnchorFor(now));

  bool get isCurrentMonth {
    final anchor = periodAnchorFor(now);
    return _selectedMonth.year == anchor.year &&
        _selectedMonth.month == anchor.month;
  }

  bool get isPastMonth => _selectedMonth.isBefore(periodAnchorFor(now));
  bool get isFutureMonth => _selectedMonth.isAfter(periodAnchorFor(now));

  int get daysLeftInSelectedMonth {
    if (isPastMonth) return 0;
    if (isFutureMonth) return daysInSelectedMonth;
    final today = DateTime(now.year, now.month, now.day);
    final end = DateTime(
      _currentBounds.end.year,
      _currentBounds.end.month,
      _currentBounds.end.day,
    );
    return math.max(1, end.difference(today).inDays + 1);
  }

  double get dailySafeToSpend {
    final days = daysLeftInSelectedMonth;
    if (days <= 0) return 0;
    return monthRemaining / days;
  }

  double get avgDailySpend {
    if (isCurrentMonth) {
      final today = DateTime(now.year, now.month, now.day);
      final elapsed = math.max(1, today.difference(_currentBounds.start).inDays + 1);
      return monthSpent / elapsed;
    }
    if (isPastMonth) return monthSpent / math.max(1, daysInSelectedMonth);
    return monthSpent;
  }

  Map<String, double> categorySpentMap(DateTime month) {
    final map = <String, double>{};
    for (final t in transactionsForMonth(month)) {
      if (t.isIncome || t.isReimbursable || t.categoryId == null) continue;
      map[t.categoryId!] = (map[t.categoryId!] ?? 0) + t.amount;
    }
    return map;
  }

  double spentForCategory(String categoryId, [DateTime? month]) {
    final target = month ?? _selectedMonth;
    return transactionsForMonth(target)
        .where((t) => !t.isIncome && !t.isReimbursable && t.categoryId == categoryId)
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  BudgetCategory? categoryById(String? id) {
    if (id == null) return null;
    for (final c in _categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  MapEntry<BudgetCategory, double>? get topCategory {
    final spent = categorySpentMap(_selectedMonth);
    BudgetCategory? best;
    double bestAmount = 0;
    for (final c in _categories) {
      final val = spent[c.id] ?? 0;
      if (val > bestAmount) {
        bestAmount = val;
        best = c;
      }
    }
    if (best == null) return null;
    return MapEntry(best, bestAmount);
  }

  List<BudgetCategory> get homeTopCategories {
    final spent = categorySpentMap(_selectedMonth);
    final sorted = List<BudgetCategory>.of(_categories);
    sorted.sort((a, b) {
      final sa = spent[a.id] ?? 0;
      final sb = spent[b.id] ?? 0;
      if (sa == 0 && sb == 0) return a.sortOrder.compareTo(b.sortOrder);
      final pa = a.monthlyLimit > 0 ? sa / a.monthlyLimit : 0.0;
      final pb = b.monthlyLimit > 0 ? sb / b.monthlyLimit : 0.0;
      return pb.compareTo(pa);
    });
    return sorted.take(3).toList();
  }

  List<DayLogGroup> groupedLog({
    String query = '',
    String? categoryId,
    String entryFilter = 'all', // all | expense | income | receipts | pending
    bool allTime = false,
    DateTime? month,
  }) {
    final targetMonth = month ?? _selectedMonth;
    final q = query.trim().toLowerCase();
    final source = allTime ? _transactions : transactionsForMonth(targetMonth);
    final filtered = source.where((t) {
      if (categoryId != null && t.categoryId != categoryId) return false;
      switch (entryFilter) {
        case 'expense':
          if (t.isIncome) return false;
        case 'income':
          if (!t.isIncome) return false;
        case 'receipts':
          if (t.receiptPath == null || t.receiptPath!.isEmpty) return false;
        case 'pending':
          if (!t.isReimbursable) return false;
      }
      if (q.isEmpty) return true;
      final catName = categoryById(t.categoryId)?.name.toLowerCase() ?? '';
      return t.title.toLowerCase().contains(q) ||
          t.note.toLowerCase().contains(q) ||
          catName.contains(q);
    }).toList();

    final map = <DateTime, List<TransactionItem>>{};
    for (final t in filtered) {
      final key = DateTime(t.date.year, t.date.month, t.date.day);
      map.putIfAbsent(key, () => []).add(t);
    }
    final days = map.keys.toList()..sort((a, b) => b.compareTo(a));
    return days.map((day) {
      final items = map[day]!
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      final spent = items
          .where((t) => !t.isIncome && !t.isReimbursable)
          .fold(0.0, (sum, t) => sum + t.amount);
      final income = items
          .where((t) => t.isIncome)
          .fold(0.0, (sum, t) => sum + t.amount);
      return DayLogGroup(
        day: day,
        totalSpent: spent,
        totalIncome: income,
        items: items,
      );
    }).toList();
  }

  List<MonthBarPoint> yearlyOverview(int year) {
    final budget = baseMonthBudget;
    return List.generate(12, (idx) {
      final m = idx + 1;
      final spent = spentInMonth(DateTime(year, m, 1));
      return MonthBarPoint(month: m, spent: spent, budget: budget);
    });
  }

  Map<String, double> yearlyCategorySpent(int year) {
    final map = <String, double>{};
    for (final t in _transactions) {
      if (t.isIncome || t.isReimbursable || t.date.year != year || t.categoryId == null) continue;
      map[t.categoryId!] = (map[t.categoryId!] ?? 0) + t.amount;
    }
    return map;
  }

  double yearlyTotalSpent(int year) {
    return _transactions
        .where((t) => !t.isIncome && !t.isReimbursable && t.date.year == year)
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  /// Smart quick-add presets derived from your most frequent real expenses.
  List<QuickPreset> get frequentPresets {
    final counts = <String, int>{};
    final latest = <String, TransactionItem>{};
    for (final tx in _transactions) {
      if (tx.isIncome) continue;
      final title = tx.title.trim();
      if (title.isEmpty) continue;
      final key = '${title.toLowerCase()}|${tx.categoryId ?? ''}';
      counts[key] = (counts[key] ?? 0) + 1;
      latest.putIfAbsent(key, () => tx);
    }
    final keys = counts.keys.toList()
      ..sort((a, b) {
        final byCount = counts[b]!.compareTo(counts[a]!);
        if (byCount != 0) return byCount;
        return latest[b]!.date.compareTo(latest[a]!.date);
      });
    return keys.take(4).map((k) {
      final tx = latest[k]!;
      return QuickPreset(
        title: tx.title,
        amount: tx.amount,
        categoryId: tx.categoryId,
        count: counts[k]!,
      );
    }).toList();
  }

  /// Daily expense totals keyed by day-of-month (1..31) for the given month.
  Map<int, double> dailySpentMapForMonth(DateTime month) {
    final map = <int, double>{};
    for (final tx in _transactions) {
      if (tx.isIncome || tx.isReimbursable) continue;
      if (tx.date.year == month.year && tx.date.month == month.month) {
        map[tx.date.day] = (map[tx.date.day] ?? 0) + tx.amount;
      }
    }
    return map;
  }

  List<TransactionItem> transactionsForDay(DateTime day) {
    return _transactions
        .where((t) =>
            t.date.year == day.year &&
            t.date.month == day.month &&
            t.date.day == day.day)
        .toList();
  }

  // ---- True Pace Forecasting & Cumulative Curve ----

  /// Sums active recurring expense rules due strictly later in the cycle.
  double upcomingRecurringExpensesForMonth(DateTime month) {
    final current = now;
    if (month.year != current.year || month.month != current.month) return 0.0;
    final key = periodKey(current);
    return _recurringRules
        .where((r) =>
            r.active &&
            !r.isIncome &&
            r.dayOfMonth > current.day &&
            r.lastAppliedPeriod != key)
        .fold(0.0, (sum, r) => sum + r.amount);
  }

  /// Weekend-vs-weekday daily spending ratio derived from history (clamped 0.6..2.8).
  double get weekendSpendMultiplier {
    final weekdayDays = <String, double>{};
    final weekendDays = <String, double>{};
    for (final tx in _transactions) {
      if (tx.isIncome || tx.isReimbursable) continue;
      final dKey = '${tx.date.year}-${tx.date.month}-${tx.date.day}';
      if (tx.date.weekday >= DateTime.saturday) {
        weekendDays[dKey] = (weekendDays[dKey] ?? 0) + tx.amount;
      } else {
        weekdayDays[dKey] = (weekdayDays[dKey] ?? 0) + tx.amount;
      }
    }
    if (weekdayDays.length < 3 || weekendDays.isEmpty) return 1.0;
    final avgWd =
        weekdayDays.values.fold(0.0, (s, v) => s + v) / weekdayDays.length;
    final avgWe =
        weekendDays.values.fold(0.0, (s, v) => s + v) / weekendDays.length;
    if (avgWd <= 0.01) return 1.0;
    return (avgWe / avgWd).clamp(0.6, 2.8);
  }

  PaceForecast forecastForMonth(DateTime month) {
    final bounds = periodBounds(month);
    final budget = baseMonthBudget + rolloverForMonth(month);
    final spent = spentInMonth(month);
    final remaining = budget - spent;
    final upcoming = upcomingRecurringExpensesForMonth(month);
    final today = DateTime(now.year, now.month, now.day);
    final startDay =
        DateTime(bounds.start.year, bounds.start.month, bounds.start.day);
    final endDay = DateTime(bounds.end.year, bounds.end.month, bounds.end.day);
    final daysLeft = today.isBefore(startDay)
        ? bounds.totalDays
        : (today.isAfter(endDay) ? 0 : endDay.difference(today).inDays + 1);
    final safeDays = math.max(1, daysLeft);
    final recurringAwareDaily = (remaining - upcoming) / safeDays;

    final elapsedDays = today.isBefore(startDay)
        ? 0
        : (today.isAfter(endDay)
            ? bounds.totalDays
            : today.difference(startDay).inDays + 1);
    final avgElapsed = elapsedDays > 0 ? spent / elapsedDays : 0.0;
    final weMult = weekendSpendMultiplier;

    double projectedFutureVariable = 0.0;
    DateTime? runOutDay;
    double running = spent;
    if (daysLeft > 1 && avgElapsed > 0) {
      for (var i = 1; i < daysLeft; i++) {
        final d = today.add(Duration(days: i));
        if (d.isAfter(endDay)) break;
        final isWe = d.weekday >= DateTime.saturday;
        final est = avgElapsed * (isWe ? weMult : 1.0);
        projectedFutureVariable += est;
        running += est;
        if (runOutDay == null && running > budget) {
          runOutDay = d;
        }
      }
    }

    final projectedEnd = remaining - upcoming - projectedFutureVariable;
    return PaceForecast(
      upcomingRecurring: upcoming,
      recurringAwareDailySafe: recurringAwareDaily,
      projectedMonthEndBalance: projectedEnd,
      projectedRunOutDay: runOutDay,
      weekendMultiplier: weMult,
      daysLeft: daysLeft,
    );
  }

  List<PaceCurvePoint> paceCurveForMonth(DateTime month) {
    final bounds = periodBounds(month);
    final totalDays = bounds.totalDays;
    final budget = baseMonthBudget + rolloverForMonth(month);
    final dailyIdeal = totalDays > 0 ? budget / totalDays : 0.0;
    final today = DateTime(now.year, now.month, now.day);
    final txs = transactionsForMonth(month)
        .where((t) => !t.isIncome && !t.isReimbursable)
        .toList();

    final points = <PaceCurvePoint>[];
    double cumulative = 0.0;
    for (var i = 0; i < totalDays; i++) {
      final d = DateTime(bounds.start.year, bounds.start.month, bounds.start.day)
          .add(Duration(days: i));
      final daySpend = txs
          .where((t) =>
              t.date.year == d.year &&
              t.date.month == d.month &&
              t.date.day == d.day)
          .fold(0.0, (s, t) => s + t.amount);
      cumulative += daySpend;
      points.add(
        PaceCurvePoint(
          day: i + 1,
          date: d,
          idealCumulative: dailyIdeal * (i + 1),
          actualCumulative: cumulative,
          isFuture: d.isAfter(today),
        ),
      );
    }
    return points;
  }

  // ---- No-Spend Streaks & Year Heatmap ----

  Map<String, double> yearDailySpendMap(int year) {
    final map = <String, double>{};
    for (final tx in _transactions) {
      if (tx.isIncome || tx.isReimbursable || tx.date.year != year) continue;
      final key =
          '${tx.date.year}-${tx.date.month.toString().padLeft(2, '0')}-${tx.date.day.toString().padLeft(2, '0')}';
      map[key] = (map[key] ?? 0) + tx.amount;
    }
    return map;
  }

  int noSpendDaysInMonth(DateTime month) {
    final today = DateTime(now.year, now.month, now.day);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final daily = dailySpentMapForMonth(month);
    int count = 0;
    for (var d = 1; d <= daysInMonth; d++) {
      final date = DateTime(month.year, month.month, d);
      if (date.isAfter(today)) break;
      if ((daily[d] ?? 0) <= 0.004) count++;
    }
    return count;
  }

  int get currentNoSpendStreak {
    if (_transactions.isEmpty) return 0;
    final spentDays = <String>{};
    for (final tx in _transactions) {
      if (tx.isIncome || tx.isReimbursable) continue;
      spentDays.add('${tx.date.year}-${tx.date.month}-${tx.date.day}');
    }
    final today = DateTime(now.year, now.month, now.day);
    int streak = 0;
    for (var i = 0; i < 365; i++) {
      final d = today.subtract(Duration(days: i));
      final key = '${d.year}-${d.month}-${d.day}';
      if (spentDays.contains(key)) {
        // Allow today to still be open if user hasn't spent yet
        break;
      }
      streak++;
    }
    return streak;
  }

  // ---- Split Bills / IOU Ledger ----

  List<TransactionItem> get pendingSplitTransactions => _transactions
      .where((t) => !t.isIncome && (t.isReimbursable || t.hasUnsettledSplits))
      .toList();

  double get totalOwedToMe {
    double sum = 0.0;
    for (final tx in pendingSplitTransactions) {
      if (tx.splits.isNotEmpty) {
        sum += tx.unsettledSplitTotal;
      } else if (tx.isReimbursable) {
        sum += tx.amount;
      }
    }
    return sum;
  }

  Future<void> settleSplit(String txId, int splitIndex) async {
    final idx = _transactions.indexWhere((t) => t.id == txId);
    if (idx < 0) return;
    final tx = _transactions[idx];
    if (splitIndex < 0 || splitIndex >= tx.splits.length) return;
    final updatedSplits = List<ExpenseSplit>.from(tx.splits);
    final current = updatedSplits[splitIndex];
    updatedSplits[splitIndex] = current.copyWith(settled: !current.settled);
    final allSettled = updatedSplits.every((s) => s.settled);
    await saveTransaction(
      tx.copyWith(
        splits: updatedSplits,
        isReimbursable: allSettled ? false : tx.isReimbursable,
      ),
    );
  }

  Future<void> markTransactionSettled(String txId) async {
    final idx = _transactions.indexWhere((t) => t.id == txId);
    if (idx < 0) return;
    final tx = _transactions[idx];
    final settledSplits = tx.splits.map((s) => s.copyWith(settled: true)).toList();
    await saveTransaction(
      tx.copyWith(
        splits: settledSplits,
        isReimbursable: false,
      ),
    );
  }

  // ---- Wrapped Recap Stats ----

  WrappedStats wrappedStatsForMonth(DateTime month) {
    final txs = transactionsForMonth(month);
    final spent = spentInMonth(month);
    final income = incomeInMonth(month);
    final budget = baseMonthBudget + rolloverForMonth(month);
    final catMap = categorySpentMap(month);
    final label = DateFormat('MMMM yyyy').format(month);
    return _buildWrapped(
      label: label,
      txs: txs,
      totalSpent: spent,
      totalBudget: budget,
      totalIncome: income,
      catMap: catMap,
      noSpendDays: noSpendDaysInMonth(month),
      streak: _longestNoSpendInDays(
        periodBounds(month).start,
        periodBounds(month).end,
      ),
    );
  }

  WrappedStats wrappedStatsForYear(int year) {
    final txs = _transactions.where((t) => t.date.year == year).toList();
    final spent = yearlyTotalSpent(year);
    final income = txs
        .where((t) => t.isIncome)
        .fold(0.0, (s, t) => s + t.amount);
    final budget = baseMonthBudget * 12;
    final catMap = yearlyCategorySpent(year);
    final start = DateTime(year, 1, 1);
    final end = DateTime(year, 12, 31);
    final today = DateTime(now.year, now.month, now.day);
    final effectiveEnd = end.isAfter(today) ? today : end;
    final daily = yearDailySpendMap(year);
    int noSpend = 0;
    for (var d = start;
        !d.isAfter(effectiveEnd);
        d = d.add(const Duration(days: 1))) {
      final key =
          '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
      if ((daily[key] ?? 0) <= 0.004) noSpend++;
    }
    return _buildWrapped(
      label: '$year Wrapped',
      txs: txs,
      totalSpent: spent,
      totalBudget: budget,
      totalIncome: income,
      catMap: catMap,
      noSpendDays: noSpend,
      streak: _longestNoSpendInDays(start, effectiveEnd),
    );
  }

  int _longestNoSpendInDays(DateTime start, DateTime end) {
    final today = DateTime(now.year, now.month, now.day);
    final capEnd = end.isAfter(today) ? today : end;
    final spentDays = <String>{};
    for (final tx in _transactions) {
      if (tx.isIncome || tx.isReimbursable) continue;
      spentDays.add('${tx.date.year}-${tx.date.month}-${tx.date.day}');
    }
    var best = 0;
    var cur = 0;
    for (var d = DateTime(start.year, start.month, start.day);
        !d.isAfter(capEnd);
        d = d.add(const Duration(days: 1))) {
      final k = '${d.year}-${d.month}-${d.day}';
      if (spentDays.contains(k)) {
        cur = 0;
      } else {
        cur++;
        if (cur > best) best = cur;
      }
    }
    return best;
  }

  WrappedStats _buildWrapped({
    required String label,
    required List<TransactionItem> txs,
    required double totalSpent,
    required double totalBudget,
    required double totalIncome,
    required Map<String, double> catMap,
    required int noSpendDays,
    required int streak,
  }) {
    final expenses = txs.where((t) => !t.isIncome && !t.isReimbursable).toList();
    final merchantTotals = <String, double>{};
    TransactionItem? biggest;
    for (final tx in expenses) {
      merchantTotals[tx.title] = (merchantTotals[tx.title] ?? 0) + tx.amount;
      if (biggest == null || tx.amount > biggest.amount) {
        biggest = tx;
      }
    }
    String? topMerchant;
    double topMerchantTotal = 0;
    for (final e in merchantTotals.entries) {
      if (e.value > topMerchantTotal) {
        topMerchant = e.key;
        topMerchantTotal = e.value;
      }
    }
    final topCats = _categories
        .map((c) => MapEntry(c, catMap[c.id] ?? 0.0))
        .where((e) => e.value > 0)
        .toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return WrappedStats(
      periodLabel: label,
      totalSpent: totalSpent,
      totalBudget: totalBudget,
      totalSaved: totalBudget - totalSpent,
      totalIncome: totalIncome,
      entryCount: expenses.length,
      noSpendDays: noSpendDays,
      longestNoSpendStreak: streak,
      topMerchant: topMerchant,
      topMerchantTotal: topMerchantTotal,
      biggestExpense: biggest,
      topCategories: topCats.take(4).toList(),
    );
  }

  // ---- Savings Goals ----

  double get totalGoalsSaved =>
      _savingsGoals.fold(0.0, (sum, g) => sum + g.savedAmount);

  double get totalGoalsTarget =>
      _savingsGoals.fold(0.0, (sum, g) => sum + g.targetAmount);

  Future<void> saveSavingsGoal(SavingsGoal goal) async {
    final idx = _savingsGoals.indexWhere((g) => g.id == goal.id);
    if (idx >= 0) {
      _savingsGoals[idx] = goal;
    } else {
      _savingsGoals.add(goal);
    }
    _sortData();
    notifyListeners();
    await _repo.upsertSavingsGoal(goal);
    _scheduleAutoBackup();
  }

  Future<void> adjustGoalBalance(String goalId, double delta) async {
    final idx = _savingsGoals.indexWhere((g) => g.id == goalId);
    if (idx < 0) return;
    final current = _savingsGoals[idx];
    final nextSaved = math.max(0.0, current.savedAmount + delta);
    await saveSavingsGoal(current.copyWith(savedAmount: nextSaved));
  }

  Future<void> deleteSavingsGoal(String id) async {
    _savingsGoals.removeWhere((g) => g.id == id);
    notifyListeners();
    await _repo.deleteSavingsGoal(id);
    _scheduleAutoBackup();
  }

  // ---- v1.5 Insights: Subscription Radar, Should I Buy?, Merchant Memory, Sankey ----

  List<SubscriptionRadarEntry> get subscriptionRadar =>
      PaceInsights.buildSubscriptionRadar(
        transactions: _transactions,
        recurringRules: _recurringRules,
        now: now,
      );

  double get subscriptionYearlyBleed =>
      subscriptionRadar.fold(0.0, (sum, e) => sum + e.yearlyCost);

  List<MerchantInsight> get merchantMemory => PaceInsights.buildMerchantMemory(
        transactions: _transactions,
        selectedMonth: _selectedMonth,
      );

  MoneyFlowData moneyFlowForMonth(DateTime month) =>
      PaceInsights.buildMoneyFlow(
        monthIncome: incomeInMonth(month),
        monthBudget: baseMonthBudget + rolloverForMonth(month),
        categories: _categories,
        categorySpent: categorySpentMap(month),
        totalGoalsSaved: totalGoalsSaved,
      );

  AffordSimulation simulatePurchase(double amount) {
    final anchor = periodAnchorFor(now);
    final budget = baseMonthBudget + rolloverForMonth(anchor);
    final spent = spentInMonth(anchor);
    final forecast = forecastForMonth(anchor);
    final inferredIncome = incomeInMonth(anchor);
    return PaceInsights.simulatePurchase(
      amount: amount,
      monthBudget: budget,
      monthSpent: spent,
      daysLeft: forecast.daysLeft,
      projectedMonthEnd: forecast.projectedMonthEndBalance,
      hourlyRate: _settings.hourlyRate,
      inferredMonthlyIncome: inferredIncome,
      goals: _savingsGoals,
    );
  }

  // ---- v1.5 Wallets & Net Liquid Cash ----

  Map<String, double> get walletTotals {
    final totals = <String, double>{};
    for (final wallet in _wallets) {
      totals.update(wallet.currencyCode, (value) => value + wallet.balance,
          ifAbsent: () => wallet.balance);
    }
    return totals;
  }

  double get netLiquidCash => walletTotals[_settings.currencyCode] ?? 0;

  Future<void> saveWallet(WalletAccount wallet) async {
    final idx = _wallets.indexWhere((w) => w.id == wallet.id);
    if (idx >= 0) {
      _wallets[idx] = wallet;
    } else {
      _wallets.add(wallet);
    }
    _sortData();
    notifyListeners();
    await _repo.upsertWallet(wallet);
    _scheduleAutoBackup();
  }

  Future<void> deleteWallet(String id) async {
    _wallets.removeWhere((w) => w.id == id);
    notifyListeners();
    await _repo.deleteWallet(id);
    _scheduleAutoBackup();
  }

  Future<void> transferBetweenWallets({
    required String fromId,
    required String toId,
    required double amount,
    double? receivedAmount,
  }) async {
    if (fromId == toId || !amount.isFinite || amount <= 0) return;
    final fromIdx = _wallets.indexWhere((w) => w.id == fromId);
    final toIdx = _wallets.indexWhere((w) => w.id == toId);
    if (fromIdx < 0 || toIdx < 0) return;
    final credit = _wallets[fromIdx].currencyCode == _wallets[toIdx].currencyCode
        ? amount
        : receivedAmount;
    if (credit == null || !credit.isFinite || credit <= 0) return;
    final from = _wallets[fromIdx].copyWith(
      balance: _wallets[fromIdx].balance - amount,
    );
    final to = _wallets[toIdx].copyWith(
      balance: _wallets[toIdx].balance + credit,
    );
    final ledger = activeProfile.id;
    await _repo.saveTransfer(from, to);
    if (ledger != activeProfile.id) return;
    _wallets[fromIdx] = from;
    _wallets[toIdx] = to;
    notifyListeners();
    _scheduleAutoBackup();
  }

  // ---- v1.5 Cooling-Off Vault (48h Impulse Wishlist) ----

  List<CoolingOffItem> get waitingCoolingOffItems =>
      _coolingOffItems.where((i) => i.isWaiting).toList();

  double get totalSavedBySkipping => _coolingOffItems
      .where((i) => i.isSkipped)
      .fold(0.0, (sum, i) => sum + i.amount);

  Future<void> addCoolingOffItem({
    required String title,
    required double amount,
    String? categoryId,
    double hoursOfWork = 0.0,
    int hours = 48,
  }) async {
    final created = now;
    final item = CoolingOffItem(
      id: 'cool_${created.microsecondsSinceEpoch}',
      title: title.trim().isNotEmpty ? title.trim() : 'Impulse item',
      amount: amount,
      categoryId: categoryId,
      hoursOfWork: hoursOfWork,
      createdAt: created,
      expiresAt: created.add(Duration(hours: hours)),
      status: 'waiting',
    );
    _coolingOffItems.insert(0, item);
    _sortData();
    notifyListeners();
    await _repo.upsertCoolingOffItem(item);
    if (_settings.smartCoachEnabled && _settings.coachVaultUnlockEnabled) {
      PacePlatform.scheduleVaultUnlock(
        id: item.id.hashCode.abs() & 0x7FFF,
        triggerAtMs: item.expiresAt.millisecondsSinceEpoch,
        title: '${item.title} ready to decide',
        body:
            '${hours}h cooling-off complete — skip it to bank ${displayMoney(item.amount)}?',
      );
    }
    _scheduleAutoBackup();
  }

  Future<void> skipCoolingOffItem(String id) async {
    final idx = _coolingOffItems.indexWhere((i) => i.id == id);
    if (idx < 0) return;
    final updated = _coolingOffItems[idx].copyWith(status: 'skipped');
    _coolingOffItems[idx] = updated;
    notifyListeners();
    await _repo.upsertCoolingOffItem(updated);
    PacePlatform.cancelVaultUnlock(id.hashCode.abs() & 0x7FFF);
    _scheduleAutoBackup();
  }

  Future<void> buyCoolingOffItem(String id) async {
    final idx = _coolingOffItems.indexWhere((i) => i.id == id);
    if (idx < 0) return;
    final item = _coolingOffItems[idx];
    final updated = item.copyWith(status: 'bought');
    _coolingOffItems[idx] = updated;
    await _repo.upsertCoolingOffItem(updated);
    PacePlatform.cancelVaultUnlock(id.hashCode.abs() & 0x7FFF);
    final catId = item.categoryId ??
        NaturalExpenseParser.guessCategoryId(
          item.title,
          categories: _categories,
          history: _transactions,
        );
    await saveTransaction(
      TransactionItem(
        id: 'tx_cool_${item.id}',
        title: item.title,
        amount: item.amount,
        isIncome: false,
        categoryId: catId,
        date: now,
        note: 'From Cooling-Off Vault',
        createdAt: now,
      ),
    );
  }

  Future<void> deleteCoolingOffItem(String id) async {
    _coolingOffItems.removeWhere((i) => i.id == id);
    notifyListeners();
    await _repo.deleteCoolingOffItem(id);
    PacePlatform.cancelVaultUnlock(id.hashCode.abs() & 0x7FFF);
    _scheduleAutoBackup();
  }

  // ---- v2.1 Smart Coach Recommendations & Actions ----

  List<CoachTip> get coachTips {
    final anchor = periodAnchorFor(now);
    final bounds = periodBounds(anchor);
    final budget = baseMonthBudget + rolloverForMonth(anchor);
    final spent = spentInMonth(anchor);
    final monthTxs = transactionsForMonth(anchor);
    return PaceCoach.generateTips(
      now: now,
      currentBounds: bounds,
      settings: _settings,
      categories: _categories,
      transactions: _transactions,
      monthTransactions: monthTxs,
      recurringRules: _recurringRules,
      goals: _savingsGoals,
      coolingOffItems: _coolingOffItems,
      categorySpent: categorySpentMap(anchor),
      monthBudget: budget,
      monthSpent: spent,
      weekendMultiplier: weekendSpendMultiplier,
      noSpendStreak: currentNoSpendStreak,
      formatMoney: displayMoney,
    );
  }

  CoachTip? get topCoachTip {
    if (!_settings.smartCoachEnabled) return null;
    final tips = coachTips;
    return tips.isNotEmpty ? tips.first : null;
  }

  Future<bool> applyCoachRebalance(CoachTip tip) async {
    final fromId = tip.sourceCategoryId;
    final toId = tip.targetCategoryId;
    final shift = tip.amount ?? 0;
    if (fromId == null || toId == null || shift <= 0) return false;
    final fromIdx = _categories.indexWhere((c) => c.id == fromId);
    final toIdx = _categories.indexWhere((c) => c.id == toId);
    if (fromIdx < 0 || toIdx < 0) return false;
    final fromCat = _categories[fromIdx];
    final toCat = _categories[toIdx];
    if (fromCat.monthlyLimit - shift < 0) return false;

    final updatedFrom = fromCat.copyWith(monthlyLimit: fromCat.monthlyLimit - shift);
    final updatedTo = toCat.copyWith(monthlyLimit: toCat.monthlyLimit + shift);
    _categories[fromIdx] = updatedFrom;
    _categories[toIdx] = updatedTo;
    await _repo.upsertCategory(updatedFrom);
    await _repo.upsertCategory(updatedTo);
    PaceHaptics.saveConfirm();
    notifyListeners();
    _syncWidget();
    _scheduleAutoBackup();
    return true;
  }

  Future<bool> applyCoachGoalSweep(CoachTip tip) async {
    final goalId = tip.goalId;
    final amt = tip.amount ?? 0;
    if (goalId == null || amt <= 0) return false;
    await adjustGoalBalance(goalId, amt);
    await muteCoachTip(tip.key);
    PaceHaptics.milestoneHit();
    return true;
  }

  Future<bool> promoteCoachRecurring(CoachTip tip) async {
    final title = tip.recurringTitle;
    final amt = tip.amount ?? 0;
    if (title == null || title.trim().isEmpty || amt <= 0) return false;
    final rule = RecurringRule(
      id: 'rec_coach_${now.microsecondsSinceEpoch}',
      title: title.trim(),
      amount: amt,
      isIncome: false,
      categoryId: tip.sourceCategoryId,
      dayOfMonth: (tip.recurringDay ?? 1).clamp(1, 28),
      note: 'Promoted by Smart Coach',
      lastAppliedPeriod: periodKey(now),
    );
    await saveRecurringRule(rule);
    await muteCoachTip(tip.key);
    PaceHaptics.saveConfirm();
    return true;
  }

  Future<void> lockNoSpendDay([DateTime? day]) async {
    final key = PaceCoach.dateKey(day ?? now);
    if (_settings.lockedNoSpendDates.contains(key)) return;
    final nextDates = [..._settings.lockedNoSpendDates, key];
    PaceHaptics.milestoneHit();
    await updateSettings(_settings.copyWith(lockedNoSpendDates: nextDates));
  }

  Future<void> muteCoachTip(String key) async {
    if (_settings.mutedCoachTipKeys.contains(key)) return;
    final next = [..._settings.mutedCoachTipKeys, key];
    await updateSettings(_settings.copyWith(mutedCoachTipKeys: next));
  }

  Future<void> resetMutedCoachTips() async {
    await updateSettings(
      _settings.copyWith(
        mutedCoachTipKeys: const [],
        clearLastCoachNotifDate: true,
        coachCategoryCooldowns: const {},
      ),
    );
  }

  // ---- v1.5 Smart Auto-Rules ----

  Future<void> saveSmartRule(SmartRule rule) async {
    final idx = _smartRules.indexWhere((r) => r.id == rule.id);
    if (idx >= 0) {
      _smartRules[idx] = rule;
    } else {
      _smartRules.add(rule);
    }
    notifyListeners();
    await _repo.upsertSmartRule(rule);
    _scheduleAutoBackup();
  }

  Future<void> deleteSmartRule(String id) async {
    _smartRules.removeWhere((r) => r.id == id);
    notifyListeners();
    await _repo.deleteSmartRule(id);
    _scheduleAutoBackup();
  }

  // ---- v1.5 Zero-Knowledge Local Wi-Fi Sync Merge ----

  Future<int> mergeSyncBackup(PaceBackupData remote) async {
    int added = 0;

    final catIds = {for (final c in _categories) c.id};
    for (final c in remote.categories) {
      if (catIds.add(c.id)) {
        _categories.add(c);
        await _repo.upsertCategory(c);
        added++;
      }
    }

    final txIds = {for (final t in _transactions) t.id};
    for (final t in remote.transactions) {
      if (txIds.add(t.id)) {
        _transactions.add(t);
        await _repo.upsertTransaction(t);
        added++;
      }
    }

    final recIds = {for (final r in _recurringRules) r.id};
    for (final r in remote.recurringRules) {
      if (recIds.add(r.id)) {
        _recurringRules.add(r);
        await _repo.upsertRecurringRule(r);
        added++;
      }
    }

    final goalIds = {for (final g in _savingsGoals) g.id};
    for (final g in remote.savingsGoals) {
      if (goalIds.add(g.id)) {
        _savingsGoals.add(g);
        await _repo.upsertSavingsGoal(g);
        added++;
      }
    }

    final walletIds = {for (final w in _wallets) w.id};
    for (final w in remote.wallets) {
      if (walletIds.add(w.id)) {
        _wallets.add(w);
        await _repo.upsertWallet(w);
        added++;
      }
    }

    final coolIds = {for (final i in _coolingOffItems) i.id};
    for (final i in remote.coolingOffItems) {
      if (coolIds.add(i.id)) {
        _coolingOffItems.add(i);
        await _repo.upsertCoolingOffItem(i);
        added++;
      }
    }

    final ruleIds = {for (final r in _smartRules) r.id};
    for (final r in remote.smartRules) {
      if (ruleIds.add(r.id)) {
        _smartRules.add(r);
        await _repo.upsertSmartRule(r);
        added++;
      }
    }

    if (added > 0) {
      _sortData();
      notifyListeners();
      _syncWidget();
      _scheduleAutoBackup();
    }
    return added;
  }

  // ---- Recurring Rules Engine ----

  /// Applies active recurring rules due in the current calendar month (idempotent).
  Future<int> applyDueRecurringRules({bool silent = false}) async {
    final current = now;
    final key = periodKey(current);
    var appliedCount = 0;

    for (var i = 0; i < _recurringRules.length; i++) {
      final rule = _recurringRules[i];
      if (!rule.active) continue;
      if (rule.lastAppliedPeriod == key) continue;
      if (current.day < rule.dayOfMonth) continue;

      final txDate = DateTime(current.year, current.month, rule.dayOfMonth, 9);
      final tx = TransactionItem(
        id: 'rec_tx_${rule.id}_$key',
        title: rule.title,
        amount: rule.amount,
        isIncome: rule.isIncome,
        categoryId: rule.isIncome ? null : rule.categoryId,
        date: txDate,
        note: rule.note.isNotEmpty ? rule.note : 'Recurring',
        createdAt: current,
      );
      final updatedRule = rule.copyWith(lastAppliedPeriod: key);
      _recurringRules[i] = updatedRule;
      _transactions.removeWhere((t) => t.id == tx.id);
      _transactions.insert(0, tx);
      await _repo.upsertTransaction(tx);
      await _repo.upsertRecurringRule(updatedRule);
      appliedCount++;
    }

    if (appliedCount > 0) {
      _sortData();
      if (!silent) {
        notifyListeners();
        _syncWidget();
      }
    }
    return appliedCount;
  }

  Future<void> saveRecurringRule(RecurringRule rule) async {
    final idx = _recurringRules.indexWhere((r) => r.id == rule.id);
    if (idx >= 0) {
      _recurringRules[idx] = rule;
    } else {
      _recurringRules.add(rule);
    }
    _sortData();
    await _repo.upsertRecurringRule(rule);
    await applyDueRecurringRules(silent: true);
    notifyListeners();
    _syncWidget();
  }

  Future<void> deleteRecurringRule(String id) async {
    _recurringRules.removeWhere((r) => r.id == id);
    notifyListeners();
    await _repo.deleteRecurringRule(id);
  }

  // ---- Mutations ----

  Future<void> saveTransaction(TransactionItem item) async {
    final idx = _transactions.indexWhere((t) => t.id == item.id);
    if (idx >= 0) {
      _transactions[idx] = item;
    } else {
      _transactions.insert(0, item);
    }
    _sortData();
    notifyListeners();
    await _repo.upsertTransaction(item);
    _syncWidget();
    _checkCategoryAlert(item);
    _scheduleAutoBackup();
  }

  Future<void> deleteTransaction(String id, {bool keepReceipt = false}) async {
    String? receiptToDelete;
    for (final t in _transactions) {
      if (t.id == id) {
        receiptToDelete = t.receiptPath;
        break;
      }
    }
    _transactions.removeWhere((t) => t.id == id);
    notifyListeners();
    await _repo.deleteTransaction(id);
    if (!keepReceipt) await removeUnusedReceipt(receiptToDelete);
    _syncWidget();
    _scheduleAutoBackup();
  }

  Future<void> removeUnusedReceipt(String? path) async {
    if (path == null || _transactions.any((tx) => tx.receiptPath == path)) {
      return;
    }
    await PaceLocalFiles.deleteReceiptIfExists(path);
  }

  Future<void> restoreTransaction(TransactionItem item) async {
    await saveTransaction(item);
  }

  Future<void> saveCategory(BudgetCategory category) async {
    final idx = _categories.indexWhere((c) => c.id == category.id);
    if (idx >= 0) {
      _categories[idx] = category;
    } else {
      _categories.add(category);
    }
    _sortData();
    notifyListeners();
    await _repo.upsertCategory(category);
    _syncWidget();
  }

  Future<void> deleteCategory(String categoryId) async {
    _categories.removeWhere((c) => c.id == categoryId);
    _transactions = _transactions
        .map((t) =>
            t.categoryId == categoryId ? t.copyWith(clearCategory: true) : t)
        .toList();
    _recurringRules = _recurringRules
        .map((r) =>
            r.categoryId == categoryId ? r.copyWith(clearCategory: true) : r)
        .toList();
    notifyListeners();
    await _repo.deleteCategory(categoryId);
    _syncWidget();
  }

  Future<void> updateSettings(PaceSettings next) async {
    final startChanged = next.monthStartDay != _settings.monthStartDay;
    final reminderChanged =
        next.dailyReminderEnabled != _settings.dailyReminderEnabled ||
            next.dailyReminderHour != _settings.dailyReminderHour ||
            next.dailyReminderMinute != _settings.dailyReminderMinute;
    final livePulseChanged =
        next.livePulseEnabled != _settings.livePulseEnabled;
    final coachChanged =
        next.smartCoachEnabled != _settings.smartCoachEnabled ||
            next.coachMorningBriefEnabled !=
                _settings.coachMorningBriefEnabled ||
            next.coachMorningHour != _settings.coachMorningHour ||
            next.coachMorningMinute != _settings.coachMorningMinute ||
            next.coachWeeklyDigestEnabled !=
                _settings.coachWeeklyDigestEnabled;
    _settings = next;
    PaceHaptics.hapticsEnabled = next.dialHapticsEnabled;
    PaceHaptics.soundTicksEnabled = next.soundTicksEnabled;
    if (startChanged) {
      _selectedMonth = periodAnchorFor(now);
    }
    notifyListeners();
    await _repo.saveSettings(next);
    _syncWidget();
    if (livePulseChanged && !next.livePulseEnabled) {
      PacePlatform.cancelLivePulse();
    }
    if (coachChanged) {
      if (next.smartCoachEnabled && next.coachMorningBriefEnabled) {
        PacePlatform.scheduleMorningBrief(
          hour: next.coachMorningHour,
          minute: next.coachMorningMinute,
        );
      } else {
        PacePlatform.cancelMorningBrief();
      }
      if (next.smartCoachEnabled && next.coachWeeklyDigestEnabled) {
        PacePlatform.scheduleWeeklyDigest();
      } else {
        PacePlatform.cancelWeeklyDigest();
      }
    }
    if (next.geofenceEnabled && _places.isNotEmpty) {
      unawaited(refreshNearbyPlace());
    } else if (!next.geofenceEnabled && _nearbyPlace != null) {
      _nearbyPlace = null;
      notifyListeners();
    }
    if (reminderChanged) {
      if (next.dailyReminderEnabled) {
        PacePlatform.scheduleDailyReminder(
          hour: next.dailyReminderHour,
          minute: next.dailyReminderMinute,
        );
      } else {
        PacePlatform.cancelDailyReminder();
      }
    }
  }

  Future<void> completeOnboarding({
    required String currencyCode,
    double? monthlyBudgetOverride,
    required bool loadSample,
  }) async {
    final nextSettings = _settings.copyWith(
      currencyCode: currencyCode,
      monthlyBudgetOverride: monthlyBudgetOverride,
      clearBudgetOverride: monthlyBudgetOverride == null,
      hasCompletedOnboarding: true,
    );
    _settings = nextSettings;
    if (_categories.isEmpty) {
      _categories = defaultPaceCategories();
      await _repo.replaceAllCategories(_categories);
    }
    if (loadSample) {
      _transactions = buildSampleTransactions(now);
      await _repo.replaceAllTransactions(_transactions);
    }
    _sortData();
    notifyListeners();
    await _repo.saveSettings(nextSettings);
    _syncWidget();
  }

  Future<void> loadSampleData() async {
    _categories = defaultPaceCategories();
    _transactions = buildSampleTransactions(now);
    _recurringRules = [];
    _settings = _settings.copyWith(
      clearBudgetOverride: true,
      hasCompletedOnboarding: true,
    );
    _sortData();
    notifyListeners();
    await _repo.replaceAllCategories(_categories);
    await _repo.replaceAllTransactions(_transactions);
    await _repo.replaceAllRecurringRules(_recurringRules);
    await _repo.saveSettings(_settings);
    _syncWidget();
  }

  Future<void> restoreFromBackup(PaceBackupData backup) async {
    _categories = List.of(backup.categories);
    _transactions = List.of(backup.transactions);
    _recurringRules = List.of(backup.recurringRules);
    _savingsGoals = List.of(backup.savingsGoals);
    _wallets = List.of(backup.wallets);
    _coolingOffItems = List.of(backup.coolingOffItems);
    _smartRules = List.of(backup.smartRules);
    _settings = _settings.copyWith(
      currencyCode: backup.currencyCode,
      monthlyBudgetOverride: backup.monthlyBudgetOverride,
      clearBudgetOverride: backup.monthlyBudgetOverride == null,
      monthStartDay: backup.monthStartDay ?? _settings.monthStartDay,
      rolloverEnabled: backup.rolloverEnabled ?? _settings.rolloverEnabled,
      hourlyRate: backup.hourlyRate ?? _settings.hourlyRate,
      hasCompletedOnboarding: true,
    );
    _selectedMonth = periodAnchorFor(now);
    _sortData();
    notifyListeners();
    await _repo.replaceAllCategories(_categories);
    await _repo.replaceAllTransactions(_transactions);
    await _repo.replaceAllRecurringRules(_recurringRules);
    await _repo.replaceAllSavingsGoals(_savingsGoals);
    await _repo.replaceAllWallets(_wallets);
    await _repo.replaceAllCoolingOffItems(_coolingOffItems);
    await _repo.replaceAllSmartRules(_smartRules);
    await _repo.saveSettings(_settings);
    _syncWidget();
  }

  Future<void> clearAllData() async {
    _transactions = [];
    _recurringRules = [];
    _savingsGoals = [];
    _wallets = [];
    _coolingOffItems = [];
    _smartRules = [];
    _categories = defaultPaceCategories();
    _settings = _settings.copyWith(clearBudgetOverride: true);
    notifyListeners();
    await _repo.replaceAllTransactions(_transactions);
    await _repo.replaceAllRecurringRules(_recurringRules);
    await _repo.replaceAllSavingsGoals(_savingsGoals);
    await _repo.replaceAllWallets(_wallets);
    await _repo.replaceAllCoolingOffItems(_coolingOffItems);
    await _repo.replaceAllSmartRules(_smartRules);
    await _repo.replaceAllCategories(_categories);
    await _repo.saveSettings(_settings);
    _syncWidget();
  }

  // ---- v1.6: Time-Machine Snapshot (Replay Month Day by Day) ----

  ({
    double spent,
    double remaining,
    double progress,
    Map<String, double> categorySpent,
    List<TransactionItem> recent,
  }) snapshotAtDay(DateTime month, DateTime cutoffDay) {
    final endOfDay =
        DateTime(cutoffDay.year, cutoffDay.month, cutoffDay.day, 23, 59, 59, 999);
    final upTo = transactionsForMonth(month)
        .where((t) => !t.date.isAfter(endOfDay))
        .toList();
    final spent = upTo
        .where((t) => !t.isIncome && !t.isReimbursable)
        .fold(0.0, (s, t) => s + t.amount);
    final budget = baseMonthBudget + rolloverForMonth(month);
    final remaining = budget - spent;
    final progress = budget > 0 ? (spent / budget).clamp(0.0, 1.5) : 0.0;
    final catMap = <String, double>{};
    for (final t in upTo) {
      if (t.isIncome || t.isReimbursable || t.categoryId == null) continue;
      catMap[t.categoryId!] = (catMap[t.categoryId!] ?? 0) + t.amount;
    }
    return (
      spent: spent,
      remaining: remaining,
      progress: progress,
      categorySpent: catMap,
      recent: upTo.take(3).toList(),
    );
  }

  // ---- v1.6: No-Buy Challenges Arena ----

  List<NoBuyChallenge> get activeChallenges =>
      _challenges.where((c) => !c.completed).toList();

  double get totalChallengesSaved =>
      _challenges.fold(0.0, (s, c) => s + c.savedSoFar(now));

  Future<void> saveChallenge(NoBuyChallenge challenge) async {
    final idx = _challenges.indexWhere((c) => c.id == challenge.id);
    if (idx >= 0) {
      _challenges[idx] = challenge;
    } else {
      _challenges.insert(0, challenge);
    }
    _sortData();
    notifyListeners();
    await _repo.upsertChallenge(challenge);
  }

  Future<void> logChallengeSlip(String id) async {
    final idx = _challenges.indexWhere((c) => c.id == id);
    if (idx < 0) return;
    final cur = _challenges[idx];
    await saveChallenge(cur.copyWith(slips: cur.slips + 1));
  }

  Future<void> completeChallenge(String id) async {
    final idx = _challenges.indexWhere((c) => c.id == id);
    if (idx < 0) return;
    final cur = _challenges[idx];
    PaceHaptics.milestoneHit();
    await saveChallenge(cur.copyWith(completed: true));
  }

  Future<void> deleteChallenge(String id) async {
    _challenges.removeWhere((c) => c.id == id);
    notifyListeners();
    await _repo.deleteChallenge(id);
  }

  // ---- v1.6: Personal CPI / Inflation Tracker ----

  List<PersonalCpiItem> get personalCpi =>
      PaceInsights.buildPersonalCpi(transactions: _transactions);

  double get averagePersonalInflationPct =>
      PaceInsights.averagePersonalInflationPct(personalCpi);

  // ---- v1.6: Zero-Decision Auto-Budget ----

  List<AutoBudgetRecommendation> autoBudgetRecommendations({
    double targetSavingsPct = 15,
  }) =>
      PaceInsights.computeAutoBudgets(
        categories: _categories,
        transactions: _transactions,
        now: now,
        targetSavingsPct: targetSavingsPct,
      );

  Future<void> applyAutoBudgets(List<AutoBudgetRecommendation> recs) async {
    for (final rec in recs) {
      final idx = _categories.indexWhere((c) => c.id == rec.category.id);
      if (idx >= 0) {
        final updated = _categories[idx].copyWith(
          monthlyLimit: rec.recommendedLimit,
        );
        _categories[idx] = updated;
        await _repo.upsertCategory(updated);
      }
    }
    _settings = _settings.copyWith(clearBudgetOverride: true);
    await _repo.saveSettings(_settings);
    notifyListeners();
    _syncWidget();
  }

  // ---- v1.6: Offline Geofenced Smart Context ----

  Future<void> savePlace(SavedPlace place) async {
    final idx = _places.indexWhere((p) => p.id == place.id);
    if (idx >= 0) {
      _places[idx] = place;
    } else {
      _places.add(place);
    }
    _sortData();
    notifyListeners();
    await _repo.upsertPlace(place);
    if (_settings.geofenceEnabled) {
      unawaited(refreshNearbyPlace());
    }
  }

  Future<void> deletePlace(String id) async {
    _places.removeWhere((p) => p.id == id);
    if (_nearbyPlace?.id == id) _nearbyPlace = null;
    notifyListeners();
    await _repo.deletePlace(id);
  }

  Future<SavedPlace?> refreshNearbyPlace({bool requestPermission = false}) async {
    if (_places.isEmpty) {
      _nearbyPlace = null;
      notifyListeners();
      return null;
    }
    final loc = await PacePlatform.getLastKnownLocation(
      requestIfMissing: requestPermission,
    );
    if (loc == null) return null;
    final match = PaceInsights.matchNearestPlace(
      places: _places,
      lat: loc.lat,
      lng: loc.lng,
    );
    _nearbyPlace = match;
    notifyListeners();
    return match;
  }

  // ---- v1.6: Multi-Profile Household Mode ----

  Future<void> switchToProfile(String profileId) async {
    final target = _profiles.firstWhere(
      (p) => p.id == profileId,
      orElse: () => _profiles.first,
    );
    if (target.id == _settings.activeProfileId) return;
    final nextSettings = _settings.copyWith(activeProfileId: target.id);
    await _repo.saveSettings(nextSettings);
    await _repo.switchProfile(target.dbFileName);
    _nearbyPlace = null;
    _pendingCaptures = [];
    await _loadAllFromRepo(nextSettings, fetchPlatform: false);
    if (_categories.isEmpty) {
      _categories = defaultPaceCategories();
      await _repo.replaceAllCategories(_categories);
      notifyListeners();
    }
  }

  Future<LedgerProfile> createProfile(String name) async {
    final clean = name.trim().isNotEmpty ? name.trim() : 'Shared House';
    final slug = clean
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final id = '${slug.isEmpty ? 'ledger' : slug}_${now.millisecondsSinceEpoch % 10000}';
    final profile = LedgerProfile(id: id, name: clean);
    _profiles = [..._profiles, profile];
    await SqflitePaceRepository.saveProfiles(_profiles);
    notifyListeners();
    return profile;
  }

  Future<void> deleteProfile(String profileId) async {
    if (profileId == 'personal') return;
    _profiles = _profiles.where((p) => p.id != profileId).toList();
    await SqflitePaceRepository.saveProfiles(_profiles);
    if (_settings.activeProfileId == profileId) {
      await switchToProfile('personal');
    } else {
      notifyListeners();
    }
  }

  // ---- v1.6: Custom App Icon Switcher ----

  Future<bool> setAppIcon(AppIconChoice choice) async {
    final ok = await PacePlatform.setAppIcon(choice.aliasClass);
    await updateSettings(_settings.copyWith(activeIconId: choice.id));
    return ok;
  }

  // ---- Alerts & Silent Local Auto-Backup ----

  void _checkCategoryAlert(TransactionItem item) {
    if (item.isIncome || item.categoryId == null) return;
    final cat = categoryById(item.categoryId);
    if (cat == null || cat.monthlyLimit <= 0) return;

    final anchor = periodAnchorFor(item.date);
    final key = periodKey(anchor);
    final spent = spentForCategory(cat.id, anchor);
    final pct = spent / cat.monthlyLimit;
    final currentNow = now;

    if (_settings.paceAlertsEnabled) {
      if (pct >= 1.0) {
        final tag = '$key:${cat.id}:over';
        if (_alertedThresholds.add(tag)) {
          final over = spent - cat.monthlyLimit;
          PacePlatform.showBudgetAlert(
            id: cat.id.hashCode.abs() % 5000 + 2000,
            title: '${cat.name} over budget',
            body:
                'You are ${displayMoney(over)} over your ${displayMoney(cat.monthlyLimit)} limit.',
          );
          _recordCoachNotifCooldown(currentNow, categoryId: cat.id);
          return;
        }
      } else if (pct >= 0.85) {
        final tag = '$key:${cat.id}:near';
        if (_alertedThresholds.add(tag)) {
          final left = cat.monthlyLimit - spent;
          PacePlatform.showBudgetAlert(
            id: cat.id.hashCode.abs() % 5000 + 1000,
            title: '${cat.name} at ${(pct * 100).round()}%',
            body: '${displayMoney(left)} left in ${cat.name} this cycle.',
          );
          _recordCoachNotifCooldown(currentNow, categoryId: cat.id);
          return;
        }
      }
    }

    // Smart Coach burn-velocity proactive nudge (respects quiet hours, daily cap, 48h cooldown)
    if (_settings.smartCoachEnabled &&
        _settings.coachBurnVelocityEnabled &&
        pct >= 0.35 &&
        pct < 0.85 &&
        PaceCoach.canSendProactiveNotification(
          now: currentNow,
          settings: _settings,
          categoryId: cat.id,
        )) {
      final bounds = periodBounds(anchor);
      final totalDays = math.max(1, bounds.totalDays);
      final elapsed = (currentNow.difference(bounds.start).inDays + 1)
          .clamp(1, totalDays);
      final elapsedPct = elapsed / totalDays;
      if (elapsed >= 3 && pct - elapsedPct >= 0.20) {
        final dailyRate = spent / elapsed;
        final daysLeftToDry =
            dailyRate > 0 ? ((cat.monthlyLimit - spent) / dailyRate).floor() : 0;
        final dryDate =
            currentNow.add(Duration(days: math.max(1, daysLeftToDry)));
        PacePlatform.showBudgetAlert(
          id: cat.id.hashCode.abs() % 5000 + 3000,
          title: '${cat.name} burning fast',
          body:
              '${(pct * 100).round()}% used in ${(elapsedPct * 100).round()}% of the cycle — runs dry around ${DateFormat('MMM d').format(dryDate)}.',
        );
        _recordCoachNotifCooldown(currentNow, categoryId: cat.id);
      }
    }
  }

  void _recordCoachNotifCooldown(DateTime currentNow, {String? categoryId}) {
    final nextCooldowns = Map<String, int>.from(_settings.coachCategoryCooldowns);
    if (categoryId != null) {
      nextCooldowns[categoryId] = currentNow.millisecondsSinceEpoch;
    }
    _settings = _settings.copyWith(
      lastCoachNotifDate: PaceCoach.dateKey(currentNow),
      coachCategoryCooldowns: nextCooldowns,
    );
    unawaited(_repo.saveSettings(_settings));
  }

  void _scheduleAutoBackup() {
    if (!_settings.autoBackupEnabled) return;
    _autoBackupTimer?.cancel();
    _autoBackupTimer = Timer(const Duration(seconds: 2), () {
      runAutoBackupNow();
    });
  }

  Future<String?> runAutoBackupNow() async {
    final path = await PaceLocalFiles.writeAutoBackup(
      jsonContent: exportJson(),
      customDir: _settings.autoBackupDir,
    );
    if (path != null) {
      _settings = _settings.copyWith(
        lastAutoBackupAt: now.toIso8601String(),
      );
      await _repo.saveSettings(_settings);
      notifyListeners();
    }
    return path;
  }

  Future<PaceBackupData?> loadLatestAutoBackup() async {
    final raw = await PaceLocalFiles.readLatestAutoBackup(
      customDir: _settings.autoBackupDir,
    );
    if (raw == null || raw.isEmpty) return null;
    return PaceExportHelper.parseJsonBackup(raw);
  }

  // ---- Widget Sync ----

  void _syncWidget() {
    final anchor = periodAnchorFor(now);
    final budget = baseMonthBudget + rolloverForMonth(anchor);
    final spent = spentInMonth(anchor);
    final remaining = budget - spent;
    final isOver = remaining < -0.004;
    final pct = budget > 0 ? ((spent / budget) * 100).round().clamp(0, 100) : 0;

    final end = periodBounds(anchor).end;
    final today = DateTime(now.year, now.month, now.day);
    final daysLeft = math.max(
      1,
      DateTime(end.year, end.month, end.day).difference(today).inDays + 1,
    );
    final daily = remaining / daysLeft;

    final presets = frequentPresets;
    final p1 = presets.isNotEmpty ? presets[0] : null;
    final p2 = presets.length > 1 ? presets[1] : null;

    // 14-day burn-rate sparkline (cumulative daily spending ending today).
    final sparkPoints = <String>[];
    double sparkRunning = 0.0;
    for (var i = 13; i >= 0; i--) {
      final d = today.subtract(Duration(days: i));
      final daySpend = _transactions
          .where((t) =>
              !t.isIncome &&
              !t.isReimbursable &&
              t.date.year == d.year &&
              t.date.month == d.month &&
              t.date.day == d.day)
          .fold(0.0, (s, t) => s + t.amount);
      sparkRunning += daySpend;
      sparkPoints.add(sparkRunning.toStringAsFixed(1));
    }

    PacePlatform.updateWidget(
      monthLabel: DateFormat('MMMM').format(anchor),
      remainingText: displayMoney(remaining.abs()),
      subtitleText: isOver ? 'over this month' : 'left this month',
      dailyText: isOver
          ? '$daysLeft days left'
          : '${displayMoney(daily)} / day · $daysLeft days left',
      progressPercent: pct,
      isOver: isOver,
      preset1Title: p1?.title,
      preset1Amount: p1?.amount,
      preset1CatId: p1?.categoryId,
      preset1Display: p1 != null
          ? '${p1.title.split(' ').first} ${displayMoney(p1.amount)}'
          : null,
      preset2Title: p2?.title,
      preset2Amount: p2?.amount,
      preset2CatId: p2?.categoryId,
      preset2Display: p2 != null
          ? '${p2.title.split(' ').first} ${displayMoney(p2.amount)}'
          : null,
      sparklineCsv: sparkPoints.join(','),
    );

    if (_settings.livePulseEnabled) {
      final pulseTitle = isOver
          ? '${displayMoney(remaining.abs())} over budget'
          : '${displayMoney(daily)} left today';
      final pulseSubtitle = isOver
          ? '${displayMoney(spent)} of ${displayMoney(budget)} spent · $daysLeft ${daysLeft == 1 ? 'day' : 'days'} left'
          : '${displayMoney(remaining)} left this month · $daysLeft ${daysLeft == 1 ? 'day' : 'days'} left';
      PacePlatform.updateLivePulse(
        title: pulseTitle,
        subtitle: pulseSubtitle,
        progressPercent: pct,
      );
    }
  }

  // ---- Export ----

  Future<void> importCsvData({
    required List<BudgetCategory> newCategories,
    required List<TransactionItem> transactions,
  }) async {
    for (final cat in newCategories) {
      _categories.add(cat);
      await _repo.upsertCategory(cat);
    }
    for (final tx in transactions) {
      _transactions.insert(0, tx);
      await _repo.upsertTransaction(tx);
    }
    _sortData();
    notifyListeners();
    _syncWidget();
    _scheduleAutoBackup();
  }

  String exportCsv() => PaceExportHelper.toCsv(_transactions, _categories);

  String exportJson() => PaceExportHelper.toJson(
        _categories,
        _transactions,
        _recurringRules,
        _savingsGoals,
        _settings,
        wallets: _wallets,
        coolingOffItems: _coolingOffItems,
        smartRules: _smartRules,
      );

  // ---- Formatting ----

  String formatMoney(
    double amount, {
    bool forceDecimals = false,
    String? overrideCurrencyCode,
  }) {
    final cur = overrideCurrencyCode != null
        ? CurrencyOption.byCode(overrideCurrencyCode)
        : currency;
    final absVal = amount.abs();
    final isWhole = (absVal - absVal.roundToDouble()).abs() < 0.005;
    final useDecimals =
        forceDecimals ? cur.decimals : (isWhole ? 0 : cur.decimals);

    final fmt = NumberFormat.currency(
      locale: 'en_US',
      symbol: '',
      decimalDigits: useDecimals,
    );
    final numStr = fmt.format(absVal).trim();
    final sign = amount < -0.004 ? '-' : '';
    final sep = cur.spaceAfter ? ' ' : '';
    return '$sign${cur.symbol}$sep$numStr';
  }

  /// Respects privacy blur toggle for on-screen money displays.
  String displayMoney(
    double amount, {
    bool forceDecimals = false,
    String? overrideCurrencyCode,
  }) {
    if (_settings.privacyBlurEnabled) return '••••';
    return formatMoney(
      amount,
      forceDecimals: forceDecimals,
      overrideCurrencyCode: overrideCurrencyCode,
    );
  }
}
