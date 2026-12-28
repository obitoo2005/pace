import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../services/pace_parsers.dart';
import '../services/pace_platform.dart';
import '../state/pace_controller.dart';
import '../theme/pace_theme.dart';

Future<void> showQuickAddSheet(
  BuildContext context, {
  required PaceController controller,
  String? initialText,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.28),
    builder: (ctx) => _QuickAddSheet(
      controller: controller,
      initialText: initialText,
    ),
  );
}

class _QuickAddSheet extends StatefulWidget {
  const _QuickAddSheet({
    required this.controller,
    this.initialText,
  });

  final PaceController controller;
  final String? initialText;

  @override
  State<_QuickAddSheet> createState() => _QuickAddSheetState();
}

class _QuickAddSheetState extends State<_QuickAddSheet> {
  late final TextEditingController _inputCtrl;
  ParsedQuickExpense? _parsed;
  bool _listening = false;

  @override
  void initState() {
    super.initState();
    _inputCtrl = TextEditingController(text: widget.initialText ?? '');
    _reparse();
    _inputCtrl.addListener(_reparse);
  }

  @override
  void dispose() {
    _inputCtrl.removeListener(_reparse);
    _inputCtrl.dispose();
    super.dispose();
  }

  void _reparse() {
    final next = NaturalExpenseParser.parse(
      _inputCtrl.text,
      categories: widget.controller.categories,
      history: widget.controller.transactions,
      now: widget.controller.now,
    );
    setState(() => _parsed = next);
  }

  Future<void> _voice() async {
    setState(() => _listening = true);
    HapticFeedback.selectionClick();
    final text = await PacePlatform.startVoiceInput();
    if (!mounted) return;
    setState(() => _listening = false);
    if (text != null && text.trim().isNotEmpty) {
      _inputCtrl.text = text.trim();
      _inputCtrl.selection =
          TextSelection.collapsed(offset: _inputCtrl.text.length);
    }
  }

  Future<void> _submit() async {
    final p = _parsed;
    if (p == null || p.amount <= 0) {
      HapticFeedback.heavyImpact();
      return;
    }
    HapticFeedback.mediumImpact();
    final tx = TransactionItem(
      id: 'tx_${DateTime.now().microsecondsSinceEpoch}',
      title: p.title,
      amount: p.amount,
      isIncome: p.isIncome,
      categoryId: p.categoryId,
      date: p.date,
      note: p.title,
      isReimbursable: p.isReimbursable,
      createdAt: DateTime.now(),
    );
    await widget.controller.saveTransaction(tx);
    widget.controller.setMonth(DateTime(p.date.year, p.date.month, 1));
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final p = _parsed;
    final cat = p != null ? widget.controller.categoryById(p.categoryId) : null;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: EdgeInsets.fromLTRB(
          22,
          12,
          22,
          MediaQuery.paddingOf(context).bottom + 22,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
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
                Text('Quick add', style: t.titleLarge),
                const Spacer(),
                Text(
                  '0ms offline',
                  style: t.bodySmall?.copyWith(fontSize: 11, color: c.sage),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _inputCtrl,
              autofocus: true,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
              style: t.bodyLarge?.copyWith(fontSize: 16),
              decoration: InputDecoration(
                hintText: 'e.g. 14.50 uber yesterday #pending',
                hintStyle: t.bodyMedium?.copyWith(color: c.muted),
                filled: true,
                fillColor: c.surfaceSubtle,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: BorderSide.none,
                ),
                suffixIcon: IconButton(
                  tooltip: 'Voice input',
                  onPressed: _listening ? null : _voice,
                  icon: Icon(
                    _listening ? Icons.graphic_eq_rounded : Icons.mic_none_rounded,
                    color: _listening ? c.sage : c.muted,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Live parsed preview pills
            if (p != null)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _PreviewChip(
                    label:
                        '${p.isIncome ? '+' : ''}${widget.controller.formatMoney(p.amount)}',
                    bg: p.isIncome ? c.sageMist : c.surfaceSubtle,
                    fg: p.isIncome ? c.sage : c.ink,
                    bold: true,
                  ),
                  _PreviewChip(
                    label: p.title,
                    bg: c.surfaceSubtle,
                    fg: c.ink,
                  ),
                  if (cat != null)
                    _PreviewChip(
                      label: cat.name,
                      bg: cat.swatch.tint(c.isDark),
                      fg: cat.swatch.accent(c.isDark),
                    ),
                  _PreviewChip(
                    label: _dateLabel(p.date),
                    bg: c.surfaceSubtle,
                    fg: c.muted,
                  ),
                  if (p.isReimbursable)
                    _PreviewChip(
                      label: 'Pending',
                      bg: c.amberMist,
                      fg: c.amber,
                    ),
                ],
              )
            else
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final ex in const [
                    '6.50 coffee',
                    '14.50 uber yesterday',
                    'salary +2400',
                    '45 dinner #pending',
                  ])
                    GestureDetector(
                      onTap: () => _inputCtrl.text = ex,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: c.surfaceSubtle,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          ex,
                          style: t.bodySmall?.copyWith(fontSize: 11.5),
                        ),
                      ),
                    ),
                ],
              ),

            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: p != null
                      ? (c.isDark ? c.sage : c.ink)
                      : c.surfaceSubtle,
                  foregroundColor: p != null
                      ? (c.isDark ? const Color(0xFF141715) : c.background)
                      : c.muted,
                  shape: const StadiumBorder(),
                ),
                onPressed: p != null ? _submit : null,
                child: Text(
                  p != null
                      ? 'Log ${widget.controller.formatMoney(p.amount)}'
                      : 'Type an expense',
                  style: const TextStyle(
                    fontFamily: PaceTheme.fontFamily,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _dateLabel(DateTime d) {
    final now = widget.controller.now;
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(d.year, d.month, d.day);
    final diff = today.difference(target).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    return DateFormat('MMM d').format(d);
  }
}

class _PreviewChip extends StatelessWidget {
  const _PreviewChip({
    required this.label,
    required this.bg,
    required this.fg,
    this.bold = false,
  });

  final String label;
  final Color bg;
  final Color fg;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: PaceTheme.tabular(
          TextStyle(
            fontFamily: PaceTheme.fontFamily,
            fontSize: 12.5,
            fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
            color: fg,
          ),
        ),
      ),
    );
  }
}
