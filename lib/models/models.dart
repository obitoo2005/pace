import 'dart:convert';

import 'package:material_ui/material_ui.dart';

class PastelSwatch {
  const PastelSwatch({
    required this.key,
    required this.label,
    required this.accentLight,
    required this.tintLight,
    required this.accentDark,
    required this.tintDark,
  });

  final String key;
  final String label;
  final Color accentLight;
  final Color tintLight;
  final Color accentDark;
  final Color tintDark;

  Color accent(bool isDark) => isDark ? accentDark : accentLight;
  Color tint(bool isDark) => isDark ? tintDark : tintLight;
}

class CategoryPalette {
  static const List<PastelSwatch> swatches = [
    PastelSwatch(
      key: 'sage',
      label: 'Sage',
      accentLight: Color(0xFF5E8E75),
      tintLight: Color(0xFFE4EFE9),
      accentDark: Color(0xFF7FB096),
      tintDark: Color(0xFF213128),
    ),
    PastelSwatch(
      key: 'lavender',
      label: 'Lavender',
      accentLight: Color(0xFF887CB3),
      tintLight: Color(0xFFE8E3F0),
      accentDark: Color(0xFFA89ED0),
      tintDark: Color(0xFF2A2636),
    ),
    PastelSwatch(
      key: 'butter',
      label: 'Butter',
      accentLight: Color(0xFFC49E48),
      tintLight: Color(0xFFF4ECD6),
      accentDark: Color(0xFFD9B86A),
      tintDark: Color(0xFF302A1D),
    ),
    PastelSwatch(
      key: 'blue',
      label: 'Blue',
      accentLight: Color(0xFF638DB5),
      tintLight: Color(0xFFDCE8F2),
      accentDark: Color(0xFF84ACD1),
      tintDark: Color(0xFF1F2B36),
    ),
    PastelSwatch(
      key: 'peach',
      label: 'Peach',
      accentLight: Color(0xFFC27F69),
      tintLight: Color(0xFFF3E2DA),
      accentDark: Color(0xFFD99D88),
      tintDark: Color(0xFF332520),
    ),
    PastelSwatch(
      key: 'rose',
      label: 'Rose',
      accentLight: Color(0xFFB87489),
      tintLight: Color(0xFFF2E2E7),
      accentDark: Color(0xFFD393A7),
      tintDark: Color(0xFF322228),
    ),
    PastelSwatch(
      key: 'slate',
      label: 'Slate',
      accentLight: Color(0xFF6F7F80),
      tintLight: Color(0xFFE4E9E9),
      accentDark: Color(0xFF96A6A8),
      tintDark: Color(0xFF242B2B),
    ),
  ];

  static PastelSwatch byKey(String key) {
    return swatches.firstWhere(
      (s) => s.key == key,
      orElse: () => swatches.first,
    );
  }
}

class CategoryIcons {
  static const Map<String, IconData> all = {
    'home': Icons.home_rounded,
    'groceries': Icons.shopping_basket_rounded,
    'dining': Icons.local_cafe_rounded,
    'transport': Icons.directions_bus_rounded,
    'shopping': Icons.shopping_bag_rounded,
    'health': Icons.favorite_rounded,
    'bills': Icons.receipt_long_rounded,
    'travel': Icons.flight_rounded,
    'fun': Icons.auto_awesome_rounded,
    'fitness': Icons.fitness_center_rounded,
    'education': Icons.menu_book_rounded,
    'subscriptions': Icons.subscriptions_rounded,
    'pets': Icons.pets_rounded,
    'gifts': Icons.card_giftcard_rounded,
    'savings': Icons.savings_rounded,
    'other': Icons.category_rounded,
  };

  static IconData byKey(String key) => all[key] ?? Icons.category_rounded;
}

class BudgetCategory {
  const BudgetCategory({
    required this.id,
    required this.name,
    required this.iconKey,
    required this.colorKey,
    required this.monthlyLimit,
    required this.sortOrder,
  });

  final String id;
  final String name;
  final String iconKey;
  final String colorKey;
  final double monthlyLimit;
  final int sortOrder;

  PastelSwatch get swatch => CategoryPalette.byKey(colorKey);
  IconData get icon => CategoryIcons.byKey(iconKey);

  BudgetCategory copyWith({
    String? id,
    String? name,
    String? iconKey,
    String? colorKey,
    double? monthlyLimit,
    int? sortOrder,
  }) {
    return BudgetCategory(
      id: id ?? this.id,
      name: name ?? this.name,
      iconKey: iconKey ?? this.iconKey,
      colorKey: colorKey ?? this.colorKey,
      monthlyLimit: monthlyLimit ?? this.monthlyLimit,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'icon_key': iconKey,
        'color_key': colorKey,
        'monthly_limit': monthlyLimit,
        'sort_order': sortOrder,
      };

  factory BudgetCategory.fromMap(Map<String, Object?> map) => BudgetCategory(
        id: map['id'] as String,
        name: map['name'] as String,
        iconKey: map['icon_key'] as String? ?? 'other',
        colorKey: map['color_key'] as String? ?? 'sage',
        monthlyLimit: (map['monthly_limit'] as num).toDouble(),
        sortOrder: (map['sort_order'] as num?)?.toInt() ?? 0,
      );
}

class ExpenseSplit {
  const ExpenseSplit({
    required this.name,
    required this.amount,
    this.settled = false,
  });

  final String name;
  final double amount;
  final bool settled;

  ExpenseSplit copyWith({
    String? name,
    double? amount,
    bool? settled,
  }) {
    return ExpenseSplit(
      name: name ?? this.name,
      amount: amount ?? this.amount,
      settled: settled ?? this.settled,
    );
  }

  Map<String, Object?> toMap() => {
        'name': name,
        'amount': amount,
        'settled': settled,
      };

