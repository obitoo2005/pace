import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pace/data/pace_database.dart';
import 'package:pace/main.dart';
import 'package:pace/models/models.dart';
import 'package:pace/screens/add_expense_sheet.dart';
import 'package:pace/state/pace_controller.dart';
import 'package:pace/theme/pace_theme.dart';

const _gym = BudgetCategory(
  id: 'cat_gym',
  name: 'Gym',
  iconKey: 'other',
  colorKey: 'sage',
  monthlyLimit: 40,
  sortOrder: 0,
);

const _dining = BudgetCategory(
  id: 'cat_dining',
  name: 'Dining Out',
  iconKey: 'dining',
  colorKey: 'peach',
  monthlyLimit: 100,
  sortOrder: 1,
);

Future<PaceController> _controller(List<BudgetCategory> categories) async {
  final controller = PaceController(
    initialAndroidSdkInt: 31,
    clock: () => DateTime(2026, 12, 22, 12),
    repository: MemoryPaceRepository(
      initialCategories: categories,
      initialSettings: const PaceSettings(
        currencyCode: 'GBP',
        hasCompletedOnboarding: true,
      ),
    ),
  );
  await controller.init();
  return controller;
}

void main() {
  testWidgets(
    'Single category auto-selects but expense can still be saved as None',
    (t) async {
      t.view.physicalSize = const Size(1080, 2400);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);
      final controller = await _controller(const [_gym]);
      addTearDown(controller.dispose);

      await t.pumpWidget(PaceApp(controller: controller));
      await t.pumpAndSettle();
      await t.tap(find.byIcon(Icons.add_rounded));
      await t.pumpAndSettle();

      // Only one category exists → auto-selected.
      expect(find.text('Gym'), findsOneWidget);
      expect(find.text('None'), findsNothing);

      // The picker offers None and lets the user clear the selection.
      await t.tap(find.text('Category'));
      await t.pumpAndSettle();
      expect(find.text('None'), findsOneWidget);
      await t.tap(find.text('None'));
      await t.pumpAndSettle();
      expect(find.text('None'), findsOneWidget);
      expect(find.text('Gym'), findsNothing);

      await t.tap(find.text('2'));
      await t.tap(find.text('5'));
      await t.pump();
      await t.tap(find.textContaining('Save '));
      await t.pumpAndSettle();

      expect(controller.transactions, hasLength(1));
      expect(controller.transactions.first.amount, closeTo(25, 0.001));
      expect(controller.transactions.first.categoryId, isNull);
    },
  );

  testWidgets(
    'With multiple categories the default is None and saves uncategorized',
    (t) async {
      t.view.physicalSize = const Size(1080, 2400);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);
      final controller = await _controller(const [_gym, _dining]);
      addTearDown(controller.dispose);

      await t.pumpWidget(PaceApp(controller: controller));
      await t.pumpAndSettle();
      await t.tap(find.byIcon(Icons.add_rounded));
      await t.pumpAndSettle();

      // No category preselected when several exist.
      expect(find.text('None'), findsOneWidget);

      await t.tap(find.text('1'));
      await t.tap(find.text('2'));
      await t.pump();
      await t.tap(find.textContaining('Save '));
      await t.pumpAndSettle();

      expect(controller.transactions, hasLength(1));
      expect(controller.transactions.first.amount, closeTo(12, 0.001));
      expect(controller.transactions.first.categoryId, isNull);
    },
  );

  testWidgets(
    'Editing an uncategorized expense keeps it uncategorized with one category',
    (t) async {
      t.view.physicalSize = const Size(1080, 2400);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);
      final controller = await _controller(const [_gym]);
      addTearDown(controller.dispose);
      final existing = TransactionItem(
        id: 'tx_uncat',
        title: 'Expense',
        amount: 10,
        isIncome: false,
        categoryId: null,
        date: DateTime(2026, 12, 22, 9),
        createdAt: DateTime(2026, 12, 22, 9),
      );
      await controller.saveTransaction(existing);

      await t.pumpWidget(
        MaterialApp(
          theme: PaceTheme.build(controller.colorsFor(isDark: false)),
          home: Scaffold(
            body: Builder(
              builder: (ctx) => TextButton(
                onPressed: () => showAddExpenseSheet(
                  ctx,
                  controller: controller,
                  editing: existing,
                ),
                child: const Text('Open edit'),
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.text('Open edit'));
      await t.pumpAndSettle();

      expect(find.text('None'), findsOneWidget);
      expect(find.text('Gym'), findsNothing);

      await t.tap(find.textContaining('Update '));
      await t.pumpAndSettle();

      expect(controller.transactions, hasLength(1));
      expect(controller.transactions.first.categoryId, isNull);
    },
  );
}
