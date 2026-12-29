import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pace/data/pace_database.dart';
import 'package:pace/main.dart';
import 'package:pace/models/models.dart';
import 'package:pace/services/pace_insights.dart';
import 'package:pace/services/pace_parsers.dart';
import 'package:pace/state/pace_controller.dart';

void main() {
  test('Budget math matches exact mockup figures', () async {
    final fixedNow = DateTime(2026, 12, 22, 12, 0);
    final repo = MemoryPaceRepository(
      initialCategories: defaultPaceCategories(),
      initialTransactions: buildSampleTransactions(fixedNow),
      initialSettings: const PaceSettings(
        currencyCode: 'USD',
        hasCompletedOnboarding: true,
      ),
    );
    final ctrl = PaceController(
      repository: repo,
      clock: () => fixedNow,
      initialAndroidSdkInt: 34,
    );
    await ctrl.init();

    expect(ctrl.monthBudget, 2400);
    expect(ctrl.monthSpent, closeTo(1580, 0.01));
    expect(ctrl.monthRemaining, closeTo(820, 0.01));
    expect(ctrl.daysLeftInSelectedMonth, 10);
    expect(ctrl.dailySafeToSpend, closeTo(82, 0.01));
    expect(ctrl.formatMoney(ctrl.monthRemaining), '\$820');
  });

  test('Add, delete, undo restore, and export work cleanly', () async {
    final fixedNow = DateTime(2026, 12, 22, 12, 0);
    final repo = MemoryPaceRepository(
      initialCategories: defaultPaceCategories(),
      initialSettings: const PaceSettings(hasCompletedOnboarding: true),
    );
    final ctrl = PaceController(
      repository: repo,
      clock: () => fixedNow,
      initialAndroidSdkInt: 34,
    );
    await ctrl.init();

    final tx = TransactionItem(
      id: 'tx_test',
      title: 'Blue Bottle',
      amount: 6.50,
      isIncome: false,
      categoryId: 'cat_dining',
      date: fixedNow,
      note: 'Cortado',
      createdAt: fixedNow,
    );
    await ctrl.saveTransaction(tx);
    expect(ctrl.monthSpent, closeTo(6.50, 0.001));

    final csv = ctrl.exportCsv();
    expect(csv, contains('Blue Bottle'));
    expect(csv, contains('6.50'));

    await ctrl.deleteTransaction('tx_test');
    expect(ctrl.monthSpent, 0);

    await ctrl.restoreTransaction(tx);
    expect(ctrl.monthSpent, closeTo(6.50, 0.001));
  });

  test('Recurring bills auto-log idempotently once per month', () async {
    final fixedNow = DateTime(2026, 12, 22, 12, 0);
    final repo = MemoryPaceRepository(
      initialCategories: defaultPaceCategories(),
      initialRecurringRules: const [
        RecurringRule(
          id: 'rec_rent',
          title: 'Rent',
          amount: 800,
          isIncome: false,
          categoryId: 'cat_bills',
          dayOfMonth: 1,
        ),
        RecurringRule(
          id: 'rec_future',
          title: 'Future Sub',
          amount: 15,
          isIncome: false,
          categoryId: 'cat_fun',
          dayOfMonth: 28,
        ),
      ],
      initialSettings: const PaceSettings(hasCompletedOnboarding: true),
    );
    final ctrl = PaceController(
      repository: repo,
      clock: () => fixedNow,
      initialAndroidSdkInt: 34,
    );
    await ctrl.init();

    // Only Rent (day 1 <= 22) should apply, not Future Sub (day 28)
    expect(ctrl.monthSpent, closeTo(800, 0.01));
    expect(ctrl.transactions.length, 1);

    // Calling again must NOT duplicate
    final secondRun = await ctrl.applyDueRecurringRules();
    expect(secondRun, 0);
    expect(ctrl.transactions.length, 1);
  });

  test('Payday cycle reset day and rollover work cleanly', () async {
    final fixedNow = DateTime(2026, 12, 28, 12, 0);
    final repo = MemoryPaceRepository(
      initialCategories: defaultPaceCategories(),
      initialTransactions: [
        TransactionItem(
          id: 'prev_tx',
          title: 'November Spend',
          amount: 2000,
          isIncome: false,
          categoryId: 'cat_bills',
          date: DateTime(2026, 11, 26, 12),
          createdAt: DateTime(2026, 11, 26, 12),
        ),
        TransactionItem(
          id: 'cur_tx',
          title: 'December Spend',
          amount: 200,
          isIncome: false,
          categoryId: 'cat_groceries',
          date: DateTime(2026, 12, 26, 12),
          createdAt: DateTime(2026, 12, 26, 12),
        ),
      ],
      initialSettings: const PaceSettings(
        monthStartDay: 25,
        rolloverEnabled: true,
        hasCompletedOnboarding: true,
      ),
    );
    final ctrl = PaceController(
      repository: repo,
      clock: () => fixedNow,
      initialAndroidSdkInt: 34,
    );
    await ctrl.init();

    // Dec 28 belongs to Dec 25 -> Jan 24 cycle
    expect(ctrl.selectedMonth, DateTime(2026, 12, 1));
    expect(ctrl.monthSpent, closeTo(200, 0.01));
    // Previous cycle (Nov 25 -> Dec 24) had $400 unused
    expect(ctrl.monthRollover, closeTo(400, 0.01));
    expect(ctrl.monthBudget, closeTo(2800, 0.01));
  });

  test('JSON backup export, parse, and restore round-trips safely', () async {
    final fixedNow = DateTime(2026, 12, 22, 12, 0);
    final repo = MemoryPaceRepository(
      initialCategories: defaultPaceCategories(),
      initialTransactions: buildSampleTransactions(fixedNow),
      initialRecurringRules: const [
        RecurringRule(
          id: 'r1',
          title: 'Fiber Internet',
          amount: 55,
          isIncome: false,
          categoryId: 'cat_bills',
          dayOfMonth: 15,
          lastAppliedPeriod: '2026-12',
        ),
      ],
      initialSettings: const PaceSettings(
        currencyCode: 'EUR',
        monthStartDay: 1,
        rolloverEnabled: true,
        hasCompletedOnboarding: true,
      ),
    );
    final ctrl = PaceController(
      repository: repo,
      clock: () => fixedNow,
      initialAndroidSdkInt: 34,
    );
    await ctrl.init();

    final jsonRaw = ctrl.exportJson();
    final parsed = PaceExportHelper.parseJsonBackup(jsonRaw);
    expect(parsed.categories.length, 5);
    expect(parsed.transactions.length, 11);
    expect(parsed.recurringRules.length, 1);
    expect(parsed.currencyCode, 'EUR');
    expect(parsed.rolloverEnabled, true);

    expect(
      () => PaceExportHelper.parseJsonBackup('{"app":"Other"}'),
      throwsFormatException,
    );
  });

  test('Reimbursable expenses are excluded from budget totals and CSV round-trips',
      () async {
    final fixedNow = DateTime(2026, 12, 22, 12, 0);
    final repo = MemoryPaceRepository(
      initialCategories: defaultPaceCategories(),
      initialSettings: const PaceSettings(hasCompletedOnboarding: true),
    );
    final ctrl = PaceController(
      repository: repo,
      clock: () => fixedNow,
      initialAndroidSdkInt: 34,
    );
    await ctrl.init();

    await ctrl.saveTransaction(
      TransactionItem(
        id: 'tx_real',
        title: 'Lunch',
        amount: 20,
        isIncome: false,
        categoryId: 'cat_dining',
        date: fixedNow,
        createdAt: fixedNow,
      ),
    );
    await ctrl.saveTransaction(
      TransactionItem(
        id: 'tx_pending',
        title: 'Hotel for Alex',
        amount: 200,
        isIncome: false,
        categoryId: 'cat_fun',
        date: fixedNow,
        isReimbursable: true,
        createdAt: fixedNow,
      ),
    );

    expect(ctrl.monthSpent, closeTo(20, 0.01));
    expect(ctrl.monthPendingReimbursable, closeTo(200, 0.01));
    expect(ctrl.groupedLog(entryFilter: 'pending').first.items.length, 1);

    final csv = ctrl.exportCsv();
    final parsed = PaceExportHelper.parseCsv(csv, ctrl.categories);
    expect(parsed.transactions.length, 2);
    expect(parsed.transactions.any((t) => t.isReimbursable), isTrue);

    final genericCsv = 'Date,Description,Amount,Category\n'
        '2026-12-20,"Coffee, Morning",4.50,Dining Out\n'
        '2026-12-21,Gym Membership,35.00,Fitness\n';
    final genericParsed =
        PaceExportHelper.parseCsv(genericCsv, ctrl.categories);
    expect(genericParsed.transactions.length, 2);
    expect(genericParsed.newCategories.length, 1);
    expect(genericParsed.newCategories.first.name, 'Fitness');
  });

  testWidgets('Navigates across tabs with Material 3 chrome',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final fixedNow = DateTime(2026, 12, 22, 12, 0);
    final repo = MemoryPaceRepository(
      initialCategories: defaultPaceCategories(),
      initialTransactions: buildSampleTransactions(fixedNow),
      initialSettings: const PaceSettings(
        currencyCode: 'USD',
        hasCompletedOnboarding: true,
      ),
    );
    final ctrl = PaceController(
      repository: repo,
      clock: () => fixedNow,
      initialAndroidSdkInt: 34,
    );
    await ctrl.init();

    await tester.pumpWidget(PaceApp(controller: ctrl));
    await tester.pumpAndSettle();

    expect(find.text('DEC 2026'), findsOneWidget);
    expect(find.text('\$82'), findsOneWidget);
    expect(find.text('safe to spend today'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('4'));
    await tester.tap(find.text('2'));
    await tester.tap(find.text('.'));
    await tester.tap(find.text('5'));
    await tester.tap(find.text('0'));
    await tester.pump();
    await tester.tap(find.text('Save \$42.50'));
    await tester.pumpAndSettle();
    expect(ctrl.monthSpent, closeTo(1622.50, 0.01));

    await tester.tap(find.text('Plan'));
    await tester.pumpAndSettle();
    expect(find.text('Bills & Rent'), findsOneWidget);
    expect(find.textContaining('Recurring'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('All entries'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('All entries'));
    await tester.pumpAndSettle();
    expect(find.text('Whole Foods'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Stats'));
    await tester.pumpAndSettle();
    expect(find.text('TOP MERCHANTS'), findsOneWidget);

    await tester.tap(find.text('Year'));
    await tester.pumpAndSettle();
    expect(find.text('MONTHLY TREND'), findsOneWidget);
  });

  testWidgets('Onboarding screen lets user start fresh',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repo = MemoryPaceRepository(
      initialCategories: defaultPaceCategories(),
      initialSettings: const PaceSettings(hasCompletedOnboarding: false),
    );
    final ctrl = PaceController(repository: repo, initialAndroidSdkInt: 34);
    await ctrl.init();

    await tester.pumpWidget(PaceApp(controller: ctrl));
    await tester.pumpAndSettle();

    expect(find.text('Pace'), findsOneWidget);
    expect(find.text('Start fresh'), findsOneWidget);
    expect(find.text('Preview with sample data'), findsOneWidget);
  });

  testWidgets('Narrow 360dp phone renders Home, tabs, Settings, and sheet cleanly',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 3.0; // 360 x 640 dp
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final fixedNow = DateTime(2026, 12, 22, 12, 0);
    final repo = MemoryPaceRepository(
      initialCategories: defaultPaceCategories(),
      initialTransactions: buildSampleTransactions(fixedNow),
      initialSettings: const PaceSettings(
        currencyCode: 'PKR',
        hasCompletedOnboarding: true,
        dynamicColorEnabled: true,
      ),
    );
    final ctrl = PaceController(
      repository: repo,
      clock: () => fixedNow,
      initialAndroidSdkInt: 34,
    );
    await ctrl.init();

    await tester.pumpWidget(PaceApp(controller: ctrl));
    await tester.pumpAndSettle();

    expect(find.text('DEC 2026'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Settings (Theme & Wallpaper colors rows)
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Wallpaper colors'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Wallpaper colors'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
    await tester.pumpAndSettle();

    // Check remaining tabs at 360dp width
    await tester.tap(find.text('Plan'));
    await tester.pumpAndSettle();
    expect(find.text('Bills & Rent'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Stats'));
    await tester.pumpAndSettle();
    expect(find.text('TOP MERCHANTS'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Add expense sheet on compact height
    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Save'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('Savings goals, presets, calendar totals, and v3 backup work cleanly',
      () async {
    final fixedNow = DateTime(2026, 12, 22, 12, 0);
    final repo = MemoryPaceRepository(
      initialCategories: defaultPaceCategories(),
      initialTransactions: [
        TransactionItem(
          id: 't1',
          title: 'Blue Bottle',
          amount: 6.50,
          isIncome: false,
          categoryId: 'cat_dining',
          date: DateTime(2026, 12, 22, 9),
          createdAt: DateTime(2026, 12, 22, 9),
        ),
        TransactionItem(
          id: 't2',
          title: 'Blue Bottle',
          amount: 6.50,
          isIncome: false,
          categoryId: 'cat_dining',
          date: DateTime(2026, 12, 21, 9),
          createdAt: DateTime(2026, 12, 21, 9),
        ),
        TransactionItem(
          id: 't3',
          title: 'Metro',
          amount: 2.75,
          isIncome: false,
          categoryId: 'cat_transport',
          date: DateTime(2026, 12, 22, 8),
          createdAt: DateTime(2026, 12, 22, 8),
        ),
      ],
      initialSavingsGoals: const [
        SavingsGoal(
          id: 'g1',
          name: 'Laptop',
          targetAmount: 1200,
          savedAmount: 300,
        ),
      ],
      initialSettings: const PaceSettings(hasCompletedOnboarding: true),
    );
    final ctrl = PaceController(
      repository: repo,
      clock: () => fixedNow,
      initialAndroidSdkInt: 34,
    );
    await ctrl.init();

    // Learned presets prioritize most frequent entry
    expect(ctrl.frequentPresets.first.title, 'Blue Bottle');
    expect(ctrl.frequentPresets.first.count, 2);

    // Calendar daily spending map
    final daily = ctrl.dailySpentMapForMonth(DateTime(2026, 12, 1));
    expect(daily[22], closeTo(9.25, 0.001));
    expect(daily[21], closeTo(6.50, 0.001));

    // Deposit / withdraw on goal
    await ctrl.adjustGoalBalance('g1', 150);
    expect(ctrl.savingsGoals.first.savedAmount, closeTo(450, 0.001));
    await ctrl.adjustGoalBalance('g1', -500);
    expect(ctrl.savingsGoals.first.savedAmount, 0);
    await ctrl.adjustGoalBalance('g1', 420);

    // v3 JSON backup preserves goals
    final raw = ctrl.exportJson();
    final parsed = PaceExportHelper.parseJsonBackup(raw);
    expect(parsed.savingsGoals.length, 1);
    expect(parsed.savingsGoals.first.name, 'Laptop');
    expect(parsed.savingsGoals.first.savedAmount, closeTo(420, 0.001));
  });

  testWidgets('Goals screen and Summary Calendar render cleanly',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final fixedNow = DateTime(2026, 12, 22, 12, 0);
    final repo = MemoryPaceRepository(
      initialCategories: defaultPaceCategories(),
      initialTransactions: buildSampleTransactions(fixedNow),
      initialSavingsGoals: const [
        SavingsGoal(
          id: 'g1',
          name: 'Trip to Japan',
          targetAmount: 3000,
          savedAmount: 900,
          iconKey: 'travel',
          colorKey: 'blue',
        ),
      ],
      initialSettings: const PaceSettings(hasCompletedOnboarding: true),
    );
    final ctrl = PaceController(
      repository: repo,
      clock: () => fixedNow,
      initialAndroidSdkInt: 34,
    );
    await ctrl.init();

    await tester.pumpWidget(PaceApp(controller: ctrl));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Plan'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Goals'), findsOneWidget);

    await tester.tap(find.textContaining('Goals'));
    await tester.pumpAndSettle();
    expect(find.text('Trip to Japan'), findsOneWidget);
    expect(find.text('+ Deposit'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Stats'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cal'));
    await tester.pumpAndSettle();
    expect(find.text('M'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('Math keypad, NLP quick-add, and Receipt OCR parsers work cleanly', () {
    final now = DateTime(2026, 12, 29, 12);
    final cats = defaultPaceCategories();

    expect(MathExpressionEvaluator.evaluate('18.50 + 6.20 × 2'), closeTo(30.90, 0.001));
    expect(MathExpressionEvaluator.evaluate('100 ÷ 4 - 5'), closeTo(20.0, 0.001));
    expect(MathExpressionEvaluator.evaluate('12 + '), closeTo(12.0, 0.001));

    final parsed1 = NaturalExpenseParser.parse(
      '14.50 uber yesterday #pending',
      categories: cats,
      history: const [],
      now: now,
    );
    expect(parsed1, isNotNull);
    expect(parsed1!.amount, closeTo(14.50, 0.001));
    expect(parsed1.isReimbursable, isTrue);
    expect(parsed1.date.day, 28);
    expect(parsed1.categoryId, 'cat_transport');

    final parsed2 = NaturalExpenseParser.parse(
      'salary +2400',
      categories: cats,
      history: const [],
      now: now,
    );
    expect(parsed2, isNotNull);
    expect(parsed2!.isIncome, isTrue);
    expect(parsed2.amount, closeTo(2400, 0.001));

    final ocr = ReceiptParser.parse(
      'Blue Bottle Coffee\nDate: 2026-12-28\nSubtotal 12.00\nTax 1.20\nTOTAL 13.20\nThank you!',
      categories: cats,
      history: const [],
    );
    expect(ocr.title, 'Blue Bottle Coffee');
    expect(ocr.amount, closeTo(13.20, 0.001));
    expect(ocr.date?.day, 28);
    expect(ocr.categoryId, 'cat_dining');
  });

  test('Forecasting, splits, travel currency, streaks, and privacy blur work cleanly',
      () async {
    final fixedNow = DateTime(2026, 12, 20, 12);
    final repo = MemoryPaceRepository(
      initialCategories: defaultPaceCategories(),
      initialRecurringRules: const [
        RecurringRule(
          id: 'r_future',
          title: 'Rent',
          amount: 500,
          isIncome: false,
          categoryId: 'cat_bills',
          dayOfMonth: 28,
        ),
      ],
      initialTransactions: [
        TransactionItem(
          id: 'tx_split',
          title: 'Dinner',
          amount: 90,
          isIncome: false,
          categoryId: 'cat_dining',
          date: DateTime(2026, 12, 18, 19),
          isReimbursable: true,
          splits: const [
            ExpenseSplit(name: 'Sam', amount: 30),
            ExpenseSplit(name: 'Maya', amount: 30),
          ],
          originalCurrency: 'EUR',
          originalAmount: 83.33,
          createdAt: DateTime(2026, 12, 18, 19),
        ),
      ],
      initialSettings: const PaceSettings(
        hasCompletedOnboarding: true,
        travelModeEnabled: true,
        travelCurrencyCode: 'EUR',
        travelExchangeRate: 1.08,
      ),
    );
    final ctrl = PaceController(
      repository: repo,
      clock: () => fixedNow,
      initialAndroidSdkInt: 34,
    );
    await ctrl.init();

    // Forecasting deducts future unpaid recurring rule
    final forecast = ctrl.forecastForMonth(DateTime(2026, 12, 1));
    expect(forecast.upcomingRecurring, closeTo(500, 0.01));

    // Pace curve covers all 31 days
    final curve = ctrl.paceCurveForMonth(DateTime(2026, 12, 1));
    expect(curve.length, 31);

    // Splits ledger
    expect(ctrl.totalOwedToMe, closeTo(60, 0.01));
    await ctrl.settleSplit('tx_split', 0);
    expect(ctrl.totalOwedToMe, closeTo(30, 0.01));
    await ctrl.settleSplit('tx_split', 1);
    expect(ctrl.totalOwedToMe, 0);

    // Travel currency round-trips through JSON backup
    final raw = ctrl.exportJson();
    final parsed = PaceExportHelper.parseJsonBackup(raw);
    expect(parsed.transactions.first.originalCurrency, 'EUR');
    expect(parsed.transactions.first.originalAmount, closeTo(83.33, 0.01));
    expect(parsed.transactions.first.splits.length, 2);

    // Privacy blur masks displayMoney cleanly without changing formatMoney
    await ctrl.togglePrivacyBlur();
    expect(ctrl.displayMoney(820), '••••');
    expect(ctrl.formatMoney(820), '\$820');

    // Wrapped stats
    final stats = ctrl.wrappedStatsForMonth(DateTime(2026, 12, 1));
    expect(stats.noSpendDays, greaterThan(0));
  });

  test('v1.5 insights, cooling-off, wallets, smart rules, and radar work',
      () async {
    final fixedNow = DateTime(2026, 12, 22, 12, 0);
    final repo = MemoryPaceRepository(
      initialCategories: defaultPaceCategories(),
      initialTransactions: [
        TransactionItem(
          id: 'sub_old',
          title: 'Spotify',
          amount: 10.99,
          isIncome: false,
          categoryId: 'cat_bills',
          date: DateTime(2026, 11, 15, 9),
          createdAt: DateTime(2026, 11, 15, 9),
        ),
        TransactionItem(
          id: 'sub_new',
          title: 'Spotify',
          amount: 13.99,
          isIncome: false,
          categoryId: 'cat_bills',
          date: DateTime(2026, 12, 15, 9),
          createdAt: DateTime(2026, 12, 15, 9),
        ),
      ],
      initialWallets: const [
        WalletAccount(
          id: 'w_bank',
          name: 'Main Bank',
          balance: 1000,
          iconKey: 'bank',
          colorKey: 'sage',
          sortOrder: 0,
        ),
        WalletAccount(
          id: 'w_cash',
          name: 'Cash',
          balance: 200,
          iconKey: 'cash',
          colorKey: 'butter',
          sortOrder: 1,
        ),
      ],
      initialSmartRules: const [
        SmartRule(
          id: 'sr_uber',
          pattern: 'UBER',
          categoryId: 'cat_transport',
          action: 'tag',
        ),
        SmartRule(
          id: 'sr_auth',
          pattern: '',
          maxAmount: 0.50,
          action: 'ignore',
        ),
      ],
      initialSettings: const PaceSettings(
        hasCompletedOnboarding: true,
        hourlyRate: 25,
      ),
    );
    final ctrl = PaceController(
      repository: repo,
      clock: () => fixedNow,
      initialAndroidSdkInt: 34,
    );
    await ctrl.init();

    // Subscription Radar detects Spotify price hike
    final radar = ctrl.subscriptionRadar;
    expect(radar.length, 1);
    expect(radar.first.title, 'Spotify');
    expect(radar.first.priceHikeDelta, closeTo(3.0, 0.01));
    expect(ctrl.subscriptionYearlyBleed, closeTo(13.99 * 12, 0.1));

    // Should I Buy simulator
    final sim = ctrl.simulatePurchase(250);
    expect(sim.hoursOfWork, closeTo(10.0, 0.01));
    expect(sim.dailyAfter, lessThan(sim.dailyBefore));

    // Cooling-Off Vault tracks saved money by skipping
    await ctrl.addCoolingOffItem(
      title: 'Mechanical Keyboard',
      amount: 180,
      categoryId: 'cat_fun',
    );
    expect(ctrl.waitingCoolingOffItems.length, 1);
    await ctrl.skipCoolingOffItem(ctrl.waitingCoolingOffItems.first.id);
    expect(ctrl.waitingCoolingOffItems, isEmpty);
    expect(ctrl.totalSavedBySkipping, closeTo(180, 0.01));

    // Wallets transfer moves money cleanly without changing net cash or spending
    final spentBefore = ctrl.monthSpent;
    await ctrl.transferBetweenWallets(
      fromId: 'w_bank',
      toId: 'w_cash',
      amount: 150,
    );
    expect(ctrl.netLiquidCash, closeTo(1200, 0.01));
    expect(ctrl.monthSpent, closeTo(spentBefore, 0.01));

    // Smart rules matcher
    expect(
      PaceInsights.matchRule(
        rules: ctrl.smartRules,
        title: 'Uber Trip',
        amount: 14.50,
      )?.categoryId,
      'cat_transport',
    );
    expect(
      PaceInsights.matchRule(
        rules: ctrl.smartRules,
        title: 'Card Check',
        amount: 0.10,
      )?.action,
      'ignore',
    );

    // Merchant Memory & Money Flow Sankey
    final memory = ctrl.merchantMemory;
    expect(memory.first.title, 'Spotify');
    expect(memory.first.visitCount, 2);
    final flow = ctrl.moneyFlowForMonth(DateTime(2026, 12, 1));
    expect(flow.targets, isNotEmpty);
    expect(flow.savingsRatePct, greaterThan(0));
  });

  test('v1.6 features: Time-Machine, Challenges, CPI, Auto-Budget, Receipt Split, Geofence, Icons', () async {
    final fixedNow = DateTime(2026, 12, 22, 12, 0);
    final repo = MemoryPaceRepository(
      initialCategories: defaultPaceCategories(),
      initialTransactions: [
        TransactionItem(
          id: 'tx_milk_1',
          title: 'Whole Milk',
          amount: 4.00,
          isIncome: false,
          categoryId: 'cat_groceries',
          date: DateTime(2026, 12, 2),
          createdAt: DateTime(2026, 12, 2),
        ),
        TransactionItem(
          id: 'tx_milk_2',
          title: 'Whole Milk',
          amount: 4.80,
          isIncome: false,
          categoryId: 'cat_groceries',
          date: DateTime(2026, 12, 18),
          createdAt: DateTime(2026, 12, 18),
        ),
      ],
      initialPlaces: const [
        SavedPlace(
          id: 'p_cafe',
          name: 'Blue Bottle',
          lat: 37.7749,
          lng: -122.4194,
          radiusMeters: 200,
          defaultAmount: 6.50,
          categoryId: 'cat_dining',
        ),
      ],
      initialSettings: const PaceSettings(hasCompletedOnboarding: true),
    );
    final ctrl = PaceController(
      repository: repo,
      clock: () => fixedNow,
      initialAndroidSdkInt: 34,
    );
    await ctrl.init();

    // Time-Machine snapshot replays day-by-day spend
    final earlySnap = ctrl.snapshotAtDay(DateTime(2026, 12, 1), DateTime(2026, 12, 5));
    expect(earlySnap.spent, closeTo(4.00, 0.01));
    final lateSnap = ctrl.snapshotAtDay(DateTime(2026, 12, 1), DateTime(2026, 12, 20));
    expect(lateSnap.spent, closeTo(8.80, 0.01));

    // No-Buy Challenge Arena
    await ctrl.saveChallenge(
      NoBuyChallenge(
        id: 'ch_1',
        title: 'No takeout',
        targetDays: 7,
        dailySavingsEstimate: 15,
        startedAt: DateTime(2026, 12, 20),
      ),
    );
    expect(ctrl.activeChallenges.length, 1);
    expect(ctrl.totalChallengesSaved, closeTo(45, 0.01));
    await ctrl.logChallengeSlip('ch_1');
    expect(ctrl.totalChallengesSaved, closeTo(30, 0.01));

    // Personal CPI Inflation Tracker
    final cpi = ctrl.personalCpi;
    expect(cpi.length, 1);
    expect(cpi.first.changePct, closeTo(20.0, 0.1));

    // Zero-Decision Auto-Budget
    final recs = ctrl.autoBudgetRecommendations(targetSavingsPct: 10);
    expect(recs.length, ctrl.categories.length);

    // Receipt Line-Item Parser skips Subtotal/Total
    final lines = ReceiptLineItemParser.parseLines(
      'Sourdough 6.40\nOlive Oil 14.00\nSubtotal 20.40\nTax 1.63\nTotal 22.03',
      categories: ctrl.categories,
      history: ctrl.transactions,
    );
    expect(lines.length, 2);
    expect(lines.first.title, 'Sourdough');

    // Offline Haversine Geofence matcher
    final matched = PaceInsights.matchNearestPlace(
      places: ctrl.places,
      lat: 37.7750,
      lng: -122.4195,
    );
    expect(matched?.name, 'Blue Bottle');

    // All 5 app icon concepts registered
    expect(AppIconChoice.all.length, 5);
  });
}