  factory ExpenseSplit.fromMap(Map<String, Object?> map) => ExpenseSplit(
        name: (map['name'] as String?)?.trim().isNotEmpty == true
            ? (map['name'] as String).trim()
            : 'Friend',
        amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
        settled: map['settled'] == true || map['settled'] == 1,
      );

  static String encodeList(List<ExpenseSplit> splits) =>
      jsonEncode(splits.map((s) => s.toMap()).toList());

  static List<ExpenseSplit> decodeList(String? raw) {
    if (raw == null || raw.trim().isEmpty) return const [];
    try {
      final list = jsonDecode(raw);
      if (list is! List) return const [];
      return list
          .whereType<Map>()
          .map((e) => ExpenseSplit.fromMap(e.cast<String, Object?>()))
          .toList();
    } catch (_) {
      return const [];
    }
  }
}

class CapturedPayment {
  const CapturedPayment({
    required this.id,
    required this.packageName,
    required this.appLabel,
    required this.title,
    required this.amount,
    required this.isIncome,
    required this.timestampMs,
    this.currencyHint,
    this.rawText = '',
  });

  final String id;
  final String packageName;
  final String appLabel;
  final String title;
  final double amount;
  final bool isIncome;
  final int timestampMs;
  final String? currencyHint;
  final String rawText;

  DateTime get timestamp => DateTime.fromMillisecondsSinceEpoch(timestampMs);

  factory CapturedPayment.fromMap(Map<String, Object?> map) => CapturedPayment(
        id: (map['id'] as String?) ?? 'cap_${DateTime.now().microsecondsSinceEpoch}',
        packageName: (map['packageName'] as String?) ?? '',
        appLabel: (map['appLabel'] as String?) ?? 'Payment app',
        title: (map['title'] as String?) ?? 'Payment',
        amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
        isIncome: map['isIncome'] == true,
        timestampMs: (map['timestampMs'] as num?)?.toInt() ??
            DateTime.now().millisecondsSinceEpoch,
        currencyHint: map['currencyHint'] as String?,
        rawText: (map['rawText'] as String?) ?? '',
      );
}

class TransactionItem {
  const TransactionItem({
    required this.id,
    required this.title,
    required this.amount,
    required this.isIncome,
    required this.categoryId,
    required this.date,
    this.note = '',
    this.receiptPath,
    this.isReimbursable = false,
    this.splits = const [],
    this.originalCurrency,
    this.originalAmount,
    this.walletId,
    required this.createdAt,
  });

  final String id;
  final String title;
  final double amount;
  final bool isIncome;
  final String? categoryId;
  final DateTime date;
  final String note;
  final String? receiptPath;
  final bool isReimbursable;
  final List<ExpenseSplit> splits;
  final String? originalCurrency;
  final double? originalAmount;
  final String? walletId;
  final DateTime createdAt;

  bool get hasUnsettledSplits =>
      splits.any((s) => !s.settled && s.amount > 0.004);

  double get unsettledSplitTotal => splits
      .where((s) => !s.settled)
      .fold(0.0, (sum, s) => sum + s.amount);

  TransactionItem copyWith({
    String? id,
    String? title,
    double? amount,
    bool? isIncome,
    String? categoryId,
    bool clearCategory = false,
    DateTime? date,
    String? note,
    String? receiptPath,
    bool clearReceipt = false,
    bool? isReimbursable,
    List<ExpenseSplit>? splits,
    String? originalCurrency,
    double? originalAmount,
    bool clearOriginalCurrency = false,
    String? walletId,
    bool clearWallet = false,
    DateTime? createdAt,
  }) {
    return TransactionItem(
      id: id ?? this.id,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      isIncome: isIncome ?? this.isIncome,
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
      date: date ?? this.date,
      note: note ?? this.note,
      receiptPath: clearReceipt ? null : (receiptPath ?? this.receiptPath),
      isReimbursable: isReimbursable ?? this.isReimbursable,
      splits: splits ?? this.splits,
      originalCurrency: clearOriginalCurrency
          ? null
          : (originalCurrency ?? this.originalCurrency),
      originalAmount: clearOriginalCurrency
          ? null
          : (originalAmount ?? this.originalAmount),
      walletId: clearWallet ? null : (walletId ?? this.walletId),
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'title': title,
        'amount': amount,
        'is_income': isIncome ? 1 : 0,
        'category_id': categoryId,
        'date': date.millisecondsSinceEpoch,
        'note': note,
        'receipt_path': receiptPath,
        'is_reimbursable': isReimbursable ? 1 : 0,
        'splits_json': splits.isEmpty ? null : ExpenseSplit.encodeList(splits),
        'original_currency': originalCurrency,
        'original_amount': originalAmount,
        'wallet_id': walletId,
        'created_at': createdAt.millisecondsSinceEpoch,
      };

  factory TransactionItem.fromMap(Map<String, Object?> map) => TransactionItem(
        id: map['id'] as String,
        title: map['title'] as String,
        amount: (map['amount'] as num).toDouble(),
        isIncome: ((map['is_income'] as num?)?.toInt() ?? 0) == 1,
        categoryId: map['category_id'] as String?,
        date: DateTime.fromMillisecondsSinceEpoch((map['date'] as num).toInt()),
        note: (map['note'] as String?) ?? '',
        receiptPath: map['receipt_path'] as String?,
        isReimbursable: ((map['is_reimbursable'] as num?)?.toInt() ?? 0) == 1,
        splits: ExpenseSplit.decodeList(map['splits_json'] as String?),
        originalCurrency: map['original_currency'] as String?,
        originalAmount: (map['original_amount'] as num?)?.toDouble(),
        walletId: map['wallet_id'] as String?,
        createdAt: DateTime.fromMillisecondsSinceEpoch(
            (map['created_at'] as num?)?.toInt() ??
                (map['date'] as num).toInt()),
      );
}

class SavingsGoal {
  const SavingsGoal({
    required this.id,
    required this.name,
    required this.targetAmount,
    this.savedAmount = 0.0,
    this.iconKey = 'savings',
    this.colorKey = 'sage',
    this.sortOrder = 0,
  });

