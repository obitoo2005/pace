import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pace/data/pace_database.dart';
import 'package:pace/models/models.dart';
import 'package:pace/screens/coach_screen.dart';
import 'package:pace/services/pace_coach.dart';
import 'package:pace/state/pace_controller.dart';
import 'package:pace/theme/pace_theme.dart';

void main() {
  test('Quiet hours, daily cap, and 48h cooldown guardrails work', () {
    final settings = const PaceSettings(
      smartCoachEnabled: true,
      coachQuietStartHour: 22,
      coachQuietEndHour: 8,
    );

    // Overnight quiet hours: 22:00 - 07:59
    expect(
      PaceCoach.isInQuietHours(
        now: DateTime(2026, 12, 20, 23, 15),
        quietStartHour: 22,
        quietEndHour: 8,
      ),
      isTrue,
    );
    expect(
      PaceCoach.isInQuietHours(
        now: DateTime(2026, 12, 20, 7, 30),
        quietStartHour: 22,
        quietEndHour: 8,
      ),
      isTrue,
    );
    expect(
      PaceCoach.isInQuietHours(
        now: DateTime(2026, 12, 20, 12, 0),
        quietStartHour: 22,
        quietEndHour: 8,
      ),
      isFalse,
    );

    // Daily cap blocks second proactive nudge on same date
    final capped = settings.copyWith(lastCoachNotifDate: '2026-12-20');
    expect(
      PaceCoach.canSendProactiveNotification(
        now: DateTime(2026, 12, 20, 14, 0),
        settings: capped,
      ),
      isFalse,
    );
    expect(
      PaceCoach.canSendProactiveNotification(
        now: DateTime(2026, 12, 21, 14, 0),
        settings: capped,
      ),
      isTrue,
    );

    // 48h category cooldown blocks repeating alerts on same category
    final cooling = settings.copyWith(
      coachCategoryCooldowns: {
        'cat_dining': DateTime(2026, 12, 20, 10, 0).millisecondsSinceEpoch,
      },
    );
    expect(
      PaceCoach.canSendProactiveNotification(
        now: DateTime(2026, 12, 21, 12, 0),
        settings: cooling,
        categoryId: 'cat_dining',
      ),
      isFalse,
    );
    expect(
      PaceCoach.canSendProactiveNotification(
        now: DateTime(2026, 12, 22, 12, 0),
        settings: cooling,
        categoryId: 'cat_dining',
      ),
      isTrue,
    );
  });

  test('Smart Coach generates and applies rebalance, sweep, recurring, duplicate, vault, and mute actions', () async {
    final fixedNow = DateTime(2026, 12, 28, 12, 0);
    final repo = MemoryPaceRepository(
      initialCategories: const [
        BudgetCategory(
          id: 'cat_dining',
          name: 'Dining Out',
          iconKey: 'dining',
          colorKey: 'butter',
          monthlyLimit: 100,
          sortOrder: 0,
        ),
        BudgetCategory(
          id: 'cat_fun',
          name: 'Fun',
          iconKey: 'shopping',
          colorKey: 'peach',
          monthlyLimit: 500,
          sortOrder: 1,
        ),
      ],
      initialTransactions: [
        // Over Dining Out ($160 / $100) + duplicate pair within 5 minutes
        TransactionItem(
          id: 'dup_1',
          title: 'Ramen Bar',
          amount: 80,
          isIncome: false,
          categoryId: 'cat_dining',
          date: DateTime(2026, 12, 28, 11, 0),
          createdAt: DateTime(2026, 12, 28, 11, 0),
        ),
        TransactionItem(
          id: 'dup_2',
          title: 'Ramen Bar',
          amount: 80,
          isIncome: false,
          categoryId: 'cat_dining',
          date: DateTime(2026, 12, 28, 11, 3),
          createdAt: DateTime(2026, 12, 28, 11, 3),
        ),
        // Repeating merchant across 2 months for auto-promote recurring
        TransactionItem(
          id: 'fib_1',
          title: 'Fiber Net',
          amount: 45,
          isIncome: false,
          categoryId: 'cat_fun',
          date: DateTime(2026, 11, 15, 9, 0),
          createdAt: DateTime(2026, 11, 15, 9, 0),
        ),
        TransactionItem(
          id: 'fib_2',
          title: 'Fiber Net',
          amount: 45,
          isIncome: false,
          categoryId: 'cat_fun',
          date: DateTime(2026, 12, 15, 9, 0),
          createdAt: DateTime(2026, 12, 15, 9, 0),
        ),
      ],
      initialSavingsGoals: const [
        SavingsGoal(
          id: 'g_laptop',
          name: 'Laptop',
          targetAmount: 1000,
          savedAmount: 200,
        ),
      ],
      initialCoolingOff: [
        CoolingOffItem(
          id: 'cool_ready',
          title: 'AirPods',
          amount: 199,
          createdAt: DateTime(2026, 12, 25, 10, 0),
          expiresAt: DateTime(2026, 12, 27, 10, 0),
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

    final tips = ctrl.coachTips;
    expect(tips.any((t) => t.kind == CoachTipKind.vaultReady), isTrue);
    expect(tips.any((t) => t.kind == CoachTipKind.duplicate), isTrue);
    expect(tips.any((t) => t.kind == CoachTipKind.rebalance), isTrue);
    expect(tips.any((t) => t.kind == CoachTipKind.goalSweep), isTrue);
    expect(tips.any((t) => t.kind == CoachTipKind.promoteRecurring), isTrue);

    // One-tap envelope rebalance shifts money from Fun -> Dining Out
    final rebal = tips.firstWhere((t) => t.kind == CoachTipKind.rebalance);
    final okRebal = await ctrl.applyCoachRebalance(rebal);
    expect(okRebal, isTrue);
    expect(ctrl.categoryById('cat_dining')!.monthlyLimit, greaterThan(100));
    expect(ctrl.categoryById('cat_fun')!.monthlyLimit, lessThan(500));

    // One-tap goal sweep increases Laptop savedAmount and mutes tip
    final sweep = tips.firstWhere((t) => t.kind == CoachTipKind.goalSweep);
    final okSweep = await ctrl.applyCoachGoalSweep(sweep);
    expect(okSweep, isTrue);
    expect(ctrl.savingsGoals.first.savedAmount, greaterThan(200));

    // Promote recurring creates a recurring rule
    final promote =
        tips.firstWhere((t) => t.kind == CoachTipKind.promoteRecurring);
    final okPromote = await ctrl.promoteCoachRecurring(promote);
    expect(okPromote, isTrue);
    expect(ctrl.recurringRules.any((r) => r.title == 'Fiber Net'), isTrue);

    // Reset muted tips clears muted keys
    expect(ctrl.settings.mutedCoachTipKeys, isNotEmpty);
    await ctrl.resetMutedCoachTips();
    expect(ctrl.settings.mutedCoachTipKeys, isEmpty);
  });

  testWidgets('CoachScreen renders cleanly in Light and Dark on 360dp phone',
      (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final fixedNow = DateTime(2026, 12, 22, 12, 0);
    final repo = MemoryPaceRepository(
      initialCategories: defaultPaceCategories(),
      initialTransactions: buildSampleTransactions(fixedNow),
      initialSettings: const PaceSettings(hasCompletedOnboarding: true),
    );
    final ctrl = PaceController(
      repository: repo,
      clock: () => fixedNow,
      initialAndroidSdkInt: 34,
    );
    await ctrl.init();

    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: PaceTheme.build(PaceColors.light),
          darkTheme: PaceTheme.build(PaceColors.dark),
          themeMode: mode,
          home: CoachScreen(controller: ctrl),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Smart Coach'), findsWidgets);
      expect(find.text('RECOMMENDATIONS'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });
}
