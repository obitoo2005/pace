import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../models/models.dart';
import '../state/pace_controller.dart';
import '../theme/pace_theme.dart';
import '../widgets/pace_widgets.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.controller});

  final PaceController controller;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  String _currencyCode = 'USD';
  final TextEditingController _budgetCtrl = TextEditingController();

  @override
  void dispose() {
    _budgetCtrl.dispose();
    super.dispose();
  }

  Future<void> _finish({required bool loadSample}) async {
    HapticFeedback.mediumImpact();
    final raw = double.tryParse(_budgetCtrl.text.trim());
    await widget.controller.completeOnboarding(
      currencyCode: _currencyCode,
      monthlyBudgetOverride: (!loadSample && raw != null && raw > 0)
          ? raw
          : null,
      loadSample: loadSample,
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    final selectedCur = CurrencyOption.byCode(_currencyCode);

    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(28, 36, 28, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Spacer(),
                    // Minimal ring brand mark
                    PaceProgressRing(
                      progress: 0.66,
                      activeColor: c.sage,
                      trackColor: c.ringTrack,
                      size: 72,
                      strokeWidth: 7,
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: c.ink,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    const SizedBox(height: 28),
                    Text('Pace', style: t.displayLarge?.copyWith(fontSize: 40)),
                    const SizedBox(height: 10),
                    Text(
                      'A quiet place to manage your monthly budget. Nothing extra.',
                      style: t.bodyLarge?.copyWith(
                        color: c.muted,
                        height: 1.45,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    const SizedBox(height: 36),

                    // Quick currency selector
                    Text('CURRENCY', style: t.labelSmall),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: ['USD', 'EUR', 'GBP', 'PKR', 'INR', 'AED'].map((
                        code,
                      ) {
                        final opt = CurrencyOption.byCode(code);
                        final active = code == _currencyCode;
                        return GestureDetector(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() => _currencyCode = code);
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 9,
                            ),
                            decoration: BoxDecoration(
                              color: active ? c.ink : c.surface,
                              borderRadius: BorderRadius.circular(999),
                              border: c.isDark && !active
                                  ? Border.all(color: c.border, width: 0.7)
                                  : null,
                            ),
                            child: Text(
                              '${opt.symbol} $code',
                              style: TextStyle(
                                fontFamily: PaceTheme.fontFamily,
                                fontSize: 13,
                                fontWeight: active
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                                color: active ? c.background : c.ink,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 24),

                    // Optional monthly budget input
                    Text('MONTHLY BUDGET (OPTIONAL)', style: t.labelSmall),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _budgetCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      style: PaceTheme.tabular(t.titleMedium!),
                      decoration: InputDecoration(
                        hintText: '2400',
                        hintStyle: t.titleMedium?.copyWith(
                          color: c.muted.withValues(alpha: 0.5),
                        ),
                        prefixText:
                            '${selectedCur.symbol}${selectedCur.spaceAfter ? ' ' : ''}',
                        filled: true,
                        fillColor: c.surface,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 16,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(20),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),

                    const Spacer(flex: 2),

                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: FilledButton(
                        onPressed: () => _finish(loadSample: false),
                        style: FilledButton.styleFrom(
                          backgroundColor: c.ink,
                          foregroundColor: c.background,
                          shape: const StadiumBorder(),
                          elevation: 0,
                        ),
                        child: const Text(
                          'Start fresh',
                          style: TextStyle(
                            fontFamily: PaceTheme.fontFamily,
                            fontSize: 15.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Center(
                      child: TextButton(
                        onPressed: () => _finish(loadSample: true),
                        child: Text(
                          'Preview with sample data',
                          style: t.bodyMedium?.copyWith(
                            color: c.sage,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