  final String id;
  final String name;
  final double targetAmount;
  final double savedAmount;
  final String iconKey;
  final String colorKey;
  final int sortOrder;

  PastelSwatch get swatch => CategoryPalette.byKey(colorKey);
  IconData get icon => CategoryIcons.byKey(iconKey);
  double get progress =>
      targetAmount > 0 ? (savedAmount / targetAmount).clamp(0.0, 1.0) : 0.0;
  double get remaining =>
      targetAmount - savedAmount > 0 ? targetAmount - savedAmount : 0.0;
  bool get isComplete => targetAmount > 0 && savedAmount >= targetAmount - 0.004;

  SavingsGoal copyWith({
    String? id,
    String? name,
    double? targetAmount,
    double? savedAmount,
    String? iconKey,
    String? colorKey,
    int? sortOrder,
  }) {
    return SavingsGoal(
      id: id ?? this.id,
      name: name ?? this.name,
      targetAmount: targetAmount ?? this.targetAmount,
      savedAmount: savedAmount ?? this.savedAmount,
      iconKey: iconKey ?? this.iconKey,
      colorKey: colorKey ?? this.colorKey,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'target_amount': targetAmount,
        'saved_amount': savedAmount,
        'icon_key': iconKey,
        'color_key': colorKey,
        'sort_order': sortOrder,
      };

  factory SavingsGoal.fromMap(Map<String, Object?> map) => SavingsGoal(
        id: map['id'] as String,
        name: map['name'] as String,
        targetAmount: (map['target_amount'] as num).toDouble(),
        savedAmount: (map['saved_amount'] as num?)?.toDouble() ?? 0.0,
        iconKey: (map['icon_key'] as String?) ?? 'savings',
        colorKey: (map['color_key'] as String?) ?? 'sage',
        sortOrder: (map['sort_order'] as num?)?.toInt() ?? 0,
      );
}

class QuickPreset {
  const QuickPreset({
    required this.title,
    required this.amount,
    required this.categoryId,
    required this.count,
  });

  final String title;
  final double amount;
  final String? categoryId;
  final int count;
}

class RecurringRule {
  const RecurringRule({
    required this.id,
    required this.title,
    required this.amount,
    required this.isIncome,
    required this.categoryId,
    required this.dayOfMonth,
    this.note = '',
    this.active = true,
    this.lastAppliedPeriod,
  });

  final String id;
  final String title;
  final double amount;
  final bool isIncome;
  final String? categoryId;
  final int dayOfMonth; // 1..28
  final String note;
  final bool active;
  final String? lastAppliedPeriod; // e.g. '2026-12'

  RecurringRule copyWith({
    String? id,
    String? title,
    double? amount,
    bool? isIncome,
    String? categoryId,
    bool clearCategory = false,
    int? dayOfMonth,
    String? note,
    bool? active,
    String? lastAppliedPeriod,
    bool clearLastApplied = false,
  }) {
    return RecurringRule(
      id: id ?? this.id,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      isIncome: isIncome ?? this.isIncome,
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
      dayOfMonth: dayOfMonth ?? this.dayOfMonth,
      note: note ?? this.note,
      active: active ?? this.active,
      lastAppliedPeriod: clearLastApplied
          ? null
          : (lastAppliedPeriod ?? this.lastAppliedPeriod),
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'title': title,
        'amount': amount,
        'is_income': isIncome ? 1 : 0,
        'category_id': categoryId,
        'day_of_month': dayOfMonth.clamp(1, 28),
        'note': note,
        'active': active ? 1 : 0,
        'last_applied_period': lastAppliedPeriod,
      };

  factory RecurringRule.fromMap(Map<String, Object?> map) => RecurringRule(
        id: map['id'] as String,
        title: map['title'] as String,
        amount: (map['amount'] as num).toDouble(),
        isIncome: ((map['is_income'] as num?)?.toInt() ?? 0) == 1,
        categoryId: map['category_id'] as String?,
        dayOfMonth: ((map['day_of_month'] as num?)?.toInt() ?? 1).clamp(1, 28),
        note: (map['note'] as String?) ?? '',
        active: ((map['active'] as num?)?.toInt() ?? 1) == 1,
        lastAppliedPeriod: map['last_applied_period'] as String?,
      );
}

class CurrencyOption {
  const CurrencyOption(this.code, this.symbol, this.label,
      {this.decimals = 2, this.spaceAfter = false});

  final String code;
  final String symbol;
  final String label;
  final int decimals;
  final bool spaceAfter;

  static const List<CurrencyOption> all = [
    CurrencyOption('USD', '\$', 'US Dollar'),
    CurrencyOption('EUR', '€', 'Euro'),
    CurrencyOption('GBP', '£', 'British Pound'),
    CurrencyOption('PKR', 'Rs', 'Pakistani Rupee',
        spaceAfter: true),
    CurrencyOption('INR', '₹', 'Indian Rupee'),
    CurrencyOption('AED', 'AED', 'UAE Dirham', spaceAfter: true),
    CurrencyOption('SAR', 'SAR', 'Saudi Riyal', spaceAfter: true),
    CurrencyOption('CAD', 'C\$', 'Canadian Dollar'),
    CurrencyOption('AUD', 'A\$', 'Australian Dollar'),
    CurrencyOption('JPY', '¥', 'Japanese Yen', decimals: 0),
    CurrencyOption('CHF', 'CHF', 'Swiss Franc', spaceAfter: true),
  ];

