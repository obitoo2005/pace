import 'dart:convert';

import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:material_ui/material_ui.dart';

import '../models/models.dart';

abstract class PaceRepository {
  Future<List<BudgetCategory>> loadCategories();
  Future<List<TransactionItem>> loadTransactions();
  Future<PaceSettings> loadSettings();

  Future<void> upsertCategory(BudgetCategory category);
  Future<void> deleteCategory(String categoryId);
  Future<void> replaceAllCategories(List<BudgetCategory> categories);

  Future<void> upsertTransaction(TransactionItem transaction);
  Future<void> deleteTransaction(String id);
  Future<void> replaceAllTransactions(List<TransactionItem> transactions);

  Future<void> saveSettings(PaceSettings settings);
  Future<void> clearAllData();
}

class SqflitePaceRepository implements PaceRepository {
  Database? _db;

  static const _kCurrency = 'pace_currency_code';
  static const _kTheme = 'pace_theme_mode';
  static const _kBudgetOverride = 'pace_budget_override';
  static const _kOnboarded = 'pace_onboarded';

  Future<Database> _getDb() async {
    if (_db != null) return _db!;
    final dir = await getDatabasesPath();
    final dbPath = p.join(dir, 'pace_v1.db');
    _db = await openDatabase(
      dbPath,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE categories (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            icon_key TEXT NOT NULL,
            color_key TEXT NOT NULL,
            monthly_limit REAL NOT NULL,
            sort_order INTEGER NOT NULL DEFAULT 0
          )
        ''');
        await db.execute('''
          CREATE TABLE transactions (
            id TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            amount REAL NOT NULL,
            is_income INTEGER NOT NULL DEFAULT 0,
            category_id TEXT,
            date INTEGER NOT NULL,
            note TEXT NOT NULL DEFAULT '',
            created_at INTEGER NOT NULL
          )
        ''');
        await db.execute(
            'CREATE INDEX idx_transactions_date ON transactions(date DESC)');
        await db.execute(
            'CREATE INDEX idx_transactions_cat ON transactions(category_id)');
      },
    );
    return _db!;
  }

  @override
  Future<List<BudgetCategory>> loadCategories() async {
    final db = await _getDb();
    final rows = await db.query('categories', orderBy: 'sort_order ASC, name ASC');
    return rows.map(BudgetCategory.fromMap).toList();
  }

  @override
  Future<List<TransactionItem>> loadTransactions() async {
    final db = await _getDb();
    final rows = await db.query(
      'transactions',
      orderBy: 'date DESC, created_at DESC',
    );
    return rows.map(TransactionItem.fromMap).toList();
  }

  @override
  Future<PaceSettings> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final currencyCode = prefs.getString(_kCurrency) ?? 'USD';
    final themeIndex = prefs.getInt(_kTheme) ?? ThemeMode.system.index;
    final budgetOverride = prefs.containsKey(_kBudgetOverride)
        ? prefs.getDouble(_kBudgetOverride)
        : null;
    final onboarded = prefs.getBool(_kOnboarded) ?? false;
    final mode = themeIndex >= 0 && themeIndex < ThemeMode.values.length
        ? ThemeMode.values[themeIndex]
        : ThemeMode.system;
    return PaceSettings(
      currencyCode: currencyCode,
      themeMode: mode,
      monthlyBudgetOverride: budgetOverride,
      hasCompletedOnboarding: onboarded,
    );
  }

  @override
  Future<void> upsertCategory(BudgetCategory category) async {
    final db = await _getDb();
    await db.insert(
      'categories',
      category.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> deleteCategory(String categoryId) async {
    final db = await _getDb();
    await db.transaction((txn) async {
      await txn.update(
        'transactions',
        {'category_id': null},
        where: 'category_id = ?',
        whereArgs: [categoryId],
      );
      await txn.delete(
        'categories',
        where: 'id = ?',
        whereArgs: [categoryId],
      );
    });
  }

  @override
  Future<void> replaceAllCategories(List<BudgetCategory> categories) async {
    final db = await _getDb();
    await db.transaction((txn) async {
      await txn.delete('categories');
      for (final c in categories) {
        await txn.insert('categories', c.toMap());
      }
    });
  }

  @override
  Future<void> upsertTransaction(TransactionItem transaction) async {
    final db = await _getDb();
    await db.insert(
      'transactions',
      transaction.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> deleteTransaction(String id) async {
    final db = await _getDb();
    await db.delete('transactions', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<void> replaceAllTransactions(
      List<TransactionItem> transactions) async {
    final db = await _getDb();
    await db.transaction((txn) async {
      await txn.delete('transactions');
      for (final t in transactions) {
        await txn.insert('transactions', t.toMap());
      }
    });
  }

  @override
  Future<void> saveSettings(PaceSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kCurrency, settings.currencyCode);
    await prefs.setInt(_kTheme, settings.themeMode.index);
    await prefs.setBool(_kOnboarded, settings.hasCompletedOnboarding);
    if (settings.monthlyBudgetOverride != null) {
      await prefs.setDouble(_kBudgetOverride, settings.monthlyBudgetOverride!);
    } else {
      await prefs.remove(_kBudgetOverride);
    }
  }

  @override
  Future<void> clearAllData() async {
    final db = await _getDb();
    await db.transaction((txn) async {
      await txn.delete('transactions');
      await txn.delete('categories');
    });
  }
}

class MemoryPaceRepository implements PaceRepository {
  MemoryPaceRepository({
    List<BudgetCategory>? initialCategories,
    List<TransactionItem>? initialTransactions,
    PaceSettings? initialSettings,
  })  : _categories = List.of(initialCategories ?? []),
        _transactions = List.of(initialTransactions ?? []),
        _settings = initialSettings ?? const PaceSettings();

  List<BudgetCategory> _categories;
  List<TransactionItem> _transactions;
  PaceSettings _settings;

  @override
  Future<List<BudgetCategory>> loadCategories() async => List.of(_categories);

  @override
  Future<List<TransactionItem>> loadTransactions() async =>
      List.of(_transactions);

  @override
  Future<PaceSettings> loadSettings() async => _settings;

  @override
  Future<void> upsertCategory(BudgetCategory category) async {
    final i = _categories.indexWhere((c) => c.id == category.id);
    if (i >= 0) {
      _categories[i] = category;
    } else {
      _categories.add(category);
    }
  }

  @override
  Future<void> deleteCategory(String categoryId) async {
    _categories.removeWhere((c) => c.id == categoryId);
    _transactions = _transactions
        .map((t) =>
            t.categoryId == categoryId ? t.copyWith(clearCategory: true) : t)
        .toList();
  }

  @override
  Future<void> replaceAllCategories(List<BudgetCategory> categories) async {
    _categories = List.of(categories);
  }

  @override
  Future<void> upsertTransaction(TransactionItem transaction) async {
    final i = _transactions.indexWhere((t) => t.id == transaction.id);
    if (i >= 0) {
      _transactions[i] = transaction;
    } else {
      _transactions.insert(0, transaction);
    }
  }

  @override
  Future<void> deleteTransaction(String id) async {
    _transactions.removeWhere((t) => t.id == id);
  }

  @override
  Future<void> replaceAllTransactions(
      List<TransactionItem> transactions) async {
    _transactions = List.of(transactions);
  }

  @override
  Future<void> saveSettings(PaceSettings settings) async {
    _settings = settings;
  }

  @override
  Future<void> clearAllData() async {
    _categories.clear();
    _transactions.clear();
  }
}

class PaceExportHelper {
  static String toCsv(
    List<TransactionItem> transactions,
    List<BudgetCategory> categories,
  ) {
    final catMap = {for (final c in categories) c.id: c.name};
    final dateFmt = DateFormat('yyyy-MM-dd');
    final buf = StringBuffer('date,type,title,category,amount,note\n');
    for (final t in transactions) {
      final type = t.isIncome ? 'income' : 'expense';
      final cat = t.categoryId != null ? (catMap[t.categoryId] ?? '') : '';
      buf.writeln([
        dateFmt.format(t.date),
        type,
        _csvEscape(t.title),
        _csvEscape(cat),
        t.amount.toStringAsFixed(2),
        _csvEscape(t.note),
      ].join(','));
    }
    return buf.toString();
  }

  static String toJson(
    List<BudgetCategory> categories,
    List<TransactionItem> transactions,
    PaceSettings settings,
  ) {
    return const JsonEncoder.withIndent('  ').convert({
      'app': 'Pace',
      'version': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'currencyCode': settings.currencyCode,
      'monthlyBudgetOverride': settings.monthlyBudgetOverride,
      'categories': categories.map((c) => c.toMap()).toList(),
      'transactions': transactions.map((t) => t.toMap()).toList(),
    });
  }

  static String _csvEscape(String value) {
    if (value.contains(',') || value.contains('"') || value.contains('\n')) {
      return '"${value.replaceAll('"', '""')}"';
    }
    return value;
  }
}

List<BudgetCategory> defaultPaceCategories() => const [
      BudgetCategory(
        id: 'cat_bills',
        name: 'Bills & Rent',
        iconKey: 'bills',
        colorKey: 'lavender',
        monthlyLimit: 900,
        sortOrder: 0,
      ),
      BudgetCategory(
        id: 'cat_groceries',
        name: 'Groceries',
        iconKey: 'groceries',
        colorKey: 'sage',
        monthlyLimit: 550,
        sortOrder: 1,
      ),
      BudgetCategory(
        id: 'cat_dining',
        name: 'Dining Out',
        iconKey: 'dining',
        colorKey: 'butter',
        monthlyLimit: 250,
        sortOrder: 2,
      ),
      BudgetCategory(
        id: 'cat_transport',
        name: 'Transport',
        iconKey: 'transport',
        colorKey: 'blue',
        monthlyLimit: 200,
        sortOrder: 3,
      ),
      BudgetCategory(
        id: 'cat_fun',
        name: 'Fun & Shopping',
        iconKey: 'shopping',
        colorKey: 'peach',
        monthlyLimit: 500,
        sortOrder: 4,
      ),
    ];

List<TransactionItem> buildSampleTransactions(DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  DateTime d(int daysAgo, [int hour = 12]) {
    final candidate = today.subtract(Duration(days: daysAgo));
    // Clamp inside current month when possible so current-month summary looks rich.
    if (candidate.month == now.month && candidate.year == now.year) {
      return DateTime(candidate.year, candidate.month, candidate.day, hour);
    }
    return DateTime(now.year, now.month, 1, hour);
  }

  return [
    TransactionItem(
      id: 'sample_1',
      title: 'Whole Foods',
      amount: 64.20,
      isIncome: false,
      categoryId: 'cat_groceries',
      date: d(0, 17),
      note: 'Weekly fresh produce',
      createdAt: d(0, 17),
    ),
    TransactionItem(
      id: 'sample_2',
      title: 'Blue Bottle',
      amount: 6.50,
      isIncome: false,
      categoryId: 'cat_dining',
      date: d(0, 10),
      note: 'Iced latte',
      createdAt: d(0, 10),
    ),
    TransactionItem(
      id: 'sample_3',
      title: 'City Metro',
      amount: 2.75,
      isIncome: false,
      categoryId: 'cat_transport',
      date: d(0, 8),
      createdAt: d(0, 8),
    ),
    TransactionItem(
      id: 'sample_4',
      title: "Trader Joe's",
      amount: 34.00,
      isIncome: false,
      categoryId: 'cat_groceries',
      date: d(1, 18),
      createdAt: d(1, 18),
    ),
    TransactionItem(
      id: 'sample_5',
      title: 'Shell Fuel',
      amount: 14.00,
      isIncome: false,
      categoryId: 'cat_transport',
      date: d(1, 13),
      createdAt: d(1, 13),
    ),
    TransactionItem(
      id: 'sample_6',
      title: 'Electric Bill',
      amount: 112.00,
      isIncome: false,
      categoryId: 'cat_bills',
      date: d(2, 11),
      createdAt: d(2, 11),
    ),
    TransactionItem(
      id: 'sample_7',
      title: 'Apartment Rent',
      amount: 688.00,
      isIncome: false,
      categoryId: 'cat_bills',
      date: DateTime(now.year, now.month, 1, 9),
      createdAt: DateTime(now.year, now.month, 1, 9),
    ),
    TransactionItem(
      id: 'sample_8',
      title: 'Market Pantry Run',
      amount: 261.80,
      isIncome: false,
      categoryId: 'cat_groceries',
      date: d(4, 16),
      createdAt: d(4, 16),
    ),
    TransactionItem(
      id: 'sample_9',
      title: 'Pasta Night',
      amount: 173.50,
      isIncome: false,
      categoryId: 'cat_dining',
      date: d(5, 20),
      createdAt: d(5, 20),
    ),
    TransactionItem(
      id: 'sample_10',
      title: 'Monthly Transit Pass',
      amount: 103.25,
      isIncome: false,
      categoryId: 'cat_transport',
      date: DateTime(now.year, now.month, 2, 9),
      createdAt: DateTime(now.year, now.month, 2, 9),
    ),
    TransactionItem(
      id: 'sample_11',
      title: 'Books & Desk Lamp',
      amount: 120.00,
      isIncome: false,
      categoryId: 'cat_fun',
      date: d(3, 15),
      createdAt: d(3, 15),
    ),
  ];
}
