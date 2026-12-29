import 'dart:convert';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../models/models.dart';

abstract class PaceRepository {
  Future<List<BudgetCategory>> loadCategories();
  Future<List<TransactionItem>> loadTransactions();
  Future<List<RecurringRule>> loadRecurringRules();
  Future<List<SavingsGoal>> loadSavingsGoals();
  Future<PaceSettings> loadSettings();

  Future<void> upsertCategory(BudgetCategory category);
  Future<void> deleteCategory(String categoryId);
  Future<void> replaceAllCategories(List<BudgetCategory> categories);

  Future<void> upsertTransaction(TransactionItem transaction);
  Future<void> deleteTransaction(String id);
  Future<void> replaceAllTransactions(List<TransactionItem> transactions);

  Future<void> upsertRecurringRule(RecurringRule rule);
  Future<void> deleteRecurringRule(String id);
  Future<void> replaceAllRecurringRules(List<RecurringRule> rules);

  Future<void> upsertSavingsGoal(SavingsGoal goal);
  Future<void> deleteSavingsGoal(String id);
  Future<void> replaceAllSavingsGoals(List<SavingsGoal> goals);

  Future<List<WalletAccount>> loadWallets();
  Future<void> upsertWallet(WalletAccount wallet);
  Future<void> saveTransfer(WalletAccount from, WalletAccount to);
  Future<void> deleteWallet(String id);
  Future<void> replaceAllWallets(List<WalletAccount> wallets);

  Future<List<CoolingOffItem>> loadCoolingOffItems();
  Future<void> upsertCoolingOffItem(CoolingOffItem item);
  Future<void> deleteCoolingOffItem(String id);
  Future<void> replaceAllCoolingOffItems(List<CoolingOffItem> items);

  Future<List<SmartRule>> loadSmartRules();
  Future<void> upsertSmartRule(SmartRule rule);
  Future<void> deleteSmartRule(String id);
  Future<void> replaceAllSmartRules(List<SmartRule> rules);

  Future<List<NoBuyChallenge>> loadChallenges();
  Future<void> upsertChallenge(NoBuyChallenge challenge);
  Future<void> deleteChallenge(String id);
  Future<void> replaceAllChallenges(List<NoBuyChallenge> challenges);

  Future<List<SavedPlace>> loadPlaces();
  Future<void> upsertPlace(SavedPlace place);
  Future<void> deletePlace(String id);
  Future<void> replaceAllPlaces(List<SavedPlace> places);

  Future<void> switchProfile(String dbFileName);

  Future<void> saveSettings(PaceSettings settings);
  Future<void> clearAllData();
}

class SqflitePaceRepository implements PaceRepository {
  Database? _db;
  String _dbFileName = 'pace_v1.db';

  static const _kCurrency = 'pace_currency_code';
  static const _kTheme = 'pace_theme_mode';
  static const _kBudgetOverride = 'pace_budget_override';
  static const _kOnboarded = 'pace_onboarded';
  static const _kMonthStartDay = 'pace_month_start_day';
  static const _kRollover = 'pace_rollover_enabled';
  static const _kDynamicColor = 'pace_dynamic_color_enabled';
  static const _kBiometric = 'pace_biometric_lock';
  static const _kPaceAlerts = 'pace_alerts_enabled';
  static const _kDailyReminder = 'pace_daily_reminder_enabled';
  static const _kDailyReminderHour = 'pace_daily_reminder_hour';
  static const _kDailyReminderMinute = 'pace_daily_reminder_minute';
  static const _kAutoBackup = 'pace_auto_backup_enabled';
  static const _kAutoBackupDir = 'pace_auto_backup_dir';
  static const _kLastAutoBackup = 'pace_last_auto_backup_at';
  static const _kAutoCapture = 'pace_auto_capture_enabled';
  static const _kTravelMode = 'pace_travel_mode_enabled';
  static const _kTravelCurrency = 'pace_travel_currency_code';
  static const _kTravelRate = 'pace_travel_exchange_rate';
  static const _kPrivacyBlur = 'pace_privacy_blur_enabled';
  static const _kShakeToBlur = 'pace_shake_to_blur_enabled';
  static const _kHourlyRate = 'pace_hourly_rate';
  static const _kLivePulse = 'pace_live_pulse_enabled';
  static const _kDialHaptics = 'pace_dial_haptics_enabled';
  static const _kSoundTicks = 'pace_sound_ticks_enabled';
  static const _kActiveIcon = 'pace_active_icon_id';
  static const _kGeofence = 'pace_geofence_enabled';
  static const _kActiveProfile = 'pace_active_profile_id';
  static const _kProfilesJson = 'pace_profiles_json';
  static const _kSmartCoach = 'pace_smart_coach_enabled';
  static const _kCoachMorning = 'pace_coach_morning_enabled';
  static const _kCoachMorningHour = 'pace_coach_morning_hour';
  static const _kCoachMorningMinute = 'pace_coach_morning_minute';
  static const _kCoachBurnVelocity = 'pace_coach_burn_velocity_enabled';
  static const _kCoachWeekend = 'pace_coach_weekend_enabled';
  static const _kCoachBill = 'pace_coach_bill_enabled';
  static const _kCoachVault = 'pace_coach_vault_enabled';
  static const _kCoachStreak = 'pace_coach_streak_enabled';
  static const _kCoachDigest = 'pace_coach_digest_enabled';
  static const _kCoachQuietStart = 'pace_coach_quiet_start';
  static const _kCoachQuietEnd = 'pace_coach_quiet_end';
  static const _kCoachMuted = 'pace_coach_muted_keys';
  static const _kCoachLockedNoSpend = 'pace_coach_locked_no_spend';
  static const _kCoachLastNotifDate = 'pace_coach_last_notif_date';
  static const _kCoachCooldowns = 'pace_coach_cooldowns_json';

