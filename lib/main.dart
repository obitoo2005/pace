import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'screens/add_expense_sheet.dart';
import 'screens/budgets_screen.dart';
import 'screens/home_screen.dart';
import 'screens/log_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/summary_screen.dart';
import 'state/pace_controller.dart';
import 'theme/pace_theme.dart';
import 'widgets/pace_widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  final controller = PaceController();
  await controller.init();
  runApp(PaceApp(controller: controller));
}

class PaceApp extends StatelessWidget {
  const PaceApp({super.key, required this.controller});

  final PaceController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        return MaterialApp(
          title: 'Pace',
          debugShowCheckedModeBanner: false,
          theme: PaceTheme.build(PaceColors.light),
          darkTheme: PaceTheme.build(PaceColors.dark),
          themeMode: controller.settings.themeMode,
          builder: (context, child) {
            final isDark = Theme.of(context).brightness == Brightness.dark;
            return AnnotatedRegion<SystemUiOverlayStyle>(
              value: PaceTheme.overlayStyle(isDark),
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: !controller.isReady
              ? const _SplashView()
              : (!controller.settings.hasCompletedOnboarding
                  ? OnboardingScreen(controller: controller)
                  : PaceShell(controller: controller)),
        );
      },
    );
  }
}

class _SplashView extends StatelessWidget {
  const _SplashView();

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    return Scaffold(
      backgroundColor: c.background,
      body: Center(
        child: PaceProgressRing(
          progress: 0.66,
          activeColor: c.sage,
          trackColor: c.ringTrack,
          size: 56,
          strokeWidth: 5,
          child: const SizedBox.shrink(),
        ),
      ),
    );
  }
}

class PaceShell extends StatefulWidget {
  const PaceShell({super.key, required this.controller});

  final PaceController controller;

  @override
  State<PaceShell> createState() => _PaceShellState();
}

class _PaceShellState extends State<PaceShell> {
  int _tab = 0;
  String? _logFilterCategoryId;

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SettingsScreen(controller: widget.controller),
      ),
    );
  }

  void _openLog(String? categoryId) {
    setState(() {
      _logFilterCategoryId = categoryId;
      _tab = 2;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final screens = [
      HomeScreen(
        controller: widget.controller,
        onOpenSettings: _openSettings,
        onOpenBudgets: () => setState(() => _tab = 1),
        onOpenLogForCategory: _openLog,
        onAddExpense: () => showAddExpenseSheet(
          context,
          controller: widget.controller,
        ),
      ),
      BudgetsScreen(controller: widget.controller),
      LogScreen(
        controller: widget.controller,
        initialCategoryId: _logFilterCategoryId,
      ),
      SummaryScreen(controller: widget.controller),
    ];

    return Scaffold(
      backgroundColor: c.background,
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, anim) => FadeTransition(
          opacity: anim,
          child: child,
        ),
        child: KeyedSubtree(
          key: ValueKey(_tab),
          child: screens[_tab],
        ),
      ),
      bottomNavigationBar: PaceBottomBar(
        currentIndex: _tab,
        onTap: (index) {
          setState(() {
            if (index == 2 && _tab != 2) {
              _logFilterCategoryId = null;
            }
            _tab = index;
          });
        },
      ),
    );
  }
}
