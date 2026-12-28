import 'dart:math' as math;

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../data/pace_database.dart';
import '../models/models.dart';
import '../services/pace_platform.dart';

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

  int get androidSdkInt => _androidSdkInt;

  bool get shouldUseLiquidGlass {
    switch (_settings.glassMode) {
      case GlassMode.on:
        return true;
      case GlassMode.off:
        return false;
      case GlassMode.auto:
        return _androidSdkInt >= 31; // Android 12+
    }
  }

  bool _isReady = false;
  bool get isReady => _isReady;

  List<BudgetCategory> _categories = [];
  List<BudgetCategory> get categories => List.unmodifiable(_categories);

  List<TransactionItem> _transactions = [];
  List<TransactionItem> get transactions => List.unmodifiable(_transactions);

  List<RecurringRule> _recurringRules = [];
  List<RecurringRule> get recurringRules => List.unmodifiable(_recurringRules);

  PaceSettings _settings = const PaceSettings();
  PaceSettings get settings => _settings;

  late DateTime _selectedMonth;
  DateTime get selectedMonth => _selectedMonth;

  CurrencyOption get currency => _settings.currency;
  DateTime get now => _clock();

  Future<void> init() async {
    final results = await Future.wait([
      _repo.loadCategories(),
      _repo.loadTransactions(),
      _repo.loadRecurringRules(),
      _repo.loadSettings(),
      if (_androidSdkInt == 0) PacePlatform.getSdkInt(),
    ]);
    _categories = results[0] as List<BudgetCategory>;
    _transactions = results[1] as List<TransactionItem>;
    _recurringRules = results[2] as List<RecurringRule>;
    _settings = results[3] as PaceSettings;
    if (results.length > 4) {
      _androidSdkInt = results[4] as int;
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
        .where((t) => !t.isIncome)
        .fold(0.0, (sum, t) => sum + t.amount);
    final unused = baseMonthBudget - prevSpent;
    return unused > 0 ? unused : 0.0;
  }

  double get monthRollover => rolloverForMonth(_selectedMonth);

  double get monthBudget => baseMonthBudget + monthRollover;

  double spentInMonth(DateTime month) {
    return transactionsForMonth(month)
        .where((t) => !t.isIncome)
        .fold(0.0, (sum, t) => sum + t.amount);
  }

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
      if (t.isIncome || t.categoryId == null) continue;
      map[t.categoryId!] = (map[t.categoryId!] ?? 0) + t.amount;
    }
    return map;
  }

  double spentForCategory(String categoryId, [DateTime? month]) {
    final target = month ?? _selectedMonth;
    return transactionsForMonth(target)
        .where((t) => !t.isIncome && t.categoryId == categoryId)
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
    DateTime? month,
  }) {
    final targetMonth = month ?? _selectedMonth;
    final q = query.trim().toLowerCase();
    final filtered = transactionsForMonth(targetMonth).where((t) {
      if (categoryId != null && t.categoryId != categoryId) return false;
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
          .where((t) => !t.isIncome)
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
      if (t.isIncome || t.date.year != year || t.categoryId == null) continue;
      map[t.categoryId!] = (map[t.categoryId!] ?? 0) + t.amount;
    }
    return map;
  }

  double yearlyTotalSpent(int year) {
    return _transactions
        .where((t) => !t.isIncome && t.date.year == year)
        .fold(0.0, (sum, t) => sum + t.amount);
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
  }

  Future<void> deleteTransaction(String id) async {
    _transactions.removeWhere((t) => t.id == id);
    notifyListeners();
    await _repo.deleteTransaction(id);
    _syncWidget();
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
    _settings = next;
    if (startChanged) {
      _selectedMonth = periodAnchorFor(now);
    }
    notifyListeners();
    await _repo.saveSettings(next);
    _syncWidget();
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
    _settings = _settings.copyWith(
      currencyCode: backup.currencyCode,
      monthlyBudgetOverride: backup.monthlyBudgetOverride,
      clearBudgetOverride: backup.monthlyBudgetOverride == null,
      monthStartDay: backup.monthStartDay ?? _settings.monthStartDay,
      rolloverEnabled: backup.rolloverEnabled ?? _settings.rolloverEnabled,
      hasCompletedOnboarding: true,
    );
    _selectedMonth = periodAnchorFor(now);
    _sortData();
    notifyListeners();
    await _repo.replaceAllCategories(_categories);
    await _repo.replaceAllTransactions(_transactions);
    await _repo.replaceAllRecurringRules(_recurringRules);
    await _repo.saveSettings(_settings);
    _syncWidget();
  }

  Future<void> clearAllData() async {
    _transactions = [];
    _recurringRules = [];
    _categories = defaultPaceCategories();
    _settings = _settings.copyWith(clearBudgetOverride: true);
    notifyListeners();
    await _repo.replaceAllTransactions(_transactions);
    await _repo.replaceAllRecurringRules(_recurringRules);
    await _repo.replaceAllCategories(_categories);
    await _repo.saveSettings(_settings);
    _syncWidget();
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

    PacePlatform.updateWidget(
      monthLabel: DateFormat('MMMM').format(anchor),
      remainingText: formatMoney(remaining.abs()),
      subtitleText: isOver ? 'over this month' : 'left this month',
      dailyText: isOver
          ? '$daysLeft days left'
          : '${formatMoney(daily)} / day · $daysLeft days left',
      progressPercent: pct,
      isOver: isOver,
    );
  }

  // ---- Export ----

  String exportCsv() => PaceExportHelper.toCsv(_transactions, _categories);

  String exportJson() => PaceExportHelper.toJson(
      _categories, _transactions, _recurringRules, _settings);

  // ---- Formatting ----

  String formatMoney(double amount, {bool forceDecimals = false}) {
    final cur = currency;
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
}