  static CurrencyOption byCode(String code) {
    return all.firstWhere(
      (c) => c.code == code,
      orElse: () => all.first,
    );
  }
}

class PaceSettings {
  const PaceSettings({
    this.currencyCode = 'USD',
    this.themeMode = ThemeMode.system,
    this.monthlyBudgetOverride,
    this.hasCompletedOnboarding = false,
    this.monthStartDay = 1,
    this.rolloverEnabled = false,
    this.dynamicColorEnabled = false,
    this.biometricLockEnabled = false,
    this.paceAlertsEnabled = false,
    this.dailyReminderEnabled = false,
    this.dailyReminderHour = 21,
    this.dailyReminderMinute = 0,
    this.autoBackupEnabled = false,
    this.autoBackupDir,
    this.lastAutoBackupAt,
    this.autoCaptureEnabled = false,
    this.travelModeEnabled = false,
    this.travelCurrencyCode = 'EUR',
    this.travelExchangeRate = 1.08,
    this.privacyBlurEnabled = false,
    this.shakeToBlurEnabled = true,
    this.hourlyRate,
    this.livePulseEnabled = false,
    this.dialHapticsEnabled = true,
    this.soundTicksEnabled = false,
    this.activeIconId = 'dot_ring',
    this.geofenceEnabled = false,
    this.activeProfileId = 'personal',
    this.smartCoachEnabled = true,
    this.coachMorningBriefEnabled = false,
    this.coachMorningHour = 8,
    this.coachMorningMinute = 30,
    this.coachBurnVelocityEnabled = true,
    this.coachWeekendAlertEnabled = true,
    this.coachBillAlertEnabled = true,
    this.coachVaultUnlockEnabled = true,
    this.coachStreakWinsEnabled = true,
    this.coachWeeklyDigestEnabled = false,
    this.coachQuietStartHour = 22,
    this.coachQuietEndHour = 8,
    this.mutedCoachTipKeys = const [],
    this.lockedNoSpendDates = const [],
    this.lastCoachNotifDate,
    this.coachCategoryCooldowns = const {},
  });

  final String currencyCode;
  final ThemeMode themeMode;
  final double? monthlyBudgetOverride;
  final bool hasCompletedOnboarding;
  final int monthStartDay; // 1..28
  final bool rolloverEnabled;
  final bool dynamicColorEnabled;
  final bool biometricLockEnabled;
  final bool paceAlertsEnabled;
  final bool dailyReminderEnabled;
  final int dailyReminderHour;
  final int dailyReminderMinute;
  final bool autoBackupEnabled;
  final String? autoBackupDir;
  final String? lastAutoBackupAt;
  final bool autoCaptureEnabled;
  final bool travelModeEnabled;
  final String travelCurrencyCode;
  final double travelExchangeRate; // 1 travel unit = X home units
  final bool privacyBlurEnabled;
  final bool shakeToBlurEnabled;
  final double? hourlyRate;
  final bool livePulseEnabled;
  final bool dialHapticsEnabled;
  final bool soundTicksEnabled;
  final String activeIconId;
  final bool geofenceEnabled;
  final String activeProfileId;
  final bool smartCoachEnabled;
  final bool coachMorningBriefEnabled;
  final int coachMorningHour;
  final int coachMorningMinute;
  final bool coachBurnVelocityEnabled;
  final bool coachWeekendAlertEnabled;
  final bool coachBillAlertEnabled;
  final bool coachVaultUnlockEnabled;
  final bool coachStreakWinsEnabled;
  final bool coachWeeklyDigestEnabled;
  final int coachQuietStartHour;
  final int coachQuietEndHour;
  final List<String> mutedCoachTipKeys;
  final List<String> lockedNoSpendDates;
  final String? lastCoachNotifDate; // yyyy-MM-dd
  final Map<String, int> coachCategoryCooldowns; // categoryId -> epoch ms

  CurrencyOption get currency => CurrencyOption.byCode(currencyCode);
  CurrencyOption get travelCurrency => CurrencyOption.byCode(travelCurrencyCode);

