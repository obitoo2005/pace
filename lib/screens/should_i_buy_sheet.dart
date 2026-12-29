import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../state/pace_controller.dart';
import '../theme/pace_theme.dart';
import '../widgets/pace_widgets.dart';
import 'cooling_off_screen.dart';

Future<void> showShouldIBuySheet(
  BuildContext context, {
  required PaceController controller,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _ShouldIBuySheet(controller: controller),
  );
}

class _ShouldIBuySheet extends StatefulWidget {
  const _ShouldIBuySheet({required this.controller});

  final PaceController controller;

  @override
  State<_ShouldIBuySheet> createState() => _ShouldIBuySheetState();
}

class _ShouldIBuySheetState extends State<_ShouldIBuySheet> {
  final _titleCtrl = TextEditingController();
  final _amountCtrl = TextEditingController(text: '120');
  String? _categoryId;

  @override
  void initState() {
    super.initState();
    _categoryId = widget.controller.categories.isNotEmpty
        ? widget.controller.categories.first.id
        : null;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  double get _amount {
    final cleaned = _amountCtrl.text.replaceAll(RegExp(r'[^0-9.]'), '');
    return (double.tryParse(cleaned) ?? 0.0).clamp(0.0, 99999999.0);
  }

  Future<void> _editHourlyRate() async {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    final current = widget.controller.settings.hourlyRate;
    final ctrl = TextEditingController(
      text: current != null && current > 0 ? current.toStringAsFixed(0) : '',
    );
    final saved = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: c.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text('Your hourly rate', style: t.titleMedium),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: PaceTheme.tabular(t.bodyLarge!),
          decoration: InputDecoration(
            hintText: 'e.g. 25 (${widget.controller.currency.symbol}/hr)',
            filled: true,
            fillColor: c.surfaceSubtle,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel', style: TextStyle(color: c.muted)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: c.ink,
              foregroundColor: c.background,
              shape: const StadiumBorder(),
            ),
            onPressed: () {
              final val = double.tryParse(ctrl.text.trim());
              Navigator.pop(ctx, val ?? -1);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (saved == null) return;
    final s = widget.controller.settings;
    await widget.controller.updateSettings(
      saved > 0
          ? s.copyWith(hourlyRate: saved)
          : s.copyWith(clearHourlyRate: true),
    );
    if (mounted) setState(() {});
  }

  Future<void> _wait48Hours(AffordSimulation sim) async {
    if (_amount <= 0) return;
    HapticFeedback.mediumImpact();
    final title = _titleCtrl.text.trim().isNotEmpty
        ? _titleCtrl.text.trim()
        : 'Impulse purchase';
    await widget.controller.addCoolingOffItem(
      title: title,
      amount: _amount,
      categoryId: _categoryId,
      hoursOfWork: sim.hoursOfWork,
      hours: 48,
    );
    if (!mounted) return;
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    nav.pop();
    messenger.showSnackBar(
      SnackBar(
        content: Text('Paused "$title" for 48h in Cooling-Off Vault'),
        action: SnackBarAction(
          label: 'View',
          onPressed: () => nav.push(
            MaterialPageRoute<void>(
              builder: (_) => CoolingOffScreen(controller: widget.controller),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _logAnyway() async {
    if (_amount <= 0) return;
    HapticFeedback.mediumImpact();
    final title = _titleCtrl.text.trim().isNotEmpty
        ? _titleCtrl.text.trim()
        : 'Purchase';
    final tx = TransactionItem(
      id: 'tx_sib_${widget.controller.now.microsecondsSinceEpoch}',
      title: title,
      amount: _amount,
      isIncome: false,
      categoryId: _categoryId,
      date: widget.controller.now,
      createdAt: widget.controller.now,
    );
    await widget.controller.saveTransaction(tx);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    final ctrl = widget.controller;
    final sim = ctrl.simulatePurchase(_amount);
    final hurts = sim.dailyAfter < 0 || sim.monthEndAfter < 0;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final bottomSafe = MediaQuery.paddingOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        ),
        padding: EdgeInsets.fromLTRB(
          24,
          14,
          24,
          bottomSafe > 0 ? bottomSafe + 16 : 24,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: c.divider,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Text('Should I buy?', style: t.headlineSmall),
                  ),
                  ActionChip(
                    avatar: Icon(Icons.work_outline_rounded,
                        size: 14, color: c.muted),
                    label: Text(
                      ctrl.settings.hourlyRate != null
                          ? '${ctrl.displayMoney(ctrl.settings.hourlyRate!)}/hr'
                          : 'Set rate',
                      style: t.bodySmall?.copyWith(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    backgroundColor: c.surfaceSubtle,
                    side: BorderSide.none,
                    shape: const StadiumBorder(),
                    onPressed: _editHourlyRate,
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Inputs
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: TextField(
                      controller: _titleCtrl,
                      textCapitalization: TextCapitalization.sentences,
                      style: t.bodyLarge,
                      decoration: InputDecoration(
                        hintText: 'What is it? (e.g. Headphones)',
                        hintStyle: t.bodySmall,
                        filled: true,
                        fillColor: c.surfaceSubtle,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: TextField(
                      controller: _amountCtrl,
                      onChanged: (_) => setState(() {}),
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      style: PaceTheme.tabular(
                        t.titleMedium!.copyWith(fontSize: 17),
                      ),
                      decoration: InputDecoration(
                        prefixText: '${ctrl.currency.symbol} ',
                        filled: true,
                        fillColor: c.surfaceSubtle,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // Ring bend preview
              PaceCard(
                color: hurts ? c.dangerMist : c.sageMist,
                borderColor: Colors.transparent,
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    SizedBox(
                      width: 82,
                      height: 82,
                      child: CustomPaint(
                        painter: _RingBendPainter(
                          before: sim.ringProgressBefore,
                          after: sim.ringProgressAfter,
                          trackColor: c.ringTrack,
                          beforeColor: c.sage,
                          impactColor: hurts ? c.danger : c.amber,
                        ),
                        child: Center(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              '${(sim.ringProgressAfter * 100).round()}%',
                              style: PaceTheme.tabular(
                                t.titleSmall!.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: hurts ? c.danger : c.ink,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('DAILY SAFE-TO-SPEND', style: t.labelSmall),
                          const SizedBox(height: 4),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              '${ctrl.displayMoney(sim.dailyBefore)} → ${ctrl.displayMoney(sim.dailyAfter)} / day',
                              style: PaceTheme.tabular(
                                t.titleMedium!.copyWith(
                                  color: hurts ? c.danger : c.ink,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Costs ~${_formatHours(sim.hoursOfWork)} of work',
                            style: t.bodySmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: c.ink.withValues(alpha: 0.78),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Secondary impact tiles
              Row(
                children: [
                  Expanded(
                    child: PaceCard(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('MONTH-END', style: t.labelSmall),
                          const SizedBox(height: 6),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              sim.monthEndAfter >= 0
                                  ? '+${ctrl.displayMoney(sim.monthEndAfter)}'
                                  : '-${ctrl.displayMoney(sim.monthEndAfter.abs())}',
                              style: PaceTheme.tabular(
                                t.titleMedium!.copyWith(
                                  color: sim.monthEndAfter >= 0
                                      ? c.sage
                                      : c.danger,
                                ),
                              ),
                            ),
                          ),
                          Text(
                            sim.monthEndAfter >= 0 ? 'projected left' : 'projected over',
                            style: t.bodySmall?.copyWith(fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: PaceCard(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('GOAL IMPACT', style: t.labelSmall),
                          const SizedBox(height: 6),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              sim.goalName != null
                                  ? '+${sim.goalDelayDays}d delay'
                                  : 'No active goal',
                              style: PaceTheme.tabular(
                                t.titleMedium!.copyWith(
                                  color: sim.goalName != null
                                      ? c.amber
                                      : c.muted,
                                ),
                              ),
                            ),
                          ),
                          Text(
                            sim.goalName ?? 'Add one in Budgets',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: t.bodySmall?.copyWith(fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // Two calm actions
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _amount > 0 ? _logAnyway : null,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(50),
                        side: BorderSide(color: c.border),
                        foregroundColor: c.ink,
                        shape: const StadiumBorder(),
                      ),
                      child: const Text('Log anyway'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: FilledButton.icon(
                      onPressed: _amount > 0 ? () => _wait48Hours(sim) : null,
                      icon: const Icon(Icons.hourglass_top_rounded, size: 18),
                      label: const Text('Wait 48 hours'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(50),
                        backgroundColor: c.ink,
                        foregroundColor: c.background,
                        shape: const StadiumBorder(),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatHours(double hours) {
    if (hours < 1) {
      return '${math.max(1, (hours * 60).round())} min';
    }
    return '${hours.toStringAsFixed(hours >= 10 ? 0 : 1)} hrs';
  }
}

class _RingBendPainter extends CustomPainter {
  _RingBendPainter({
    required this.before,
    required this.after,
    required this.trackColor,
    required this.beforeColor,
    required this.impactColor,
  });

  final double before;
  final double after;
  final Color trackColor;
  final Color beforeColor;
  final Color impactColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - 10) / 2;
    const stroke = 7.5;
    const startAngle = -math.pi / 2;

    final track = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, track);

    final bSweep = before.clamp(0.0, 1.0) * math.pi * 2;
    final aSweep = after.clamp(0.0, 1.0) * math.pi * 2;

    if (aSweep > bSweep) {
      final imp = Paint()
        ..color = impactColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle + bSweep,
        aSweep - bSweep,
        false,
        imp,
      );
    }

    if (bSweep > 0.001) {
      final base = Paint()
        ..color = beforeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        bSweep,
        false,
        base,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RingBendPainter old) =>
      old.before != before ||
      old.after != after ||
      old.impactColor != impactColor;
}
