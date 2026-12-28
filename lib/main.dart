import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:material_ui/material_ui.dart';

import 'models/models.dart';
import 'screens/add_expense_sheet.dart';
import 'screens/auto_capture_screen.dart';
import 'screens/budgets_screen.dart';
import 'screens/home_screen.dart';
import 'screens/lock_screen.dart';
import 'screens/log_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/quick_add_sheet.dart';
import 'screens/settings_screen.dart';
import 'screens/summary_screen.dart';
import 'services/pace_platform.dart';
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

class PaceApp extends StatefulWidget {
  const PaceApp({super.key, required this.controller});

  final PaceController controller;

  @override
  State<PaceApp> createState() => _PaceAppState();
}

class _PaceAppState extends State<PaceApp> with WidgetsBindingObserver {
  final LocalAuthentication _auth = LocalAuthentication();
  bool _unlocked = false;
  bool _authBusy = false;
  String? _authError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _unlocked = !widget.controller.settings.biometricLockEnabled;
    if (!_unlocked) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _authenticate());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused &&
        widget.controller.settings.biometricLockEnabled) {
      setState(() {
        _unlocked = false;
        _authError = null;
      });
    } else if (state == AppLifecycleState.resumed) {
      if (widget.controller.androidSdkInt > 0) {
        widget.controller.syncPlatformQueues();
      }
      if (widget.controller.settings.biometricLockEnabled &&
          !_unlocked &&
          !_authBusy) {
        _authenticate();
      }
    }
  }

  Future<void> _authenticate() async {
    if (_authBusy) return;
    setState(() {
      _authBusy = true;
      _authError = null;
    });
    try {
      final ok = await _auth.authenticate(
        localizedReason: 'Unlock Pace to view your budget',
        persistAcrossBackgrounding: true,
      );
      if (mounted) {
        setState(() {
          _unlocked = ok;
          _authError = ok ? null : 'Authentication cancelled';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _unlocked = false;
          _authError = 'Tap Unlock to try again';
        });
      }
    } finally {
      if (mounted) setState(() => _authBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final lockActive =
            widget.controller.settings.biometricLockEnabled && !_unlocked;
        return MaterialApp(
          title: 'Pace',
          debugShowCheckedModeBanner: false,
          theme: PaceTheme.build(widget.controller.colorsFor(isDark: false)),
          darkTheme: PaceTheme.build(widget.controller.colorsFor(isDark: true)),
          themeMode: widget.controller.settings.themeMode,
          builder: (context, child) {
            final isDark = Theme.of(context).brightness == Brightness.dark;
            return AnnotatedRegion<SystemUiOverlayStyle>(
              value: PaceTheme.overlayStyle(isDark),
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: !widget.controller.isReady
              ? const _SplashView()
              : (lockActive
                  ? LockScreen(
                      onUnlock: _authenticate,
                      busy: _authBusy,
                      errorMessage: _authError,
                    )
                  : (!widget.controller.settings.hasCompletedOnboarding
                      ? OnboardingScreen(controller: widget.controller)
                      : PaceShell(controller: widget.controller))),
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
  bool _sheetOpen = false;

  @override
  void initState() {
    super.initState();
    PacePlatform.setHandlers(
      onAction: _handlePlatformAction,
      onShake: () {
        if (widget.controller.settings.shakeToBlurEnabled && mounted) {
          HapticFeedback.selectionClick();
          widget.controller.togglePrivacyBlur();
        }
      },
    );
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final action = await PacePlatform.consumeLaunchAction();
      if (action != null && mounted) _handlePlatformAction(action);
    });
  }

  @override
  void dispose() {
    PacePlatform.setHandlers(onAction: null, onShake: null);
    super.dispose();
  }

  void _handlePlatformAction(PacePlatformAction action) {
    if (!mounted) return;
    switch (action.action) {
      case 'add_expense':
        if (!_sheetOpen) {
          setState(() => _tab = 0);
          _openAddExpense();
        }
      case 'shared_receipt':
        if (!_sheetOpen && action.payload != null) {
          _openAddExpense(initialReceiptPath: action.payload);
        }
      case 'shared_text':
        if (!_sheetOpen && action.payload != null) {
          _openQuickAdd(initialText: action.payload);
        }
      case 'open_captures':
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => AutoCaptureScreen(controller: widget.controller),
          ),
        );
      case 'scan_receipt':
        if (!_sheetOpen) {
          setState(() => _tab = 0);
          _openAddExpense();
        }
      case 'nfc_log':
        if (action.payload != null) {
          _handleNfcLog(action.payload!);
        }
    }
  }

  Future<void> _handleNfcLog(String rawUri) async {
    final uri = Uri.tryParse(rawUri);
    if (uri == null) return;
    final title = (uri.queryParameters['title'] ?? 'NFC Expense').trim();
    final amount = double.tryParse(uri.queryParameters['amount'] ?? '') ?? 0;
    final catId = uri.queryParameters['cat'];
    if (amount <= 0) return;

    final tx = TransactionItem(
      id: 'nfc_${DateTime.now().microsecondsSinceEpoch}',
      title: title.isEmpty ? 'NFC Expense' : title,
      amount: amount,
      isIncome: false,
      categoryId: catId != null && widget.controller.categoryById(catId) != null
          ? catId
          : widget.controller.categories.firstOrNull?.id,
      date: widget.controller.now,
      note: 'Logged via NFC tag',
      createdAt: widget.controller.now,
    );
    await widget.controller.saveTransaction(tx);
    if (!mounted) return;
    HapticFeedback.heavyImpact();
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Logged ${widget.controller.formatMoney(amount)} · ${tx.title}',
          ),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => widget.controller.deleteTransaction(tx.id),
          ),
        ),
      );
  }

  Future<void> _openAddExpense({String? initialReceiptPath}) async {
    _sheetOpen = true;
    await showAddExpenseSheet(
      context,
      controller: widget.controller,
      initialReceiptPath: initialReceiptPath,
    );
    _sheetOpen = false;
  }

  Future<void> _openQuickAdd({String? initialText}) async {
    _sheetOpen = true;
    await showQuickAddSheet(
      context,
      controller: widget.controller,
      initialText: initialText,
    );
    _sheetOpen = false;
  }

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
        onAddExpense: _openAddExpense,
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
      floatingActionButton: GestureDetector(
        onLongPress: () {
          HapticFeedback.heavyImpact();
          _openQuickAdd();
        },
        child: FloatingActionButton(
          onPressed: () {
            HapticFeedback.mediumImpact();
            _openAddExpense();
          },
          tooltip: 'Add expense (hold for quick add)',
          elevation: c.isDark ? 0 : 2,
          highlightElevation: 4,
          backgroundColor: c.isDark ? c.sage : c.ink,
          foregroundColor: c.isDark ? const Color(0xFF141715) : c.background,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          child: const Icon(Icons.add_rounded, size: 28),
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