  PaceSettings copyWith({
    String? currencyCode,
    ThemeMode? themeMode,
    double? monthlyBudgetOverride,
    bool clearBudgetOverride = false,
    bool? hasCompletedOnboarding,
    int? monthStartDay,
    bool? rolloverEnabled,
    bool? dynamicColorEnabled,
    bool? biometricLockEnabled,
    bool? paceAlertsEnabled,
    bool? dailyReminderEnabled,
    int? dailyReminderHour,
    int? dailyReminderMinute,
    bool? autoBackupEnabled,
    String? autoBackupDir,
    bool clearAutoBackupDir = false,
    String? lastAutoBackupAt,
    bool? autoCaptureEnabled,
    bool? travelModeEnabled,
    String? travelCurrencyCode,
    double? travelExchangeRate,
    bool? privacyBlurEnabled,
    bool? shakeToBlurEnabled,
    double? hourlyRate,
    bool clearHourlyRate = false,
    bool? livePulseEnabled,
    bool? dialHapticsEnabled,
    bool? soundTicksEnabled,
    String? activeIconId,
    bool? geofenceEnabled,
    String? activeProfileId,
    bool? smartCoachEnabled,
    bool? coachMorningBriefEnabled,
    int? coachMorningHour,
    int? coachMorningMinute,
    bool? coachBurnVelocityEnabled,
    bool? coachWeekendAlertEnabled,
    bool? coachBillAlertEnabled,
    bool? coachVaultUnlockEnabled,
    bool? coachStreakWinsEnabled,
    bool? coachWeeklyDigestEnabled,
    int? coachQuietStartHour,
    int? coachQuietEndHour,
    List<String>? mutedCoachTipKeys,
    List<String>? lockedNoSpendDates,
    String? lastCoachNotifDate,
    bool clearLastCoachNotifDate = false,
    Map<String, int>? coachCategoryCooldowns,
  }) {
    return PaceSettings(
      currencyCode: currencyCode ?? this.currencyCode,
      themeMode: themeMode ?? this.themeMode,
      monthlyBudgetOverride: clearBudgetOverride
          ? null
          : (monthlyBudgetOverride ?? this.monthlyBudgetOverride),
      hasCompletedOnboarding:
          hasCompletedOnboarding ?? this.hasCompletedOnboarding,
      monthStartDay: (monthStartDay ?? this.monthStartDay).clamp(1, 28),
      rolloverEnabled: rolloverEnabled ?? this.rolloverEnabled,
      dynamicColorEnabled: dynamicColorEnabled ?? this.dynamicColorEnabled,
      biometricLockEnabled:
          biometricLockEnabled ?? this.biometricLockEnabled,
      paceAlertsEnabled: paceAlertsEnabled ?? this.paceAlertsEnabled,
      dailyReminderEnabled: dailyReminderEnabled ?? this.dailyReminderEnabled,
      dailyReminderHour: (dailyReminderHour ?? this.dailyReminderHour).clamp(0, 23),
      dailyReminderMinute: (dailyReminderMinute ?? this.dailyReminderMinute).clamp(0, 59),
      autoBackupEnabled: autoBackupEnabled ?? this.autoBackupEnabled,
      autoBackupDir:
          clearAutoBackupDir ? null : (autoBackupDir ?? this.autoBackupDir),
      lastAutoBackupAt: lastAutoBackupAt ?? this.lastAutoBackupAt,
      autoCaptureEnabled: autoCaptureEnabled ?? this.autoCaptureEnabled,
      travelModeEnabled: travelModeEnabled ?? this.travelModeEnabled,
      travelCurrencyCode: travelCurrencyCode ?? this.travelCurrencyCode,
      travelExchangeRate: (travelExchangeRate ?? this.travelExchangeRate) > 0
          ? (travelExchangeRate ?? this.travelExchangeRate)
          : 1.0,
      privacyBlurEnabled: privacyBlurEnabled ?? this.privacyBlurEnabled,
      shakeToBlurEnabled: shakeToBlurEnabled ?? this.shakeToBlurEnabled,
      hourlyRate: clearHourlyRate ? null : (hourlyRate ?? this.hourlyRate),
      livePulseEnabled: livePulseEnabled ?? this.livePulseEnabled,
      dialHapticsEnabled: dialHapticsEnabled ?? this.dialHapticsEnabled,
      soundTicksEnabled: soundTicksEnabled ?? this.soundTicksEnabled,
      activeIconId: activeIconId ?? this.activeIconId,
      geofenceEnabled: geofenceEnabled ?? this.geofenceEnabled,
      activeProfileId: activeProfileId ?? this.activeProfileId,
      smartCoachEnabled: smartCoachEnabled ?? this.smartCoachEnabled,
      coachMorningBriefEnabled:
          coachMorningBriefEnabled ?? this.coachMorningBriefEnabled,
      coachMorningHour: (coachMorningHour ?? this.coachMorningHour).clamp(0, 23),
      coachMorningMinute:
          (coachMorningMinute ?? this.coachMorningMinute).clamp(0, 59),
      coachBurnVelocityEnabled:
          coachBurnVelocityEnabled ?? this.coachBurnVelocityEnabled,
      coachWeekendAlertEnabled:
          coachWeekendAlertEnabled ?? this.coachWeekendAlertEnabled,
      coachBillAlertEnabled:
          coachBillAlertEnabled ?? this.coachBillAlertEnabled,
      coachVaultUnlockEnabled:
          coachVaultUnlockEnabled ?? this.coachVaultUnlockEnabled,
      coachStreakWinsEnabled:
          coachStreakWinsEnabled ?? this.coachStreakWinsEnabled,
      coachWeeklyDigestEnabled:
          coachWeeklyDigestEnabled ?? this.coachWeeklyDigestEnabled,
      coachQuietStartHour:
          (coachQuietStartHour ?? this.coachQuietStartHour).clamp(0, 23),
      coachQuietEndHour:
          (coachQuietEndHour ?? this.coachQuietEndHour).clamp(0, 23),
      mutedCoachTipKeys: mutedCoachTipKeys ?? this.mutedCoachTipKeys,
      lockedNoSpendDates: lockedNoSpendDates ?? this.lockedNoSpendDates,
      lastCoachNotifDate: clearLastCoachNotifDate
          ? null
          : (lastCoachNotifDate ?? this.lastCoachNotifDate),
      coachCategoryCooldowns:
          coachCategoryCooldowns ?? this.coachCategoryCooldowns,
    );
  }
}

class PaceBackupData {
  const PaceBackupData({
    required this.categories,
    required this.transactions,
    required this.recurringRules,
    this.savingsGoals = const [],
    this.wallets = const [],
    this.coolingOffItems = const [],
    this.smartRules = const [],
    required this.currencyCode,
    this.monthlyBudgetOverride,
    this.monthStartDay,
    this.rolloverEnabled,
    this.hourlyRate,
  });

  final List<BudgetCategory> categories;
  final List<TransactionItem> transactions;
  final List<RecurringRule> recurringRules;
  final List<SavingsGoal> savingsGoals;
  final List<WalletAccount> wallets;
  final List<CoolingOffItem> coolingOffItems;
  final List<SmartRule> smartRules;
  final String currencyCode;
  final double? monthlyBudgetOverride;
  final int? monthStartDay;
  final bool? rolloverEnabled;
  final double? hourlyRate;
}

class DayLogGroup {
  const DayLogGroup({
    required this.day,
    required this.totalSpent,
    required this.totalIncome,
    required this.items,
  });

  final DateTime day;
  final double totalSpent;
  final double totalIncome;
  final List<TransactionItem> items;
}

class MonthBarPoint {
  const MonthBarPoint({
    required this.month,
    required this.spent,
    required this.budget,
  });

  final int month;
  final double spent;
  final double budget;
}

class PeriodBounds {
  const PeriodBounds({required this.start, required this.end});

