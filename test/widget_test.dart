import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pace/data/pace_database.dart';
import 'package:pace/main.dart';
import 'package:pace/models/models.dart';
import 'package:pace/state/pace_controller.dart';

void main() {
  test('Budget math matches exact mockup figures', () async {
    // Dec 22, 2026 -> 10 days remaining inclusive (22..31)
    final fixedNow = DateTime(2026, 12, 22, 12, 0);
    final repo = MemoryPaceRepository(
      initialCategories: defaultPaceCategories(),
      initialTransactions: buildSampleTransactions(fixedNow),
      initialSettings: const PaceSettings(
        currencyCode: 'USD',
        hasCompletedOnboarding: true,
      ),
    );
    final ctrl = PaceController(repository: repo, clock: () => fixedNow);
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
    final ctrl = PaceController(repository: repo, clock: () => fixedNow);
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

  testWidgets('Navigates across all main tabs and opens Add Expense sheet',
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
    final ctrl = PaceController(repository: repo, clock: () => fixedNow);
    await ctrl.init();

    await tester.pumpWidget(PaceApp(controller: ctrl));
    await tester.pumpAndSettle();

    // Home screen
    expect(find.text('December'), findsOneWidget);
    expect(find.text('\$820'), findsOneWidget);
    expect(find.text('\$82 / day · 10 days left'), findsOneWidget);

    // Open Add Expense sheet
    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Expense'), findsOneWidget);
    expect(find.text('Income'), findsOneWidget);
    expect(find.text('Save'), findsOneWidget);

    // Enter 42.50 and save
    await tester.tap(find.text('4'));
    await tester.tap(find.text('2'));
    await tester.tap(find.text('.'));
    await tester.tap(find.text('5'));
    await tester.tap(find.text('0'));
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    // Remaining should update smoothly
    expect(ctrl.monthSpent, closeTo(1622.50, 0.01));

    // Switch to Budgets
    await tester.tap(find.text('Budgets'));
    await tester.pumpAndSettle();
    expect(find.text('Bills & Rent'), findsOneWidget);
    expect(find.text('Groceries'), findsOneWidget);

    // Switch to Log
    await tester.tap(find.text('Log'));
    await tester.pumpAndSettle();
    expect(find.text('Whole Foods'), findsOneWidget);

    // Switch to Summary
    await tester.tap(find.text('Summary'));
    await tester.pumpAndSettle();
    expect(find.text('BY CATEGORY'), findsOneWidget);
    expect(find.text('AVG / DAY'), findsOneWidget);

    // Toggle to Year view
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
    final ctrl = PaceController(repository: repo);
    await ctrl.init();

    await tester.pumpWidget(PaceApp(controller: ctrl));
    await tester.pumpAndSettle();

    expect(find.text('Pace'), findsOneWidget);
    expect(find.text('Start fresh'), findsOneWidget);
    expect(find.text('Preview with sample data'), findsOneWidget);
  });
}
