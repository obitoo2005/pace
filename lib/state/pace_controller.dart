import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../data/pace_database.dart';
import '../models/models.dart';

class PaceController extends ChangeNotifier {
  PaceController({
    PaceRepository? repository,
    DateTime Function()? clock,
  })  : _repo = repository ?? SqflitePaceRepository(),
        _clock = clock ?? DateTime.now {
    final now = _clock();
    _selectedMonth = DateTime(now.year, now.month, 1);
  }

  final PaceRepository _repo;
  final DateTime Function() _clock;

  bool _isReady = false;
  bool get isReady => _isReady;

  List<BudgetCategory> _categories = [];
  List<BudgetCategory> get categories => List.unmodifiable(_categories);

  List<TransactionItem> _transactions = [];
  List<TransactionItem> get transactions => List.unmodifiable(_transactions);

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
      _repo.loadSettings(),
    ]);
    _categories = results[0] as List<BudgetCategory>;
    _transactions = results[1] as List<TransactionItem>;
    _settings = results[2] as PaceSettings;

    // Always ensure at least default categories exist if user has already onboarded
    // and didn't intentionally clear them, or seed defaults cleanly on first load.
    if (_categories.isEmpty && !_settings.hasCompletedOnboarding) {
      _categories = defaultPaceCategories();
      await _repo.replaceAllCategories(_categories);
    }

    _sortData();
    _isReady = true;
    notifyListeners();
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
  }

  // ---- Navigation & Filters ----

  void setMonth(DateTime month) {
    _selectedMonth = DateTime(month.year, month.month, 1);
    notifyListeners();
  }

  void shiftMonth(int delta) {
    _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month + delta, 1);
    notifyListeners();
  }

  // ---- Budget Math ----

  bool _isInMonth(DateTime d, DateTime m) =>
      d.year == m.year && d.month == m.month;

  List<TransactionItem> transactionsForMonth(DateTime month) {
    return _transactions.where((t) => _isInMonth(t.date, month)).toList();
  }

  double get categoryBudgetSum =>
      _categories.fold(0.0, (sum, c) => sum + c.monthlyLimit);

  double get monthBudget =>
      _settings.monthlyBudgetOverride ?? categoryBudgetSum;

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

  int get daysInSelectedMonth =>
      DateTime(_selectedMonth.year, _selectedMonth.month + 1, 0).day;

  bool get isCurrentMonth => _isInMonth(_selectedMonth, now);
  bool get isPastMonth {
    final currentStart = DateTime(now.year, now.month, 1);
    return _selectedMonth.isBefore(currentStart);
  }

  bool get isFutureMonth {
    final currentStart = DateTime(now.year, now.month, 1);
    return _selectedMonth.isAfter(currentStart);
  }

  /// Days remaining including today (for current month), full month days for future, 0 for past.
  int get daysLeftInSelectedMonth {
    if (isPastMonth) return 0;
    if (isFutureMonth) return daysInSelectedMonth;
    return math.max(1, daysInSelectedMonth - now.day + 1);
  }

  double get dailySafeToSpend {
    final days = daysLeftInSelectedMonth;
    if (days <= 0) return 0;
    return monthRemaining / days;
  }

  double get avgDailySpend {
    final elapsed = isCurrentMonth
        ? math.max(1, now.day)
        : (isPastMonth ? daysInSelectedMonth : 1);
    return monthSpent / elapsed;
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

  /// Categories ordered nicely for Home preview (most active first, max 3).
  List<BudgetCategory> get homeTopCategories {
    final spent = categorySpentMap(_selectedMonth);
    final sorted = List<BudgetCategory>.of(_categories);
    // Prefer non-rent variable categories first if spending exists, else sort by spent descending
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
      final items = map[day]!..sort((a, b) => b.createdAt.compareTo(a.createdAt));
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
    final budget = monthBudget;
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
  }

  Future<void> deleteTransaction(String id) async {
    _transactions.removeWhere((t) => t.id == id);
    notifyListeners();
    await _repo.deleteTransaction(id);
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
  }

  Future<void> deleteCategory(String categoryId) async {
    _categories.removeWhere((c) => c.id == categoryId);
    _transactions = _transactions
        .map((t) =>
            t.categoryId == categoryId ? t.copyWith(clearCategory: true) : t)
        .toList();
    notifyListeners();
    await _repo.deleteCategory(categoryId);
  }

  Future<void> updateSettings(PaceSettings next) async {
    _settings = next;
    notifyListeners();
    await _repo.saveSettings(next);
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
  }

  Future<void> loadSampleData() async {
    _categories = defaultPaceCategories();
    _transactions = buildSampleTransactions(now);
    _settings = _settings.copyWith(
      clearBudgetOverride: true,
      hasCompletedOnboarding: true,
    );
    _sortData();
    notifyListeners();
    await _repo.replaceAllCategories(_categories);
    await _repo.replaceAllTransactions(_transactions);
    await _repo.saveSettings(_settings);
  }

  Future<void> clearAllData() async {
    _transactions = [];
    _categories = defaultPaceCategories();
    _settings = _settings.copyWith(clearBudgetOverride: true);
    notifyListeners();
    await _repo.replaceAllTransactions(_transactions);
    await _repo.replaceAllCategories(_categories);
    await _repo.saveSettings(_settings);
  }

  // ---- Export ----

  String exportCsv() => PaceExportHelper.toCsv(_transactions, _categories);

  String exportJson() =>
      PaceExportHelper.toJson(_categories, _transactions, _settings);

  // ---- Formatting ----

  String formatMoney(double amount, {bool forceDecimals = false}) {
    final cur = currency;
    final absVal = amount.abs();
    final isWhole = (absVal - absVal.roundToDouble()).abs() < 0.005;
    final useDecimals = forceDecimals
        ? cur.decimals
        : (isWhole ? 0 : cur.decimals);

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
