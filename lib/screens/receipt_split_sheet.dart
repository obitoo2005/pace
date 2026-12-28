import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../services/pace_haptics.dart';
import '../services/pace_parsers.dart';
import '../state/pace_controller.dart';
import '../theme/pace_theme.dart';

Future<void> showReceiptSplitSheet(
  BuildContext context, {
  required PaceController controller,
  String initialText = '',
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _ReceiptSplitSheet(
      controller: controller,
      initialText: initialText,
    ),
  );
}

class _ReceiptSplitSheet extends StatefulWidget {
  const _ReceiptSplitSheet({
    required this.controller,
    this.initialText = '',
  });

  final PaceController controller;
  final String initialText;

  @override
  State<_ReceiptSplitSheet> createState() => _ReceiptSplitSheetState();
}

class _ReceiptSplitSheetState extends State<_ReceiptSplitSheet> {
  final _textCtrl = TextEditingController();
  final _people = ['Me', 'Friend'];
  List<ReceiptLineItem> _items = [];

  @override
  void initState() {
    super.initState();
    if (widget.initialText.trim().isNotEmpty) {
      _textCtrl.text = widget.initialText;
      _parse();
    }
  }

  @override
  void dispose() {
    _textCtrl.dispose();
    super.dispose();
  }

  void _parse() {
    final parsed = ReceiptLineItemParser.parseLines(
      _textCtrl.text,
      categories: widget.controller.categories,
      history: widget.controller.transactions,
    );
    setState(() => _items = parsed);
  }

  Future<void> _saveItems() async {
    if (_items.isEmpty) return;
    PaceHaptics.saveConfirm();
    final now = widget.controller.now;
    for (var i = 0; i < _items.length; i++) {
      final item = _items[i];
      final isFriend = item.assignee != 'Me';
      final tx = TransactionItem(
        id: 'tx_rcpt_${now.microsecondsSinceEpoch}_$i',
        title: item.title,
        amount: item.amount,
        isIncome: false,
        categoryId: item.categoryId,
        date: now,
        note: isFriend ? 'Split for ${item.assignee}' : 'Receipt item',
        isReimbursable: isFriend,
        splits: isFriend
            ? [ExpenseSplit(name: item.assignee, amount: item.amount)]
            : const [],
        createdAt: now.add(Duration(milliseconds: i)),
      );
      await widget.controller.saveTransaction(tx);
    }
    if (!mounted) return;
    final count = _items.length;
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Saved $count itemized entries')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    final ctrl = widget.controller;
    final total = _items.fold(0.0, (s, i) => s + i.amount);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: EdgeInsets.fromLTRB(
          24,
          14,
          24,
          MediaQuery.paddingOf(context).bottom + 20,
        ),
        child: SingleChildScrollView(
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
              Text('Receipt Line-Item Split', style: t.headlineSmall),
              const SizedBox(height: 4),
              Text(
                'Paste OCR receipt lines — tap any item to assign Me or Friend.',
                style: t.bodySmall,
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _textCtrl,
                maxLines: 4,
                style: t.bodySmall?.copyWith(color: c.ink),
                decoration: InputDecoration(
                  hintText: 'Sourdough 6.40\nOlive Oil 14.00\nPasta 4.20',
                  filled: true,
                  fillColor: c.surfaceSubtle,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  icon: Icon(Icons.auto_fix_high_rounded,
                      size: 16, color: c.sage),
                  label: Text('Extract items', style: TextStyle(color: c.sage)),
                  onPressed: _parse,
                ),
              ),
              if (_items.isNotEmpty) ...[
                Divider(height: 1, color: c.divider),
                ...List.generate(_items.length, (i) {
                  final item = _items[i];
                  final isFriend = item.assignee != 'Me';
                  return Column(
                    children: [
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(vertical: 2),
                        onTap: () {
                          PaceHaptics.dialTick();
                          final nextIdx =
                              (_people.indexOf(item.assignee) + 1) %
                                  _people.length;
                          setState(() {
                            _items[i] =
                                item.copyWith(assignee: _people[nextIdx]);
                          });
                        },
                        leading: Icon(
                          isFriend
                              ? Icons.check_circle_rounded
                              : Icons.circle_outlined,
                          size: 20,
                          color: isFriend ? c.sage : c.muted,
                        ),
                        title: Text(item.title, style: t.bodyMedium),
                        subtitle: Text(
                          isFriend ? 'Friend owes (pending)' : 'Mine',
                          style: t.bodySmall?.copyWith(
                            fontSize: 11.5,
                            color: isFriend ? c.sage : c.muted,
                          ),
                        ),
                        trailing: Text(
                          ctrl.formatMoney(item.amount),
                          style: PaceTheme.tabular(t.titleSmall!),
                        ),
                      ),
                      Divider(height: 1, color: c.divider),
                    ],
                  );
                }),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: c.ink,
                      foregroundColor: c.background,
                      shape: const StadiumBorder(),
                    ),
                    onPressed: _saveItems,
                    child: Text(
                      'Save ${_items.length} items · ${ctrl.formatMoney(total)}',
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