  static Future<List<LedgerProfile>> loadProfiles() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kProfilesJson);
    if (raw == null || raw.isEmpty) {
      return const [LedgerProfile(id: 'personal', name: 'Personal')];
    }
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      final parsed = list
          .whereType<Map>()
          .map((m) => LedgerProfile.fromMap(m.cast<String, Object?>()))
          .toList();
      if (parsed.isEmpty) {
        return const [LedgerProfile(id: 'personal', name: 'Personal')];
      }
      return parsed;
    } catch (_) {
      return const [LedgerProfile(id: 'personal', name: 'Personal')];
    }
  }

  static Future<void> saveProfiles(List<LedgerProfile> profiles) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kProfilesJson,
      jsonEncode(profiles.map((p) => p.toMap()).toList()),
    );
  }

  Future<void> _createV7Tables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS no_buy_challenges (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        target_days INTEGER NOT NULL,
        daily_savings REAL NOT NULL DEFAULT 0,
        started_at INTEGER NOT NULL,
        slips INTEGER NOT NULL DEFAULT 0,
        completed INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS saved_places (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        lat REAL NOT NULL,
        lng REAL NOT NULL,
        radius_m REAL NOT NULL DEFAULT 180,
        default_amount REAL NOT NULL DEFAULT 0,
        category_id TEXT
      )
    ''');
  }

  @override
  Future<void> switchProfile(String dbFileName) async {
    if (_dbFileName == dbFileName && _db != null) return;
    await _db?.close();
    _db = null;
    _dbFileName = dbFileName;
  }

  Future<void> _createV6Tables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS wallets (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        balance REAL NOT NULL DEFAULT 0,
        currency_code TEXT NOT NULL DEFAULT 'USD',
        color_key TEXT NOT NULL DEFAULT 'sage',
        icon_key TEXT NOT NULL DEFAULT 'savings',
        sort_order INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS cooling_off (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        amount REAL NOT NULL,
        category_id TEXT,
        hours_of_work REAL NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL,
        expires_at INTEGER NOT NULL,
        status TEXT NOT NULL DEFAULT 'waiting'
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS smart_rules (
        id TEXT PRIMARY KEY,
        pattern TEXT NOT NULL DEFAULT '',
        category_id TEXT,
        action TEXT NOT NULL DEFAULT 'tag',
        max_amount REAL,
        active INTEGER NOT NULL DEFAULT 1
      )
    ''');
  }

  Future<void> _createRecurringTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS recurring_rules (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        amount REAL NOT NULL,
        is_income INTEGER NOT NULL DEFAULT 0,
        category_id TEXT,
        day_of_month INTEGER NOT NULL DEFAULT 1,
        note TEXT NOT NULL DEFAULT '',
        active INTEGER NOT NULL DEFAULT 1,
        last_applied_period TEXT
      )
    ''');
  }

  Future<void> _createGoalsTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS savings_goals (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        target_amount REAL NOT NULL,
        saved_amount REAL NOT NULL DEFAULT 0,
        icon_key TEXT NOT NULL DEFAULT 'savings',
        color_key TEXT NOT NULL DEFAULT 'sage',
        sort_order INTEGER NOT NULL DEFAULT 0
      )
    ''');
  }

  Future<Database> _getDb() async {
    if (_db != null) return _db!;
    final dir = await getDatabasesPath();
    final dbPath = p.join(dir, _dbFileName);
    _db = await openDatabase(
      dbPath,
      version: 7,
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
            receipt_path TEXT,
            is_reimbursable INTEGER NOT NULL DEFAULT 0,
            splits_json TEXT,
            original_currency TEXT,
            original_amount REAL,
            wallet_id TEXT,
            created_at INTEGER NOT NULL
          )
        ''');
        await db.execute(
            'CREATE INDEX idx_transactions_date ON transactions(date DESC)');
        await db.execute(
            'CREATE INDEX idx_transactions_cat ON transactions(category_id)');
        await _createRecurringTable(db);
        await _createGoalsTable(db);
        await _createV6Tables(db);
        await _createV7Tables(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _createRecurringTable(db);
        }
        if (oldVersion < 3) {
          final cols = await db.rawQuery('PRAGMA table_info(transactions)');
          final hasReceipt =
              cols.any((c) => c['name'] == 'receipt_path');
          if (!hasReceipt) {
            await db.execute(
                'ALTER TABLE transactions ADD COLUMN receipt_path TEXT');
          }
          await _createGoalsTable(db);
        }
        if (oldVersion < 4) {
          final cols = await db.rawQuery('PRAGMA table_info(transactions)');
          final hasReimb =
              cols.any((c) => c['name'] == 'is_reimbursable');
          if (!hasReimb) {
            await db.execute(
                'ALTER TABLE transactions ADD COLUMN is_reimbursable INTEGER NOT NULL DEFAULT 0');
          }
        }
        if (oldVersion < 5) {
          final cols = await db.rawQuery('PRAGMA table_info(transactions)');
          if (!cols.any((c) => c['name'] == 'splits_json')) {
            await db.execute(
                'ALTER TABLE transactions ADD COLUMN splits_json TEXT');
          }
          if (!cols.any((c) => c['name'] == 'original_currency')) {
            await db.execute(
                'ALTER TABLE transactions ADD COLUMN original_currency TEXT');
          }
          if (!cols.any((c) => c['name'] == 'original_amount')) {
            await db.execute(
                'ALTER TABLE transactions ADD COLUMN original_amount REAL');
          }
        }
        if (oldVersion < 6) {
          final cols = await db.rawQuery('PRAGMA table_info(transactions)');
          if (!cols.any((c) => c['name'] == 'wallet_id')) {
            await db.execute(
                'ALTER TABLE transactions ADD COLUMN wallet_id TEXT');
          }
          await _createV6Tables(db);
        }
        if (oldVersion < 7) {
          await _createV7Tables(db);
        }
      },
    );
    return _db!;
  }

  @override
  Future<List<BudgetCategory>> loadCategories() async {
    final db = await _getDb();
    final rows =
        await db.query('categories', orderBy: 'sort_order ASC, name ASC');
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
  Future<List<RecurringRule>> loadRecurringRules() async {
    final db = await _getDb();
    final rows = await db.query(
      'recurring_rules',
      orderBy: 'day_of_month ASC, title ASC',
    );
    return rows.map(RecurringRule.fromMap).toList();
  }

  @override
  Future<List<SavingsGoal>> loadSavingsGoals() async {
    final db = await _getDb();
    final rows = await db.query(
      'savings_goals',
      orderBy: 'sort_order ASC, name ASC',
    );
    return rows.map(SavingsGoal.fromMap).toList();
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
    final monthStartDay = (prefs.getInt(_kMonthStartDay) ?? 1).clamp(1, 28);
    final rollover = prefs.getBool(_kRollover) ?? false;
    final dynamicColor = prefs.getBool(_kDynamicColor) ?? false;
    final biometric = prefs.getBool(_kBiometric) ?? false;
    final paceAlerts = prefs.getBool(_kPaceAlerts) ?? false;
    final dailyReminder = prefs.getBool(_kDailyReminder) ?? false;
    final reminderHour = (prefs.getInt(_kDailyReminderHour) ?? 21).clamp(0, 23);
    final reminderMin = (prefs.getInt(_kDailyReminderMinute) ?? 0).clamp(0, 59);
    final autoBackup = prefs.getBool(_kAutoBackup) ?? false;
    final autoBackupDir = prefs.getString(_kAutoBackupDir);
    final lastAutoBackupAt = prefs.getString(_kLastAutoBackup);
    final autoCapture = prefs.getBool(_kAutoCapture) ?? false;
    final travelMode = prefs.getBool(_kTravelMode) ?? false;
    final travelCurrency = prefs.getString(_kTravelCurrency) ?? 'EUR';
    final travelRate = prefs.getDouble(_kTravelRate) ?? 1.08;
    final privacyBlur = prefs.getBool(_kPrivacyBlur) ?? false;
    final shakeToBlur = prefs.getBool(_kShakeToBlur) ?? true;
    final hourlyRate = prefs.containsKey(_kHourlyRate)
        ? prefs.getDouble(_kHourlyRate)
        : null;
    final livePulse = prefs.getBool(_kLivePulse) ?? false;
    final dialHaptics = prefs.getBool(_kDialHaptics) ?? true;
    final soundTicks = prefs.getBool(_kSoundTicks) ?? false;
    final activeIcon = prefs.getString(_kActiveIcon) ?? 'dot_ring';
    final geofence = prefs.getBool(_kGeofence) ?? false;
    final activeProfile = prefs.getString(_kActiveProfile) ?? 'personal';
    final smartCoach = prefs.getBool(_kSmartCoach) ?? true;
    final coachMorning = prefs.getBool(_kCoachMorning) ?? false;
    final coachMorningHour = (prefs.getInt(_kCoachMorningHour) ?? 8).clamp(0, 23);
    final coachMorningMinute =
        (prefs.getInt(_kCoachMorningMinute) ?? 30).clamp(0, 59);
    final coachBurnVelocity = prefs.getBool(_kCoachBurnVelocity) ?? true;
    final coachWeekend = prefs.getBool(_kCoachWeekend) ?? true;
    final coachBill = prefs.getBool(_kCoachBill) ?? true;
    final coachVault = prefs.getBool(_kCoachVault) ?? true;
    final coachStreak = prefs.getBool(_kCoachStreak) ?? true;
    final coachDigest = prefs.getBool(_kCoachDigest) ?? false;
    final coachQuietStart = (prefs.getInt(_kCoachQuietStart) ?? 22).clamp(0, 23);
    final coachQuietEnd = (prefs.getInt(_kCoachQuietEnd) ?? 8).clamp(0, 23);
    final mutedKeys = prefs.getStringList(_kCoachMuted) ?? const [];
    final lockedNoSpend = prefs.getStringList(_kCoachLockedNoSpend) ?? const [];
    final lastNotifDate = prefs.getString(_kCoachLastNotifDate);
    final cooldownsRaw = prefs.getString(_kCoachCooldowns);
    final cooldowns = <String, int>{};
    if (cooldownsRaw != null && cooldownsRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(cooldownsRaw);
        if (decoded is Map) {
          decoded.forEach((k, v) {
            if (k is String && v is num) cooldowns[k] = v.toInt();
          });
        }
      } catch (_) {}
    }

    final mode = themeIndex >= 0 && themeIndex < ThemeMode.values.length
        ? ThemeMode.values[themeIndex]
        : ThemeMode.system;

    return PaceSettings(
      currencyCode: currencyCode,
      themeMode: mode,
      monthlyBudgetOverride: budgetOverride,
      hasCompletedOnboarding: onboarded,
      monthStartDay: monthStartDay,
      rolloverEnabled: rollover,
      dynamicColorEnabled: dynamicColor,
      biometricLockEnabled: biometric,
      paceAlertsEnabled: paceAlerts,
      dailyReminderEnabled: dailyReminder,
      dailyReminderHour: reminderHour,
      dailyReminderMinute: reminderMin,
      autoBackupEnabled: autoBackup,
      autoBackupDir: autoBackupDir,
      lastAutoBackupAt: lastAutoBackupAt,
      autoCaptureEnabled: autoCapture,
      travelModeEnabled: travelMode,
      travelCurrencyCode: travelCurrency,
      travelExchangeRate: travelRate > 0 ? travelRate : 1.0,
      privacyBlurEnabled: privacyBlur,
      shakeToBlurEnabled: shakeToBlur,
      hourlyRate: hourlyRate,
      livePulseEnabled: livePulse,
      dialHapticsEnabled: dialHaptics,
      soundTicksEnabled: soundTicks,
      activeIconId: activeIcon,
      geofenceEnabled: geofence,
      activeProfileId: activeProfile,
      smartCoachEnabled: smartCoach,
      coachMorningBriefEnabled: coachMorning,
      coachMorningHour: coachMorningHour,
      coachMorningMinute: coachMorningMinute,
      coachBurnVelocityEnabled: coachBurnVelocity,
      coachWeekendAlertEnabled: coachWeekend,
      coachBillAlertEnabled: coachBill,
      coachVaultUnlockEnabled: coachVault,
      coachStreakWinsEnabled: coachStreak,
      coachWeeklyDigestEnabled: coachDigest,
      coachQuietStartHour: coachQuietStart,
      coachQuietEndHour: coachQuietEnd,
      mutedCoachTipKeys: mutedKeys,
      lockedNoSpendDates: lockedNoSpend,
      lastCoachNotifDate: lastNotifDate,
      coachCategoryCooldowns: cooldowns,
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
      await txn.update(
        'recurring_rules',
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
  Future<void> upsertRecurringRule(RecurringRule rule) async {
    final db = await _getDb();
    await db.insert(
      'recurring_rules',
      rule.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> deleteRecurringRule(String id) async {
    final db = await _getDb();
    await db.delete('recurring_rules', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<void> replaceAllRecurringRules(List<RecurringRule> rules) async {
    final db = await _getDb();
    await db.transaction((txn) async {
      await txn.delete('recurring_rules');
      for (final r in rules) {
        await txn.insert('recurring_rules', r.toMap());
      }
    });
  }

  @override
  Future<void> upsertSavingsGoal(SavingsGoal goal) async {
    final db = await _getDb();
    await db.insert(
      'savings_goals',
      goal.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> deleteSavingsGoal(String id) async {
    final db = await _getDb();
    await db.delete('savings_goals', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<void> replaceAllSavingsGoals(List<SavingsGoal> goals) async {
    final db = await _getDb();
    await db.transaction((txn) async {
      await txn.delete('savings_goals');
      for (final g in goals) {
        await txn.insert('savings_goals', g.toMap());
      }
    });
  }

  @override
  Future<List<WalletAccount>> loadWallets() async {
    final db = await _getDb();
    final rows =
        await db.query('wallets', orderBy: 'sort_order ASC, name ASC');
    return rows.map(WalletAccount.fromMap).toList();
  }

  @override
  Future<void> upsertWallet(WalletAccount wallet) async {
    final db = await _getDb();
    await db.insert('wallets', wallet.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<void> saveTransfer(WalletAccount from, WalletAccount to) async {
    final db = await _getDb();
    await db.transaction((txn) async {
      for (final wallet in [from, to]) {
        final rows = await txn.update(
          'wallets',
          {'balance': wallet.balance},
          where: 'id = ?',
          whereArgs: [wallet.id],
        );
        if (rows != 1) throw StateError('Wallet unavailable');
      }
    });
  }

  @override
  Future<void> deleteWallet(String id) async {
    final db = await _getDb();
    await db.delete('wallets', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<void> replaceAllWallets(List<WalletAccount> wallets) async {
    final db = await _getDb();
    await db.transaction((txn) async {
      await txn.delete('wallets');
      for (final w in wallets) {
        await txn.insert('wallets', w.toMap());
      }
    });
  }

  @override
  Future<List<CoolingOffItem>> loadCoolingOffItems() async {
    final db = await _getDb();
    final rows = await db.query('cooling_off', orderBy: 'created_at DESC');
    return rows.map(CoolingOffItem.fromMap).toList();
  }

  @override
  Future<void> upsertCoolingOffItem(CoolingOffItem item) async {
    final db = await _getDb();
    await db.insert('cooling_off', item.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<void> deleteCoolingOffItem(String id) async {
    final db = await _getDb();
    await db.delete('cooling_off', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<void> replaceAllCoolingOffItems(List<CoolingOffItem> items) async {
    final db = await _getDb();
    await db.transaction((txn) async {
      await txn.delete('cooling_off');
      for (final it in items) {
        await txn.insert('cooling_off', it.toMap());
      }
    });
  }

  @override
  Future<List<SmartRule>> loadSmartRules() async {
    final db = await _getDb();
    final rows = await db.query('smart_rules');
    return rows.map(SmartRule.fromMap).toList();
  }

  @override
  Future<void> upsertSmartRule(SmartRule rule) async {
    final db = await _getDb();
    await db.insert('smart_rules', rule.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<void> deleteSmartRule(String id) async {
    final db = await _getDb();
    await db.delete('smart_rules', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<void> replaceAllSmartRules(List<SmartRule> rules) async {
    final db = await _getDb();
    await db.transaction((txn) async {
      await txn.delete('smart_rules');
      for (final r in rules) {
        await txn.insert('smart_rules', r.toMap());
      }
    });
  }

  @override
  Future<List<NoBuyChallenge>> loadChallenges() async {
    final db = await _getDb();
    final rows = await db.query('no_buy_challenges', orderBy: 'started_at DESC');
    return rows.map(NoBuyChallenge.fromMap).toList();
  }

  @override
  Future<void> upsertChallenge(NoBuyChallenge challenge) async {
    final db = await _getDb();
    await db.insert(
      'no_buy_challenges',
      challenge.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> deleteChallenge(String id) async {
    final db = await _getDb();
    await db.delete('no_buy_challenges', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<void> replaceAllChallenges(List<NoBuyChallenge> challenges) async {
    final db = await _getDb();
    await db.transaction((txn) async {
      await txn.delete('no_buy_challenges');
      for (final c in challenges) {
        await txn.insert('no_buy_challenges', c.toMap());
      }
    });
  }

  @override
  Future<List<SavedPlace>> loadPlaces() async {
    final db = await _getDb();
    final rows = await db.query('saved_places', orderBy: 'name ASC');
    return rows.map(SavedPlace.fromMap).toList();
  }

  @override
  Future<void> upsertPlace(SavedPlace place) async {
    final db = await _getDb();
    await db.insert(
      'saved_places',
      place.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> deletePlace(String id) async {
    final db = await _getDb();
    await db.delete('saved_places', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<void> replaceAllPlaces(List<SavedPlace> places) async {
    final db = await _getDb();
    await db.transaction((txn) async {
      await txn.delete('saved_places');
      for (final p in places) {
        await txn.insert('saved_places', p.toMap());
      }
    });
  }

  @override
  Future<void> saveSettings(PaceSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kCurrency, settings.currencyCode);
    await prefs.setInt(_kTheme, settings.themeMode.index);
    await prefs.setBool(_kOnboarded, settings.hasCompletedOnboarding);
    await prefs.setInt(_kMonthStartDay, settings.monthStartDay);
    await prefs.setBool(_kRollover, settings.rolloverEnabled);
    await prefs.setBool(_kDynamicColor, settings.dynamicColorEnabled);
    await prefs.setBool(_kBiometric, settings.biometricLockEnabled);
    await prefs.setBool(_kPaceAlerts, settings.paceAlertsEnabled);
    await prefs.setBool(_kDailyReminder, settings.dailyReminderEnabled);
    await prefs.setInt(_kDailyReminderHour, settings.dailyReminderHour);
    await prefs.setInt(_kDailyReminderMinute, settings.dailyReminderMinute);
    await prefs.setBool(_kAutoBackup, settings.autoBackupEnabled);
    if (settings.autoBackupDir != null && settings.autoBackupDir!.isNotEmpty) {
      await prefs.setString(_kAutoBackupDir, settings.autoBackupDir!);
    } else {
      await prefs.remove(_kAutoBackupDir);
    }
    if (settings.lastAutoBackupAt != null) {
      await prefs.setString(_kLastAutoBackup, settings.lastAutoBackupAt!);
    } else {
      await prefs.remove(_kLastAutoBackup);
    }
    if (settings.monthlyBudgetOverride != null) {
      await prefs.setDouble(_kBudgetOverride, settings.monthlyBudgetOverride!);
    } else {
      await prefs.remove(_kBudgetOverride);
    }
    await prefs.setBool(_kAutoCapture, settings.autoCaptureEnabled);
    await prefs.setBool(_kTravelMode, settings.travelModeEnabled);
    await prefs.setString(_kTravelCurrency, settings.travelCurrencyCode);
    await prefs.setDouble(_kTravelRate, settings.travelExchangeRate);
    await prefs.setBool(_kPrivacyBlur, settings.privacyBlurEnabled);
    await prefs.setBool(_kShakeToBlur, settings.shakeToBlurEnabled);
    if (settings.hourlyRate != null && settings.hourlyRate! > 0) {
      await prefs.setDouble(_kHourlyRate, settings.hourlyRate!);
    } else {
      await prefs.remove(_kHourlyRate);
    }
    await prefs.setBool(_kLivePulse, settings.livePulseEnabled);
    await prefs.setBool(_kDialHaptics, settings.dialHapticsEnabled);
    await prefs.setBool(_kSoundTicks, settings.soundTicksEnabled);
    await prefs.setString(_kActiveIcon, settings.activeIconId);
    await prefs.setBool(_kGeofence, settings.geofenceEnabled);
    await prefs.setString(_kActiveProfile, settings.activeProfileId);
    await prefs.setBool(_kSmartCoach, settings.smartCoachEnabled);
    await prefs.setBool(_kCoachMorning, settings.coachMorningBriefEnabled);
    await prefs.setInt(_kCoachMorningHour, settings.coachMorningHour);
    await prefs.setInt(_kCoachMorningMinute, settings.coachMorningMinute);
    await prefs.setBool(_kCoachBurnVelocity, settings.coachBurnVelocityEnabled);
    await prefs.setBool(_kCoachWeekend, settings.coachWeekendAlertEnabled);
    await prefs.setBool(_kCoachBill, settings.coachBillAlertEnabled);
    await prefs.setBool(_kCoachVault, settings.coachVaultUnlockEnabled);
    await prefs.setBool(_kCoachStreak, settings.coachStreakWinsEnabled);
    await prefs.setBool(_kCoachDigest, settings.coachWeeklyDigestEnabled);
    await prefs.setInt(_kCoachQuietStart, settings.coachQuietStartHour);
    await prefs.setInt(_kCoachQuietEnd, settings.coachQuietEndHour);
    await prefs.setStringList(_kCoachMuted, settings.mutedCoachTipKeys);
    await prefs.setStringList(_kCoachLockedNoSpend, settings.lockedNoSpendDates);
    if (settings.lastCoachNotifDate != null &&
        settings.lastCoachNotifDate!.isNotEmpty) {
      await prefs.setString(_kCoachLastNotifDate, settings.lastCoachNotifDate!);
    } else {
      await prefs.remove(_kCoachLastNotifDate);
    }
    await prefs.setString(
      _kCoachCooldowns,
      jsonEncode(settings.coachCategoryCooldowns),
    );
  }

  @override
  Future<void> clearAllData() async {
    final db = await _getDb();
    await db.transaction((txn) async {
      await txn.delete('transactions');
      await txn.delete('recurring_rules');
      await txn.delete('savings_goals');
      await txn.delete('wallets');
      await txn.delete('cooling_off');
      await txn.delete('smart_rules');
      await txn.delete('no_buy_challenges');
      await txn.delete('saved_places');
      await txn.delete('categories');
    });
  }
}

class MemoryPaceRepository implements PaceRepository {
  MemoryPaceRepository({
    List<BudgetCategory>? initialCategories,
    List<TransactionItem>? initialTransactions,
    List<RecurringRule>? initialRecurringRules,
    List<SavingsGoal>? initialSavingsGoals,
    List<WalletAccount>? initialWallets,
    List<CoolingOffItem>? initialCoolingOff,
    List<SmartRule>? initialSmartRules,
    List<NoBuyChallenge>? initialChallenges,
    List<SavedPlace>? initialPlaces,
    PaceSettings? initialSettings,
  })  : _categories = List.of(initialCategories ?? []),
        _transactions = List.of(initialTransactions ?? []),
        _recurring = List.of(initialRecurringRules ?? []),
        _goals = List.of(initialSavingsGoals ?? []),
        _wallets = List.of(initialWallets ?? []),
        _coolingOff = List.of(initialCoolingOff ?? []),
        _smartRules = List.of(initialSmartRules ?? []),
        _challenges = List.of(initialChallenges ?? []),
        _places = List.of(initialPlaces ?? []),
        _settings = initialSettings ?? const PaceSettings();

  List<BudgetCategory> _categories;
  List<TransactionItem> _transactions;
  List<RecurringRule> _recurring;
  List<SavingsGoal> _goals;
  List<WalletAccount> _wallets;
  List<CoolingOffItem> _coolingOff;
  List<SmartRule> _smartRules;
  List<NoBuyChallenge> _challenges;
  List<SavedPlace> _places;
  PaceSettings _settings;

  @override
  Future<List<BudgetCategory>> loadCategories() async => List.of(_categories);

  @override
  Future<List<TransactionItem>> loadTransactions() async =>
      List.of(_transactions);

  @override
  Future<List<RecurringRule>> loadRecurringRules() async => List.of(_recurring);

  @override
  Future<List<SavingsGoal>> loadSavingsGoals() async => List.of(_goals);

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
    _recurring = _recurring
        .map((r) =>
            r.categoryId == categoryId ? r.copyWith(clearCategory: true) : r)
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
  Future<void> upsertRecurringRule(RecurringRule rule) async {
    final i = _recurring.indexWhere((r) => r.id == rule.id);
    if (i >= 0) {
      _recurring[i] = rule;
    } else {
      _recurring.add(rule);
    }
  }

  @override
  Future<void> deleteRecurringRule(String id) async {
    _recurring.removeWhere((r) => r.id == id);
  }

  @override
  Future<void> replaceAllRecurringRules(List<RecurringRule> rules) async {
    _recurring = List.of(rules);
  }

  @override
  Future<void> upsertSavingsGoal(SavingsGoal goal) async {
    final i = _goals.indexWhere((g) => g.id == goal.id);
    if (i >= 0) {
      _goals[i] = goal;
    } else {
      _goals.add(goal);
    }
  }

  @override
  Future<void> deleteSavingsGoal(String id) async {
    _goals.removeWhere((g) => g.id == id);
  }

  @override
  Future<void> replaceAllSavingsGoals(List<SavingsGoal> goals) async {
    _goals = List.of(goals);
  }

  @override
  Future<List<WalletAccount>> loadWallets() async => List.of(_wallets);

  @override
  Future<void> upsertWallet(WalletAccount wallet) async {
    final i = _wallets.indexWhere((w) => w.id == wallet.id);
    if (i >= 0) {
      _wallets[i] = wallet;
    } else {
      _wallets.add(wallet);
    }
  }

  @override
  Future<void> saveTransfer(WalletAccount from, WalletAccount to) async {
    await upsertWallet(from);
    await upsertWallet(to);
  }

  @override
  Future<void> deleteWallet(String id) async {
    _wallets.removeWhere((w) => w.id == id);
  }

  @override
  Future<void> replaceAllWallets(List<WalletAccount> wallets) async {
    _wallets = List.of(wallets);
  }

  @override
  Future<List<CoolingOffItem>> loadCoolingOffItems() async =>
      List.of(_coolingOff);

  @override
  Future<void> upsertCoolingOffItem(CoolingOffItem item) async {
    final i = _coolingOff.indexWhere((c) => c.id == item.id);
    if (i >= 0) {
      _coolingOff[i] = item;
    } else {
      _coolingOff.insert(0, item);
    }
  }

  @override
  Future<void> deleteCoolingOffItem(String id) async {
    _coolingOff.removeWhere((c) => c.id == id);
  }

  @override
  Future<void> replaceAllCoolingOffItems(List<CoolingOffItem> items) async {
    _coolingOff = List.of(items);
  }

  @override
  Future<List<SmartRule>> loadSmartRules() async => List.of(_smartRules);

  @override
  Future<void> upsertSmartRule(SmartRule rule) async {
    final i = _smartRules.indexWhere((r) => r.id == rule.id);
    if (i >= 0) {
      _smartRules[i] = rule;
    } else {
      _smartRules.add(rule);
    }
  }

  @override
  Future<void> deleteSmartRule(String id) async {
    _smartRules.removeWhere((r) => r.id == id);
  }

  @override
  Future<void> replaceAllSmartRules(List<SmartRule> rules) async {
    _smartRules = List.of(rules);
  }

  @override
  Future<List<NoBuyChallenge>> loadChallenges() async => List.of(_challenges);

  @override
  Future<void> upsertChallenge(NoBuyChallenge challenge) async {
    final i = _challenges.indexWhere((c) => c.id == challenge.id);
    if (i >= 0) {
      _challenges[i] = challenge;
    } else {
      _challenges.insert(0, challenge);
    }
  }

  @override
  Future<void> deleteChallenge(String id) async {
    _challenges.removeWhere((c) => c.id == id);
  }

  @override
  Future<void> replaceAllChallenges(List<NoBuyChallenge> challenges) async {
    _challenges = List.of(challenges);
  }

  @override
  Future<List<SavedPlace>> loadPlaces() async => List.of(_places);

  @override
  Future<void> upsertPlace(SavedPlace place) async {
    final i = _places.indexWhere((p) => p.id == place.id);
    if (i >= 0) {
      _places[i] = place;
    } else {
      _places.add(place);
    }
  }

  @override
  Future<void> deletePlace(String id) async {
    _places.removeWhere((p) => p.id == id);
  }

  @override
  Future<void> replaceAllPlaces(List<SavedPlace> places) async {
    _places = List.of(places);
  }

  @override
  Future<void> switchProfile(String dbFileName) async {}

  @override
  Future<void> saveSettings(PaceSettings settings) async {
    _settings = settings;
  }

  @override
  Future<void> clearAllData() async {
    _categories.clear();
    _transactions.clear();
    _recurring.clear();
    _goals.clear();
    _wallets.clear();
    _coolingOff.clear();
    _smartRules.clear();
    _challenges.clear();
    _places.clear();
  }
}

class PaceExportHelper {
  static String toCsv(
    List<TransactionItem> transactions,
    List<BudgetCategory> categories,
  ) {
    final catMap = {for (final c in categories) c.id: c.name};
    final dateFmt = DateFormat('yyyy-MM-dd');
    final buf =
        StringBuffer('date,type,title,category,amount,note,reimbursable\n');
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
        t.isReimbursable ? '1' : '0',
      ].join(','));
    }
    return buf.toString();
  }

  /// Parses Pace CSV exports or generic bank CSVs (`date, amount, title/description, category`).
  static ({
    List<TransactionItem> transactions,
    List<BudgetCategory> newCategories,
  }) parseCsv(String raw, List<BudgetCategory> existingCategories) {
    final rows = _parseCsvRows(raw);
    if (rows.isEmpty) {
      throw const FormatException('CSV file is empty.');
    }

    final header = rows.first.map((h) => h.trim().toLowerCase()).toList();
    int col(List<String> names) {
      for (final n in names) {
        final idx = header.indexOf(n);
        if (idx >= 0) return idx;
      }
      return -1;
    }

    final hasHeader = col(['date', 'amount', 'title', 'description', 'merchant']) >= 0;
    final dataRows = hasHeader ? rows.skip(1) : rows;
    final dateIdx = hasHeader ? col(['date', 'transaction date', 'posted date']) : 0;
    final typeIdx = hasHeader ? col(['type', 'kind']) : 1;
    final titleIdx = hasHeader
        ? col(['title', 'description', 'merchant', 'name', 'memo'])
        : 2;
    final catIdx = hasHeader ? col(['category', 'group']) : 3;
    final amountIdx = hasHeader ? col(['amount', 'value', 'total']) : 4;
    final noteIdx = hasHeader ? col(['note', 'notes', 'comment']) : 5;
    final reimbIdx = hasHeader ? col(['reimbursable', 'pending']) : 6;

    if (amountIdx < 0) {
      throw const FormatException('Could not find an "amount" column.');
    }

    final catByName = <String, BudgetCategory>{
      for (final c in existingCategories) c.name.trim().toLowerCase(): c,
    };
    final newCats = <BudgetCategory>[];
    final imported = <TransactionItem>[];
    final now = DateTime.now();
    var seq = 0;

    for (final row in dataRows) {
      if (row.every((cell) => cell.trim().isEmpty)) continue;
      String cell(int i) => (i >= 0 && i < row.length) ? row[i].trim() : '';

      final rawAmt = cell(amountIdx).replaceAll(RegExp(r'[^0-9.\-]'), '');
      final parsedAmt = double.tryParse(rawAmt);
      if (parsedAmt == null || parsedAmt == 0) continue;

      final typeStr = cell(typeIdx).toLowerCase();
      final isIncome = typeStr == 'income' ||
          typeStr == 'credit' ||
          (typeStr.isEmpty && parsedAmt > 0 && hasHeader && col(['type']) < 0 && false);
      final amount = parsedAmt.abs();

      final dateStr = cell(dateIdx);
      final date = _tryParseDate(dateStr) ?? now;
      final title = cell(titleIdx).isNotEmpty ? cell(titleIdx) : 'Imported entry';
      final note = cell(noteIdx);
      final reimbStr = cell(reimbIdx).toLowerCase();
      final isReimbursable =
          reimbStr == '1' || reimbStr == 'true' || reimbStr == 'yes';

      String? categoryId;
      final catName = cell(catIdx);
      if (!isIncome && catName.isNotEmpty) {
        final key = catName.toLowerCase();
        final existing = catByName[key];
        if (existing != null) {
          categoryId = existing.id;
        } else {
          final created = BudgetCategory(
            id: 'cat_imp_${now.microsecondsSinceEpoch}_$seq',
            name: catName,
            iconKey: 'other',
            colorKey: CategoryPalette
                .swatches[(catByName.length) % CategoryPalette.swatches.length]
                .key,
            monthlyLimit: 300,
            sortOrder: existingCategories.length + newCats.length,
          );
          catByName[key] = created;
          newCats.add(created);
          categoryId = created.id;
        }
      }

      imported.add(
        TransactionItem(
          id: 'tx_csv_${now.microsecondsSinceEpoch}_${seq++}',
          title: title,
          amount: amount,
          isIncome: isIncome,
          categoryId: isIncome ? null : categoryId,
          date: date,
          note: note,
          isReimbursable: isIncome ? false : isReimbursable,
          createdAt: now.add(Duration(milliseconds: seq)),
        ),
      );
    }

    if (imported.isEmpty) {
      throw const FormatException('No valid rows found in CSV file.');
    }
    return (transactions: imported, newCategories: newCats);
  }

  static DateTime? _tryParseDate(String raw) {
    final s = raw.trim();
    if (s.isEmpty) return null;
    final iso = DateTime.tryParse(s);
    if (iso != null) return iso;
    for (final pattern in ['MM/dd/yyyy', 'dd/MM/yyyy', 'yyyy/MM/dd', 'M/d/yyyy']) {
      try {
        return DateFormat(pattern).parseStrict(s);
      } catch (_) {}
    }
    return null;
  }

  static List<List<String>> _parseCsvRows(String input) {
    final rows = <List<String>>[];
    var row = <String>[];
    final field = StringBuffer();
    var inQuotes = false;
    final src = input.replaceAll('\r\n', '\n').replaceAll('\r', '\n');

    for (var i = 0; i < src.length; i++) {
      final ch = src[i];
      if (inQuotes) {
        if (ch == '"') {
          if (i + 1 < src.length && src[i + 1] == '"') {
            field.write('"');
            i++;
          } else {
            inQuotes = false;
          }
        } else {
          field.write(ch);
        }
      } else {
        if (ch == '"') {
          inQuotes = true;
        } else if (ch == ',') {
          row.add(field.toString());
          field.clear();
        } else if (ch == '\n') {
          row.add(field.toString());
          field.clear();
          rows.add(row);
          row = <String>[];
        } else {
          field.write(ch);
        }
      }
    }
    if (field.isNotEmpty || row.isNotEmpty) {
      row.add(field.toString());
      rows.add(row);
    }
    return rows;
  }

  static String toJson(
    List<BudgetCategory> categories,
    List<TransactionItem> transactions,
    List<RecurringRule> recurringRules,
    List<SavingsGoal> savingsGoals,
    PaceSettings settings, {
    List<WalletAccount> wallets = const [],
    List<CoolingOffItem> coolingOffItems = const [],
    List<SmartRule> smartRules = const [],
  }) {
    return const JsonEncoder.withIndent('  ').convert({
      'app': 'Pace',
      'version': 5,
      'exportedAt': DateTime.now().toIso8601String(),
      'currencyCode': settings.currencyCode,
      'monthlyBudgetOverride': settings.monthlyBudgetOverride,
      'monthStartDay': settings.monthStartDay,
      'rolloverEnabled': settings.rolloverEnabled,
      'hourlyRate': settings.hourlyRate,
      'categories': categories.map((c) => c.toMap()).toList(),
      'transactions': transactions.map((t) => t.toMap()).toList(),
      'recurringRules': recurringRules.map((r) => r.toMap()).toList(),
      'savingsGoals': savingsGoals.map((g) => g.toMap()).toList(),
      'wallets': wallets.map((w) => w.toMap()).toList(),
      'coolingOffItems': coolingOffItems.map((c) => c.toMap()).toList(),
      'smartRules': smartRules.map((r) => r.toMap()).toList(),
    });
  }

  static PaceBackupData parseJsonBackup(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid backup format.');
    }
    if (decoded['app'] != 'Pace') {
      throw const FormatException('This file is not a Pace backup.');
    }

    final catList = (decoded['categories'] as List<dynamic>? ?? [])
        .cast<Map<String, dynamic>>()
        .map(BudgetCategory.fromMap)
        .toList();
    final txList = (decoded['transactions'] as List<dynamic>? ?? [])
        .cast<Map<String, dynamic>>()
        .map(TransactionItem.fromMap)
        .toList();
    final recList = (decoded['recurringRules'] as List<dynamic>? ?? [])
        .cast<Map<String, dynamic>>()
        .map(RecurringRule.fromMap)
        .toList();
    final goalList = (decoded['savingsGoals'] as List<dynamic>? ?? [])
        .cast<Map<String, dynamic>>()
        .map(SavingsGoal.fromMap)
        .toList();
    final walletList = (decoded['wallets'] as List<dynamic>? ?? [])
        .cast<Map<String, dynamic>>()
        .map(WalletAccount.fromMap)
        .toList();
    final coolingList = (decoded['coolingOffItems'] as List<dynamic>? ?? [])
        .cast<Map<String, dynamic>>()
        .map(CoolingOffItem.fromMap)
        .toList();
    final ruleList = (decoded['smartRules'] as List<dynamic>? ?? [])
        .cast<Map<String, dynamic>>()
        .map(SmartRule.fromMap)
        .toList();

    final overrideRaw = decoded['monthlyBudgetOverride'];
    final hourlyRaw = decoded['hourlyRate'];
    return PaceBackupData(
      categories: catList,
      transactions: txList,
      recurringRules: recList,
      savingsGoals: goalList,
      wallets: walletList,
      coolingOffItems: coolingList,
      smartRules: ruleList,
      currencyCode: (decoded['currencyCode'] as String?) ?? 'USD',
      monthlyBudgetOverride:
          overrideRaw is num ? overrideRaw.toDouble() : null,
      monthStartDay: decoded['monthStartDay'] is num
          ? (decoded['monthStartDay'] as num).toInt().clamp(1, 28)
          : null,
      rolloverEnabled: decoded['rolloverEnabled'] is bool
          ? decoded['rolloverEnabled'] as bool
          : null,
      hourlyRate: hourlyRaw is num ? hourlyRaw.toDouble() : null,
    );
  }

  static String _csvEscape(String value) {
    if (value.contains(',') || value.contains('"') || value.contains('\n')) {
      return '"${value.replaceAll('"', '""')}"';
    }
    return value;
  }
}

List<BudgetCategory> defaultPaceCategories() => [
      const BudgetCategory(
        id: 'cat_bills',
        name: 'Bills & Rent',
        iconKey: 'bills',
        colorKey: 'lavender',
        monthlyLimit: 900,
        sortOrder: 0,
      ),
      const BudgetCategory(
        id: 'cat_groceries',
        name: 'Groceries',
        iconKey: 'groceries',
        colorKey: 'sage',
        monthlyLimit: 550,
        sortOrder: 1,
      ),
      const BudgetCategory(
        id: 'cat_dining',
        name: 'Dining Out',
        iconKey: 'dining',
        colorKey: 'butter',
        monthlyLimit: 250,
        sortOrder: 2,
      ),
      const BudgetCategory(
        id: 'cat_transport',
        name: 'Transport',
        iconKey: 'transport',
        colorKey: 'blue',
        monthlyLimit: 200,
        sortOrder: 3,
      ),
      const BudgetCategory(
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