  final DateTime start; // inclusive, 00:00:00
  final DateTime end; // inclusive, 23:59:59.999

  bool contains(DateTime d) => !d.isBefore(start) && !d.isAfter(end);

  int get totalDays =>
      DateTime(end.year, end.month, end.day)
          .difference(DateTime(start.year, start.month, start.day))
          .inDays +
      1;
}

class PaceForecast {
  const PaceForecast({
    required this.upcomingRecurring,
    required this.recurringAwareDailySafe,
    required this.projectedMonthEndBalance,
    required this.projectedRunOutDay,
    required this.weekendMultiplier,
    required this.daysLeft,
  });

  final double upcomingRecurring;
  final double recurringAwareDailySafe;
  final double projectedMonthEndBalance; // positive = surplus, negative = over
  final DateTime? projectedRunOutDay;
  final double weekendMultiplier;
  final int daysLeft;
}

class PaceCurvePoint {
  const PaceCurvePoint({
    required this.day,
    required this.date,
    required this.idealCumulative,
    required this.actualCumulative,
    required this.isFuture,
  });

  final int day; // 1..totalDays
  final DateTime date;
  final double idealCumulative;
  final double actualCumulative;
  final bool isFuture;
}

class WrappedStats {
  const WrappedStats({
    required this.periodLabel,
    required this.totalSpent,
    required this.totalBudget,
    required this.totalSaved,
    required this.totalIncome,
    required this.entryCount,
    required this.noSpendDays,
    required this.longestNoSpendStreak,
    this.topMerchant,
    this.topMerchantTotal = 0,
    this.biggestExpense,
    this.topCategories = const [],
  });

  final String periodLabel;
  final double totalSpent;
  final double totalBudget;
  final double totalSaved;
  final double totalIncome;
  final int entryCount;
  final int noSpendDays;
  final int longestNoSpendStreak;
  final String? topMerchant;
  final double topMerchantTotal;
  final TransactionItem? biggestExpense;
  final List<MapEntry<BudgetCategory, double>> topCategories;
}

// ---- v1.5 Models ----

class WalletAccount {
  const WalletAccount({
    required this.id,
    required this.name,
    required this.balance,
    this.currencyCode = 'USD',
    this.colorKey = 'sage',
    this.iconKey = 'savings',
    this.sortOrder = 0,
  });

  final String id;
  final String name;
  final double balance;
  final String currencyCode;
  final String colorKey;
  final String iconKey;
  final int sortOrder;

  PastelSwatch get swatch => CategoryPalette.byKey(colorKey);
  IconData get icon => CategoryIcons.byKey(iconKey);

  WalletAccount copyWith({
    String? id,
    String? name,
    double? balance,
    String? currencyCode,
    String? colorKey,
    String? iconKey,
    int? sortOrder,
  }) {
    return WalletAccount(
      id: id ?? this.id,
      name: name ?? this.name,
      balance: balance ?? this.balance,
      currencyCode: currencyCode ?? this.currencyCode,
      colorKey: colorKey ?? this.colorKey,
      iconKey: iconKey ?? this.iconKey,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'balance': balance,
        'currency_code': currencyCode,
        'color_key': colorKey,
        'icon_key': iconKey,
        'sort_order': sortOrder,
      };

  factory WalletAccount.fromMap(Map<String, Object?> map) => WalletAccount(
        id: map['id'] as String,
        name: map['name'] as String,
        balance: (map['balance'] as num?)?.toDouble() ?? 0.0,
        currencyCode: (map['currency_code'] as String?) ?? 'USD',
        colorKey: (map['color_key'] as String?) ?? 'sage',
        iconKey: (map['icon_key'] as String?) ?? 'savings',
        sortOrder: (map['sort_order'] as num?)?.toInt() ?? 0,
      );
}

class CoolingOffItem {
  const CoolingOffItem({
    required this.id,
    required this.title,
    required this.amount,
    this.categoryId,
    this.hoursOfWork = 0.0,
    required this.createdAt,
    required this.expiresAt,
    this.status = 'waiting', // waiting | skipped | bought
  });

  final String id;
  final String title;
  final double amount;
  final String? categoryId;
  final double hoursOfWork;
  final DateTime createdAt;
  final DateTime expiresAt;
  final String status;

  bool get isWaiting => status == 'waiting';
  bool get isSkipped => status == 'skipped';
  bool isReady(DateTime now) => !now.isBefore(expiresAt);

  double progressAt(DateTime now) {
    final total = expiresAt.difference(createdAt).inSeconds;
    if (total <= 0) return 1.0;
    final elapsed = now.difference(createdAt).inSeconds;
    return (elapsed / total).clamp(0.0, 1.0);
  }

  CoolingOffItem copyWith({
    String? title,
    double? amount,
    String? categoryId,
    double? hoursOfWork,
    DateTime? expiresAt,
    String? status,
  }) {
    return CoolingOffItem(
      id: id,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      categoryId: categoryId ?? this.categoryId,
      hoursOfWork: hoursOfWork ?? this.hoursOfWork,
      createdAt: createdAt,
      expiresAt: expiresAt ?? this.expiresAt,
      status: status ?? this.status,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'title': title,
        'amount': amount,
        'category_id': categoryId,
        'hours_of_work': hoursOfWork,
        'created_at': createdAt.millisecondsSinceEpoch,
        'expires_at': expiresAt.millisecondsSinceEpoch,
        'status': status,
      };

  factory CoolingOffItem.fromMap(Map<String, Object?> map) => CoolingOffItem(
        id: map['id'] as String,
        title: map['title'] as String,
        amount: (map['amount'] as num).toDouble(),
        categoryId: map['category_id'] as String?,
        hoursOfWork: (map['hours_of_work'] as num?)?.toDouble() ?? 0.0,
        createdAt: DateTime.fromMillisecondsSinceEpoch(
            (map['created_at'] as num).toInt()),
        expiresAt: DateTime.fromMillisecondsSinceEpoch(
            (map['expires_at'] as num).toInt()),
        status: (map['status'] as String?) ?? 'waiting',
      );
}

class SmartRule {
  const SmartRule({
    required this.id,
    required this.pattern,
    this.categoryId,
    this.action = 'tag', // tag | ignore
    this.maxAmount,
    this.active = true,
  });

