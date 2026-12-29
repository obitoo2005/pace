import 'dart:ui' as ui;

import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/services.dart' show MethodChannel;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pace/data/pace_database.dart';
import 'package:pace/main.dart';
import 'package:pace/theme/pace_theme.dart';
import 'package:pace/models/models.dart';
import 'package:pace/screens/goals_screen.dart';
import 'package:pace/screens/settings_screen.dart';
import 'package:pace/screens/smart_rules_screen.dart';
import 'package:pace/screens/splits_screen.dart';
import 'package:pace/screens/recurring_screen.dart';
import 'package:pace/screens/wallets_screen.dart';
import 'package:pace/services/pace_parsers.dart';
import 'package:pace/state/pace_controller.dart';

final now = DateTime(2026, 12, 12, 12);

TransactionItem entry(String id, {bool pending = false}) => TransactionItem(
  id: id,
  title: 'Bills & Rent',
  amount: 14.50,
  isIncome: false,
  categoryId: 'cat_bills',
  date: now,
  createdAt: now,
  isReimbursable: pending,
);

Future<PaceController> mount(
  WidgetTester tester, {
  List<TransactionItem> items = const [],
  PaceSettings settings = const PaceSettings(
    currencyCode: 'PKR',
    hasCompletedOnboarding: true,
  ),
  Widget Function(PaceController)? screen,
  MemoryPaceRepository? repository,
}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final controller = PaceController(
    initialAndroidSdkInt: 31,
    clock: () => now,
    repository:
        repository ??
        MemoryPaceRepository(
          initialCategories: defaultPaceCategories(),
          initialTransactions: [...items],
          initialSettings: settings,
        ),
  );
  await controller.init();
  addTearDown(controller.dispose);
  await tester.pumpWidget(
    screen == null
        ? PaceApp(controller: controller)
        : MaterialApp(
            theme: PaceTheme.build(
              controller.colorsFor(
                isDark: settings.themeMode == ThemeMode.dark,
              ),
            ),
            home: screen(controller),
          ),
  );
  await tester.pumpAndSettle();
  return controller;
}

extension on WidgetTester {
  Future<void> tapVisible(Finder finder) async {
    await ensureVisible(finder.last);
    await pumpAndSettle();
    await tap(finder.last);
    await pumpAndSettle();
  }

  Future<void> hit(String text) => tapVisible(find.text(text));
  Future<void> fill(int index, String value) =>
      enterText(find.byType(TextField).at(index), value);
}

