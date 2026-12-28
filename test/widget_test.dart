import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pace/data/pace_database.dart';
import 'package:pace/main.dart';
import 'package:pace/models/models.dart';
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

    expect(find.text('December'), findsOneWidget);
    expect(find.text('\$820'), findsOneWidget);
    expect(find.text('\$82 / day · 10 days left'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('4'));
    await tester.tap(find.text('2'));
    await tester.tap(find.text('.'));
    await tester.tap(find.text('5'));
    await tester.tap(find.text('0'));
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(ctrl.monthSpent, closeTo(1622.50, 0.01));

    await tester.tap(find.text('Budgets'));
    await tester.pumpAndSettle();
    expect(find.text('Bills & Rent'), findsOneWidget);
    expect(find.text('Recurring'), findsOneWidget);

    await tester.tap(find.text('Log'));
    await tester.pumpAndSettle();
    expect(find.text('Whole Foods'), findsOneWidget);

    await tester.tap(find.text('Summary'));
    await tester.pumpAndSettle();
    expect(find.text('BY CATEGORY'), findsOneWidget);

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

    expect(find.text('December'), findsOneWidget);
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
    await tester.tap(find.text('Budgets'));
    await tester.pumpAndSettle();
    expect(find.text('Bills & Rent'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Log'));
    await tester.pumpAndSettle();
    expect(find.text('Whole Foods'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Summary'));
    await tester.pumpAndSettle();
    expect(find.text('AVG / DAY'), findsOneWidget);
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

    await tester.tap(find.text('Budgets'));
    await tester.pumpAndSettle();
    expect(find.text('Goals'), findsOneWidget);

    await tester.tap(find.text('Goals'));
    await tester.pumpAndSettle();
    expect(find.text('Trip to Japan'), findsOneWidget);
    expect(find.text('+ Deposit'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Summary'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cal'));
    await tester.pumpAndSettle();
    expect(find.text('M'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