  final String id;
  final String pattern;
  final String? categoryId;
  final String action;
  final double? maxAmount;
  final bool active;

  SmartRule copyWith({
    String? pattern,
    String? categoryId,
    bool clearCategory = false,
    String? action,
    double? maxAmount,
    bool clearMaxAmount = false,
    bool? active,
  }) {
    return SmartRule(
      id: id,
      pattern: pattern ?? this.pattern,
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
      action: action ?? this.action,
      maxAmount: clearMaxAmount ? null : (maxAmount ?? this.maxAmount),
      active: active ?? this.active,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'pattern': pattern,
        'category_id': categoryId,
        'action': action,
        'max_amount': maxAmount,
        'active': active ? 1 : 0,
      };

  factory SmartRule.fromMap(Map<String, Object?> map) => SmartRule(
        id: map['id'] as String,
        pattern: (map['pattern'] as String?) ?? '',
        categoryId: map['category_id'] as String?,
        action: (map['action'] as String?) ?? 'tag',
        maxAmount: (map['max_amount'] as num?)?.toDouble(),
        active: ((map['active'] as num?)?.toInt() ?? 1) == 1,
      );
}

class SubscriptionRadarEntry {
  const SubscriptionRadarEntry({
    required this.title,
    required this.monthlyCost,
    required this.yearlyCost,
    required this.nextRenewal,
    required this.categoryId,
    required this.source, // 'rule' | 'detected'
    this.priceHikeDelta = 0.0,
    this.daysSinceLast = 0,
    this.isZombie = false,
  });

  final String title;
  final double monthlyCost;
  final double yearlyCost;
  final DateTime nextRenewal;
  final String? categoryId;
  final String source;
  final double priceHikeDelta;
  final int daysSinceLast;
  final bool isZombie;
}

class AffordSimulation {
  const AffordSimulation({
    required this.amount,
    required this.dailyBefore,
    required this.dailyAfter,
    required this.monthEndBefore,
    required this.monthEndAfter,
    required this.hoursOfWork,
    required this.goalName,
    required this.goalDelayDays,
    required this.ringProgressBefore,
    required this.ringProgressAfter,
  });

  final double amount;
  final double dailyBefore;
  final double dailyAfter;
  final double monthEndBefore;
  final double monthEndAfter;
  final double hoursOfWork;
  final String? goalName;
  final int goalDelayDays;
  final double ringProgressBefore;
  final double ringProgressAfter;
}

class MerchantInsight {
  const MerchantInsight({
    required this.title,
    required this.thisMonthTotal,
    required this.lifetimeTotal,
    required this.visitCount,
    required this.averageAmount,
    required this.lastDate,
    this.categoryId,
    this.priceHikeDelta = 0.0,
  });

  final String title;
  final double thisMonthTotal;
  final double lifetimeTotal;
  final int visitCount;
  final double averageAmount;
  final DateTime lastDate;
  final String? categoryId;
  final double priceHikeDelta;
}

class MoneyFlowTarget {
  const MoneyFlowTarget({
    required this.label,
    required this.amount,
    required this.colorKey,
  });

  final String label;
  final double amount;
  final String colorKey;
}

class MoneyFlowData {
  const MoneyFlowData({
    required this.sourceLabel,
    required this.sourceAmount,
    required this.targets,
    required this.savingsRatePct,
  });

  final String sourceLabel;
  final double sourceAmount;
  final List<MoneyFlowTarget> targets;
  final int savingsRatePct;
}

// ---- v1.6 Models ----

class NoBuyChallenge {
  const NoBuyChallenge({
    required this.id,
    required this.title,
    required this.targetDays,
    required this.dailySavingsEstimate,
    required this.startedAt,
    this.slips = 0,
    this.completed = false,
  });

  final String id;
  final String title;
  final int targetDays;
  final double dailySavingsEstimate;
  final DateTime startedAt;
  final int slips;
  final bool completed;

  int daysElapsed(DateTime now) {
    final start = DateTime(startedAt.year, startedAt.month, startedAt.day);
    final today = DateTime(now.year, now.month, now.day);
    return (today.difference(start).inDays + 1).clamp(0, targetDays);
  }

  double savedSoFar(DateTime now) {
    final cleanDays = (daysElapsed(now) - slips).clamp(0, targetDays);
    return cleanDays * dailySavingsEstimate;
  }

  double progress(DateTime now) =>
      targetDays > 0 ? (daysElapsed(now) / targetDays).clamp(0.0, 1.0) : 0.0;

  NoBuyChallenge copyWith({
    String? title,
    int? targetDays,
    double? dailySavingsEstimate,
    DateTime? startedAt,
    int? slips,
    bool? completed,
  }) =>
      NoBuyChallenge(
        id: id,
        title: title ?? this.title,
        targetDays: targetDays ?? this.targetDays,
        dailySavingsEstimate: dailySavingsEstimate ?? this.dailySavingsEstimate,
        startedAt: startedAt ?? this.startedAt,
        slips: slips ?? this.slips,
        completed: completed ?? this.completed,
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'title': title,
        'target_days': targetDays,
        'daily_savings': dailySavingsEstimate,
        'started_at': startedAt.millisecondsSinceEpoch,
        'slips': slips,
        'completed': completed ? 1 : 0,
      };