void main() {
  testWidgets(
    'Privacy masks widget and Live Pulse text and restores it on reveal',
    (t) async {
      const channel = MethodChannel('app.pace.budget/platform');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final updates = <String, Map>{};
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'updateWidget' || call.method == 'updateLivePulse') {
          updates[call.method] = call.arguments as Map;
        }
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final c = await mount(
        t,
        items: [entry('a'), entry('b')],
        settings: const PaceSettings(
          currencyCode: 'PKR',
          hasCompletedOnboarding: true,
          livePulseEnabled: true,
        ),
      );
      for (final hidden in [true, false]) {
        updates.clear();
        await c.togglePrivacyBlur();
        await t.pumpAndSettle();
        final widget = updates['updateWidget']!;
        final pulse = updates['updateLivePulse']!;
        for (final value in [
          widget['remainingText'],
          widget['dailyText'],
          widget['preset1Display'],
          pulse['title'],
          pulse['subtitle'],
        ]) {
          expect(value, contains(hidden ? '••••' : 'Rs '));
        }
      }
    },
  );

  testWidgets(
    'Separate currencies require a received amount and stay separate after restart',
    (t) async {
      final repo = MemoryPaceRepository(
        initialWallets: const [
          WalletAccount(
            id: 'usd',
            name: 'Dollar account',
            currencyCode: 'USD',
            balance: 100,
          ),
          WalletAccount(
            id: 'eur',
            name: 'Euro account',
            currencyCode: 'EUR',
            balance: 50,
            sortOrder: 1,
          ),
        ],
      );
      final c = await mount(
        t,
        repository: repo,
        screen: (c) => WalletsScreen(controller: c),
      );
      await t.hit('Transfer between wallets');
      await t.fill(0, '10');
      await t.hit('Move funds');
      expect(c.walletTotals, {'USD': 100, 'EUR': 50});
      expect(find.textContaining('Enter a positive'), findsOneWidget);
      await t.fill(1, '9.50');
      await t.hit('Move funds');
      expect(c.walletTotals, {'USD': 90, 'EUR': 59.50});
      final reopened = PaceController(
        repository: repo,
        initialAndroidSdkInt: 31,
      );
      addTearDown(reopened.dispose);
      await reopened.init();
      expect(reopened.walletTotals, c.walletTotals);
      expect(reopened.monthSpent, 0);
    },
  );

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('Settings routes open and back out safely in $mode', (t) async {
      final c = await mount(
        t,
        settings: PaceSettings(
          currencyCode: 'PKR',
          themeMode: mode,
          hasCompletedOnboarding: true,
        ),
        screen: (c) => SettingsScreen(controller: c),
      );
      for (final label in [
        'Currency',
        'Monthly budget cap',
        'Budget reset day',
        'Recurring bills',
        'Savings goals',
        'Wallets',
        'Subscription radar',
        'Cooling-Off Vault',
        'Smart auto-rules',
        'Splits & IOUs',
        'Auto-capture payments',
        'No-Buy challenges',
        'Personal CPI',
        'Zero-Decision Auto-Budget',
        'Receipt line-item splitter',
        'Smart places (offline)',
        'Household ledger',
        'Travel mode',
        'App icon',
        'Watch & mini dot widget',
        'NFC tag logger',
        'Local Wi-Fi sync',
        'Encrypted backup (.pace)',
      ]) {
        final row = find.text(label);
        if (row.evaluate().isEmpty) {
          await t.scrollUntilVisible(
            row,
            280,
            scrollable: find.byType(Scrollable).first,
          );
        }
        await t.hit(label);
        expect(
          find.byType(SettingsScreen).evaluate().isEmpty ||
              find.byType(BottomSheet).evaluate().isNotEmpty ||
              find.byType(Dialog).evaluate().isNotEmpty,
          isTrue,
          reason: label,
        );
        if (label == 'Local Wi-Fi sync') {
          await t.hit('Join');
          await t.hit('Connect & merge');
          expect(find.textContaining('Paste a valid'), findsOneWidget);
        }
        if (label == 'Smart places (offline)') {
          await t.tapVisible(find.byTooltip('Add place'));
          await t.fill(0, 'QA Cafe');
          await t.fill(1, '12');
          await t.fill(2, '35.2');
          await t.fill(3, '50.2');
          await t.hit('Save place');
          expect(c.places.single.name, 'QA Cafe');
          await t.tapVisible(find.byIcon(Icons.delete_outline_rounded));
          expect(c.places, isEmpty);
        }
        await t.binding.handlePopRoute();
        await t.pumpAndSettle();
        expect(find.byType(SettingsScreen), findsOneWidget, reason: label);
      }
      expect(c.transactions, isEmpty);
    });
  }
  testWidgets('Receipt rows can be assigned, totaled and saved', (t) async {
    final c = await mount(t);
    await t.hit('Stats');
    await t.tapVisible(find.byTooltip('Receipt line-item split'));
    await t.fill(0, 'Sourdough 6.40\nOlive Oil 14.00');
    await t.hit('Extract items');
    await t.tapVisible(find.text('Mine').first);
    await t.hit('Save 2 items · Rs 20.40');
    expect(c.transactions.length, 2);
    expect(c.totalOwedToMe, 6.40);
    expect(c.monthSpent, 14);
  });

  testWidgets('Pace Curve scrubs and recap renders a local PNG', (t) async {
    await mount(t, items: [entry('a')]);
    await t.hit('Stats');
    final curve = find.byWidgetPredicate(
      (w) =>
          w is GestureDetector &&
          w.onHorizontalDragUpdate != null &&
          w.onTapDown != null,
    );
    final scrub = await t.startGesture(t.getCenter(curve.first));
    await scrub.moveBy(const Offset(65, 0));
    await t.pump();
    await scrub.up();
    await t.pumpAndSettle();
    await t.tapVisible(find.byTooltip('Share recap card'));
    final card = find
        .ancestor(
          of: find.text('PACE RECAP'),
          matching: find.byType(RepaintBoundary),
        )
        .first;
    final boundary = t.renderObject<RenderRepaintBoundary>(card);
    final bytes = await t.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 3);
      try {
        return await image.toByteData(format: ui.ImageByteFormat.png);
      } finally {
        image.dispose();
      }
    });
    expect(bytes!.getUint32(0), 0x89504e47);
  });

  testWidgets('Quick Add salary example logs income', (t) async {
    final c = await mount(t);
    await t.longPress(find.byIcon(Icons.add_rounded));
    await t.pumpAndSettle();
    await t.hit('salary +2400');
    await t.hit('Log Rs 2,400');
    expect(c.transactions.single.isIncome, isTrue);
    expect(c.transactions.single.amount, 2400);
  });

  testWidgets(
    'Travel edits, split calculations and the pending summary keep the paid rate',
    (t) async {
      final tx = entry('foreign')
          .copyWith(originalCurrency: 'EUR', originalAmount: 1);
      final c = await mount(
        t,
        items: [tx],
        settings: const PaceSettings(
          currencyCode: 'PKR',
          travelModeEnabled: true,
          travelCurrencyCode: 'EUR',
          travelExchangeRate: 20,
          hasCompletedOnboarding: true,
        ),
      );
      await t.hit('See all');
      await t.tapVisible(find.byType(Dismissible));
      await t.hit('Split');
      await t.hit('Split bill');
      await t.hit('Apply');
      await t.tapVisible(find.textContaining('Update '));
      expect(c.transactions.single.amount, 14.50);
      expect(c.totalOwedToMe, 7.25);
      await t.drag(find.text('Income'), const Offset(-245, 0));
      await t.pumpAndSettle();
      await t.tapVisible(
        find.descendant(
          of: find.byType(ListView),
          matching: find.text('Pending'),
        ),
      );
      expect(find.text('Rs 7.25 pending'), findsOneWidget);
    },
  );

  testWidgets('Mark settled removes the IOU', (t) async {
    final c = await mount(
      t,
      items: [entry('pending', pending: true)],
      screen: (c) => SplitsScreen(controller: c),
    );
    await t.hit('Mark settled');
    expect(c.totalOwedToMe, 0);
    expect(c.pendingSplitTransactions, isEmpty);
  });

  testWidgets('Auto-tune slider applies proposed limits', (t) async {
    final c = await mount(t, items: [entry('test')]);
    await t.hit('Plan');
    await t.hit('Auto-tune');
    await t.tapVisible(find.byType(Slider).last);
    final expected = c.autoBudgetRecommendations(targetSavingsPct: 20);
    await t.hit('Apply limits');
    for (final rec in expected) {
      expect(
        c.categoryById(rec.category.id)!.monthlyLimit,
        rec.recommendedLimit,
      );
    }
  });

  for (final sample in [false, true]) {
    testWidgets('Onboarding with keyboard and sample = $sample', (t) async {
      final c = await mount(t, settings: const PaceSettings());
      await t.hit('Rs PKR');
      await t.fill(0, '1200');
      t.view.viewInsets = const FakeViewPadding(bottom: 900);
      await t.pumpAndSettle();
      await t.hit(sample ? 'Preview with sample data' : 'Start fresh');
      expect(c.settings.hasCompletedOnboarding, isTrue);
      expect(c.settings.currencyCode, 'PKR');
      expect(c.transactions.isNotEmpty, sample);
      expect(c.settings.monthlyBudgetOverride, sample ? isNull : 1200);
    });
  }
  testWidgets(
    'Plan color and icon selection, category creation, edit and deletion',
    (t) async {
      final c = await mount(t);
      await t.hit('Plan');
      await t.hit('Add category');
      await t.fill(0, 'QA');
      await t.fill(1, '120');
      await t.tapVisible(find.byKey(const ValueKey('category-color-butter')));
      await t.tapVisible(find.byIcon(Icons.flight_rounded));
      await t.hit('Create category');
      final category = c.categories.singleWhere((cat) => cat.name == 'QA');
      expect(category.monthlyLimit, 120);
      expect(category.colorKey, 'butter');
      expect(category.iconKey, 'travel');
      await t.hit('QA');
      await t.fill(0, 'QA 2');
      await t.hit('Save changes');
      await t.hit('QA 2');
      await t.tapVisible(find.byTooltip('Delete category'));
      expect(c.categoryById(category.id), isNull);
    },
  );
  testWidgets('Calendar date, keypad operators, income and Stats periods', (
    t,
  ) async {
    final c = await mount(t);
    await t.hit('Stats');
    await t.hit('Year');
    await t.hit('Cal');
    await t.hit('8');
    await t.tapVisible(find.byIcon(Icons.add_circle_outline_rounded));
    await t.hit('Income');
    for (final key in ['8', '+', '4', '×', '3', '÷', '2', '-', '1', '=']) {
      await t.hit(key);
    }
    await t.hit('Save Rs 13');
    expect(c.transactions.single.amount, 13);
    expect(c.transactions.single.isIncome, isTrue);
    expect(c.transactions.single.date.day, 8);
    await t.hit('Month');
  });
  testWidgets('New challenge supports slip and completion', (t) async {
    final c = await mount(t);
    await t.tapVisible(find.textContaining('No-Buy'));
    await t.tapVisible(find.byTooltip('New challenge'));
    await t.fill(0, 'QA pledge');
    await t.fill(1, '7');
    await t.hit('14 days');
    await t.hit('Start challenge');
    await t.hit('Slip');
    expect(c.challenges.single.slips, 1);
    await t.hit('Done');
    expect(c.challenges.single.completed, isTrue);
  });
  testWidgets('Should I buy can pause an expense and skip the purchase', (
    t,
  ) async {
    final c = await mount(t);
    await t.hit('Should I buy?');
    await t.fill(0, 'QA item');
    await t.fill(1, '42');
    await t.pumpAndSettle();
    await t.hit('Wait 48 hours');
    expect(c.coolingOffItems.single.isWaiting, isTrue);
    if (find.text('Skip & save').evaluate().isEmpty) {
      await t.tapVisible(find.textContaining('Vault ·'));
    }
    await t.hit('Skip & save');
    expect(c.totalSavedBySkipping, 42);
    expect(c.transactions, isEmpty);
  });
  testWidgets('Create and delete a Smart Rule', (t) async {
    final c = await mount(t, screen: (c) => SmartRulesScreen(controller: c));
    await t.hit('New rule');
    await t.fill(0, 'qa coffee');
    await t.hit('Create rule');
    expect(c.smartRules.single.pattern, 'qa coffee');
    await t.tapVisible(find.textContaining('qa coffee'));
    await t.tapVisible(find.byIcon(Icons.delete_outline_rounded));
    expect(c.smartRules, isEmpty);
  });

  test(
    'First-run categories allow saves and Undo to survive a restart',
    () async {
      final repo = MemoryPaceRepository();
      PaceController create() => PaceController(
        initialAndroidSdkInt: 31,
        clock: () => now,
        repository: repo,
      );
      final c = create();
      addTearDown(c.dispose);
      await c.init();
      await c.completeOnboarding(currencyCode: 'PKR', loadSample: false);
      final original = entry('first');
      await c.saveTransaction(original);
      expect((await repo.loadTransactions()).single.id, original.id);
      await c.deleteTransaction(original.id);
      await c.restoreTransaction(original);
      final reopened = create();
      addTearDown(reopened.dispose);
      await reopened.init();
      expect(reopened.transactions.single.toMap(), original.toMap());
    },
  );

  testWidgets('Replay resets on month change and privacy masks Plan and Log', (
    t,
  ) async {
    final c = await mount(t, items: [entry('a'), entry('b')]);
    expect(c.subscriptionRadar, isEmpty);
    expect(c.formatMoney(14.50), 'Rs 14.50');
    expect(MathExpressionEvaluator.evaluate('5+3/0'), isNull);
    await t.tapVisible(find.byType(Slider));
    expect(find.textContaining('left on this day'), findsOneWidget);
    await t.fling(
      find.textContaining('left on this day'),
      const Offset(265, 0),
      1200,
    );
    await t.pumpAndSettle();
    expect(find.text('NOV 2026'), findsOneWidget);
    expect(find.textContaining('left on this day'), findsNothing);
    c.shiftMonth(1);
    await c.togglePrivacyBlur();
    await t.pumpAndSettle();
    await t.hit('See all');
    expect(find.textContaining('Rs '), findsNothing);
    await t.hit('Income');
    expect(find.text('No matching entries'), findsOneWidget);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    await t.hit('Plan');
    expect(find.textContaining('Rs '), findsNothing);
  });

  testWidgets(
    'Quick Add pending, search, swipe and Undo use the payday cycle',
    (t) async {
      final c = await mount(
        t,
        settings: const PaceSettings(
          currencyCode: 'PKR',
          monthStartDay: 15,
          hasCompletedOnboarding: true,
          themeMode: ThemeMode.dark,
        ),
      );
      await t.longPress(find.byIcon(Icons.add_rounded));
      await t.pumpAndSettle();
      await t.fill(0, '14.50 uber yesterday #pending');
      await t.pumpAndSettle();
      await t.hit('Log Rs 14.50');
      expect(c.selectedMonth, DateTime(2026, 11));
      expect(c.transactions.single.isReimbursable, isTrue);
      expect(find.text('RECENT'), findsOneWidget);
      await t.hit('See all');
      await t.fill(0, 'Uber');
      await t.pumpAndSettle();
      await t.drag(find.text('Income'), const Offset(-245, 0));
      await t.pumpAndSettle();
      await t.tapVisible(
        find.descendant(
          of: find.byType(ListView),
          matching: find.text('Pending'),
        ),
      );
      expect(find.text('Rs 14.50 pending'), findsOneWidget);
      await t.drag(find.byType(Dismissible), const Offset(-300, 0));
      await t.pumpAndSettle();
      expect(c.transactions, isEmpty);
      await t.hit('Undo');
      expect(c.transactions.single.title, 'Uber');
    },
  );

  testWidgets(
    'Editing with travel mode off preserves conversion, wallet and split controls',
    (t) async {
      final tx = entry('travel').copyWith(
        originalCurrency: 'EUR',
        originalAmount: 1,
        walletId: 'bank',
        note: 'Test',
      );
      final c = await mount(t, items: [tx]);
      await t.hit('See all');
      await t.tapVisible(find.byType(Dismissible));
      await t.tapVisible(find.byTooltip('Done editing note'));
      expect(find.text('Receipt'), findsOneWidget);
      await t.hit('Split');
      await t.hit('Split bill');
      await t.hit('Apply');
      await t.hit('Update Rs 14.50');
      final saved = c.transactions.single;
      expect(saved.amount, 14.50);
      expect(saved.originalCurrency, 'EUR');
      expect(saved.originalAmount, 1);
      expect(saved.walletId, 'bank');
      expect(saved.splits.single.amount, 7.25);
      await t.tapVisible(find.byType(Dismissible));
      await t.tapVisible(find.byTooltip('Delete'));
      expect(c.transactions, isEmpty);
    },
  );

  testWidgets('Goal creation, deposit, withdrawal, edit and deletion', (
    t,
  ) async {
    final c = await mount(t, screen: (c) => GoalsScreen(controller: c));
    await t.hit('Add goal');
    await t.fill(0, 'QA Trip');
    await t.fill(1, '100');
    await t.hit('Create goal');
    await t.hit('+ Deposit');
    await t.fill(0, '40');
    await t.hit('Deposit');
    expect(c.totalGoalsSaved, 40);
    await t.hit('Withdraw');
    await t.fill(0, '10');
    await t.hit('Withdraw');
    expect(c.totalGoalsSaved, 30);
    await t.hit('QA Trip');
    await t.fill(0, 'QA Trip 2');
    await t.hit('Save changes');
    await t.hit('QA Trip 2');
    await t.tapVisible(find.byIcon(Icons.delete_outline_rounded));
    expect(c.savingsGoals, isEmpty);
  });

  testWidgets('Recurring expense editor saves, updates and deletes', (t) async {
    final c = await mount(t, screen: (c) => RecurringScreen(controller: c));
    await t.hit('Add recurring');
    await t.fill(0, 'QA Bill');
    await t.fill(1, '42');
    await t.hit('Add recurring');
    await t.hit('QA Bill');
    await t.fill(1, '43');
    await t.hit('Save changes');
    expect(c.recurringRules.single.amount, 43);
    await t.hit('QA Bill');
    await t.tapVisible(find.byIcon(Icons.delete_outline_rounded));
    expect(c.recurringRules, isEmpty);
  });

  testWidgets('Wallet creation, transfer, rename and deletion', (t) async {
    final c = await mount(t, screen: (c) => WalletsScreen(controller: c));
    for (final name in ['QA Bank', 'QA Cash']) {
      await t.tapVisible(find.byTooltip('Add wallet'));
      await t.fill(0, name);
      await t.fill(1, '100');
      await t.hit('Create wallet');
    }
    await t.hit('Transfer between wallets');
    await t.fill(0, '35');
    await t.hit('Move funds');
    expect(c.wallets.map((w) => w.balance), unorderedEquals([65, 135]));
    await t.hit('QA Cash');
    await t.fill(0, 'QA Pocket');
    await t.hit('Save wallet');
    for (final name in ['QA Pocket', 'QA Bank']) {
      await t.hit(name);
      await t.tapVisible(find.byIcon(Icons.delete_outline_rounded));
    }
    expect(c.wallets, isEmpty);
  });
}