  factory NoBuyChallenge.fromMap(Map<String, Object?> map) => NoBuyChallenge(
        id: map['id'] as String,
        title: map['title'] as String,
        targetDays: ((map['target_days'] as num?)?.toInt() ?? 7).clamp(1, 365),
        dailySavingsEstimate: ((map['daily_savings'] as num?)?.toDouble() ?? 0),
        startedAt: DateTime.fromMillisecondsSinceEpoch(
          (map['started_at'] as num?)?.toInt() ??
              DateTime.now().millisecondsSinceEpoch,
        ),
        slips: (map['slips'] as num?)?.toInt() ?? 0,
        completed: ((map['completed'] as num?)?.toInt() ?? 0) == 1,
      );
}

class SavedPlace {
  const SavedPlace({
    required this.id,
    required this.name,
    required this.lat,
    required this.lng,
    this.radiusMeters = 180,
    required this.defaultAmount,
    this.categoryId,
  });

  final String id;
  final String name;
  final double lat;
  final double lng;
  final double radiusMeters;
  final double defaultAmount;
  final String? categoryId;

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'lat': lat,
        'lng': lng,
        'radius_m': radiusMeters,
        'default_amount': defaultAmount,
        'category_id': categoryId,
      };

  factory SavedPlace.fromMap(Map<String, Object?> map) => SavedPlace(
        id: map['id'] as String,
        name: map['name'] as String,
        lat: (map['lat'] as num).toDouble(),
        lng: (map['lng'] as num).toDouble(),
        radiusMeters: (map['radius_m'] as num?)?.toDouble() ?? 180,
        defaultAmount: (map['default_amount'] as num?)?.toDouble() ?? 0,
        categoryId: map['category_id'] as String?,
      );
}

class ReceiptLineItem {
  const ReceiptLineItem({
    required this.id,
    required this.title,
    required this.amount,
    this.categoryId,
    this.assignee = 'Me',
  });

  final String id;
  final String title;
  final double amount;
  final String? categoryId;
  final String assignee;

  ReceiptLineItem copyWith({
    String? title,
    double? amount,
    String? categoryId,
    String? assignee,
  }) =>
      ReceiptLineItem(
        id: id,
        title: title ?? this.title,
        amount: amount ?? this.amount,
        categoryId: categoryId ?? this.categoryId,
        assignee: assignee ?? this.assignee,
      );
}

class PersonalCpiItem {
  const PersonalCpiItem({
    required this.title,
    required this.firstAmount,
    required this.latestAmount,
    required this.changePct,
    required this.purchaseCount,
    this.categoryId,
  });

  final String title;
  final double firstAmount;
  final double latestAmount;
  final double changePct;
  final int purchaseCount;
  final String? categoryId;
}

class AutoBudgetRecommendation {
  const AutoBudgetRecommendation({
    required this.category,
    required this.currentLimit,
    required this.recommendedLimit,
    required this.avgMonthlySpend,
  });

  final BudgetCategory category;
  final double currentLimit;
  final double recommendedLimit;
  final double avgMonthlySpend;
}

class LedgerProfile {
  const LedgerProfile({
    required this.id,
    required this.name,
  });

  final String id;
  final String name;

  String get dbFileName =>
      id == 'personal' ? 'pace_v1.db' : 'pace_profile_$id.db';

  Map<String, Object?> toMap() => {'id': id, 'name': name};

  factory LedgerProfile.fromMap(Map<String, Object?> map) => LedgerProfile(
        id: map['id'] as String,
        name: map['name'] as String,
      );
}

class AppIconChoice {
  const AppIconChoice({
    required this.id,
    required this.code,
    required this.label,
    required this.aliasClass,
  });

  final String id;
  final String code;
  final String label;
  final String aliasClass;

  static const List<AppIconChoice> all = [
    AppIconChoice(
      id: 'dot_ring',
      code: '05',
      label: 'Compass Dots',
      aliasClass: 'app.pace.pace.LauncherDotRing',
    ),
    AppIconChoice(
      id: 'obsidian_ring',
      code: '01',
      label: 'Obsidian Ring',
      aliasClass: 'app.pace.pace.LauncherObsidianRing',
    ),
    AppIconChoice(
      id: 'pebble',
      code: '02',
      label: 'Origami Pebble',
      aliasClass: 'app.pace.pace.LauncherPebble',
    ),
    AppIconChoice(
      id: 'p_loop',
      code: '03',
      label: 'Sculpted P',
      aliasClass: 'app.pace.pace.LauncherPLoop',
    ),
    AppIconChoice(
      id: 'moon_slice',
      code: '04',
      label: 'Moon Slice',
      aliasClass: 'app.pace.pace.LauncherMoonSlice',
    ),
  ];

  static AppIconChoice byId(String id) =>
      all.firstWhere((c) => c.id == id, orElse: () => all.first);
}

// ---- v2.1 Smart Coach Models ----

enum CoachTipKind {
  rebalance,
  goalSweep,
  burnVelocity,
  anomaly,
  duplicate,
  promoteRecurring,
  smallLeak,
  weekendWarning,
  upcomingBill,
  vaultReady,
  noSpendWin,
  weeklyDigest,
}

class CoachTip {
  const CoachTip({
    required this.key,
    required this.kind,
    required this.title,
    required this.body,
    required this.priority,
    this.actionLabel,
    this.amount,
    this.sourceCategoryId,
    this.targetCategoryId,
    this.goalId,
    this.recurringTitle,
    this.recurringDay,
    this.coolingOffId,
    this.transactionId,
    this.isPositive = false,
  });

  final String key;
  final CoachTipKind kind;
  final String title;
  final String body;
  final int priority; // higher = surfaced first
  final String? actionLabel;
  final double? amount;
  final String? sourceCategoryId;
  final String? targetCategoryId;
  final String? goalId;
  final String? recurringTitle;
  final int? recurringDay;
  final String? coolingOffId;
  final String? transactionId;
  final bool isPositive;
}
