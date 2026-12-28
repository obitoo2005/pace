import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../services/pace_backup_service.dart';
import '../state/pace_controller.dart';
import '../theme/pace_theme.dart';
import '../widgets/pace_widgets.dart';

Future<void> showAddExpenseSheet(
  BuildContext context, {
  required PaceController controller,
  TransactionItem? editing,
  String? presetCategoryId,
  DateTime? presetDate,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.24),
    builder: (ctx) => _AddExpenseSheet(
      controller: controller,
      editing: editing,
      presetCategoryId: presetCategoryId,
      presetDate: presetDate,
    ),
  );
}

class _AddExpenseSheet extends StatefulWidget {
  const _AddExpenseSheet({
    required this.controller,
    this.editing,
    this.presetCategoryId,
    this.presetDate,
  });

  final PaceController controller;
  final TransactionItem? editing;
  final String? presetCategoryId;
  final DateTime? presetDate;

  @override
  State<_AddExpenseSheet> createState() => _AddExpenseSheetState();
}

class _AddExpenseSheetState extends State<_AddExpenseSheet> {
  late bool _isIncome;
  late String _rawAmount;
  late String? _categoryId;
  late DateTime _date;
  String? _receiptPath;
  bool _isReimbursable = false;
  late TextEditingController _noteCtrl;
  bool _showNoteField = false;
  bool _cursorOn = true;
  Timer? _blink;

  @override
  void initState() {
    super.initState();
    final e = widget.editing;
    final cats = widget.controller.categories;
    _isIncome = e?.isIncome ?? false;
    _rawAmount = e != null
        ? (e.amount == e.amount.roundToDouble()
            ? e.amount.toStringAsFixed(0)
            : e.amount.toStringAsFixed(2))
        : '';
    _categoryId = e?.categoryId ??
        widget.presetCategoryId ??
        (cats.isNotEmpty ? cats.first.id : null);
    _date = e?.date ?? widget.presetDate ?? widget.controller.now;
    _receiptPath = e?.receiptPath;
    _isReimbursable = e?.isReimbursable ?? false;
    final initialNote = e?.title ?? '';
    _noteCtrl = TextEditingController(
      text: e != null
          ? (e.note.isNotEmpty ? e.note : (e.title == _catName(e.categoryId) ? '' : initialNote))
          : '',
    );
    _showNoteField = _noteCtrl.text.isNotEmpty;
    _blink = Timer.periodic(const Duration(milliseconds: 560), (_) {
      if (mounted) setState(() => _cursorOn = !_cursorOn);
    });
  }

  String _catName(String? id) =>
      widget.controller.categoryById(id)?.name ?? '';

  @override
  void dispose() {
    _blink?.cancel();
    _noteCtrl.dispose();
    super.dispose();
  }

  double get _parsedAmount => double.tryParse(_rawAmount) ?? 0.0;

  void _onKey(String key) {
    HapticFeedback.selectionClick();
    setState(() {
      if (key == 'back') {
        if (_rawAmount.isNotEmpty) {
          _rawAmount = _rawAmount.substring(0, _rawAmount.length - 1);
        }
        return;
      }
      if (key == '.') {
        if (_rawAmount.contains('.')) return;
        _rawAmount = _rawAmount.isEmpty ? '0.' : '$_rawAmount.';
        return;
      }
      // Limit length and decimal places cleanly
      if (_rawAmount.contains('.')) {
        final parts = _rawAmount.split('.');
        if (parts[1].length >= 2) return;
      } else {
        if (_rawAmount.length >= 7) return;
      }
      if (_rawAmount == '0' && key != '.') {
        _rawAmount = key;
      } else {
        _rawAmount += key;
      }
    });
  }

  Future<void> _pickDate() async {
    HapticFeedback.selectionClick();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null && mounted) {
      setState(() {
        _date = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _date.hour,
          _date.minute,
        );
      });
    }
  }

  String _formatDateLabel(DateTime d) {
    final now = widget.controller.now;
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(d.year, d.month, d.day);
    final diff = today.difference(target).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    return DateFormat('MMM d').format(d);
  }

  Future<void> _save() async {
    final amt = _parsedAmount;
    if (amt <= 0) {
      HapticFeedback.heavyImpact();
      return;
    }
    HapticFeedback.mediumImpact();
    final note = _noteCtrl.text.trim();
    final fallbackTitle = _isIncome
        ? 'Income'
        : (widget.controller.categoryById(_categoryId)?.name ?? 'Expense');
    final title = note.isNotEmpty ? note : fallbackTitle;
    final item = TransactionItem(
      id: widget.editing?.id ??
          'tx_${DateTime.now().microsecondsSinceEpoch}',
      title: title,
      amount: amt,
      isIncome: _isIncome,
      categoryId: _isIncome ? null : _categoryId,
      date: _date,
      note: note,
      receiptPath: _receiptPath,
      isReimbursable: _isIncome ? false : _isReimbursable,
      createdAt: widget.editing?.createdAt ?? DateTime.now(),
    );
    await widget.controller.saveTransaction(item);
    // Keep user on the month they just logged into if different.
    if (widget.editing == null) {
      widget.controller.setMonth(DateTime(_date.year, _date.month, 1));
    }
    if (mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    final e = widget.editing;
    if (e == null) return;
    HapticFeedback.mediumImpact();
    await widget.controller.deleteTransaction(e.id);
    if (mounted) Navigator.pop(context);
  }

  Future<void> _pickReceipt() async {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: c.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            ListTile(
              leading: Icon(Icons.photo_camera_outlined, color: c.ink),
              title: Text('Take photo', style: t.bodyLarge),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: Icon(Icons.photo_library_outlined, color: c.ink),
              title: Text('Choose from gallery', style: t.bodyLarge),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (source == null) return;
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: source,
        maxWidth: 1600,
        imageQuality: 80,
      );
      if (picked == null) return;
      final saved = await PaceLocalFiles.persistReceiptImage(picked.path);
      if (saved != null && mounted) {
        HapticFeedback.selectionClick();
        setState(() => _receiptPath = saved);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not attach receipt photo')),
        );
      }
    }
  }

  void _previewReceipt() {
    final path = _receiptPath;
    if (path == null) return;
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(16),
        child: Stack(
          children: [
            InteractiveViewer(
              child: Image.file(
                File(path),
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const Padding(
                  padding: EdgeInsets.all(32),
                  child: Text(
                    'Receipt file unavailable',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: IconButton(
                onPressed: () => Navigator.pop(ctx),
                icon: const Icon(Icons.close_rounded, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _applyPreset(QuickPreset preset) {
    HapticFeedback.selectionClick();
    setState(() {
      _isIncome = false;
      _rawAmount = preset.amount == preset.amount.roundToDouble()
          ? preset.amount.toStringAsFixed(0)
          : preset.amount.toStringAsFixed(2);
      if (preset.categoryId != null) {
        _categoryId = preset.categoryId;
      }
      _noteCtrl.text = preset.title;
      _showNoteField = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    final cur = widget.controller.currency;
    final sep = cur.spaceAfter ? ' ' : '';
    final displayAmount = _rawAmount.isEmpty ? '0' : _rawAmount;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final bottomSafe = MediaQuery.paddingOf(context).bottom;
    final screenH = MediaQuery.sizeOf(context).height;
    final isCompactH = screenH < 720;
    final categories = widget.controller.categories;
    final presets = widget.editing == null && !_isIncome && !isCompactH
        ? widget.controller.frequentPresets
        : const <QuickPreset>[];

    return Padding(
      padding: EdgeInsets.only(top: isCompactH ? 28 : 48, bottom: bottomInset),
      child: Container(
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            // Drag handle
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: c.divider,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),

            // Top row: Toggle (+ delete icon if editing)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  const SizedBox(width: 40),
                  Expanded(
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: PaceSegmentedToggle(
                          options: const ['Expense', 'Income'],
                          selectedIndex: _isIncome ? 1 : 0,
                          onChanged: (idx) =>
                              setState(() => _isIncome = idx == 1),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 40,
                    child: widget.editing != null
                        ? IconButton(
                            onPressed: _delete,
                            icon: Icon(
                              Icons.delete_outline_rounded,
                              color: c.danger,
                              size: 22,
                            ),
                            tooltip: 'Delete',
                          )
                        : null,
                  ),
                ],
              ),
            ),

            // Quick-add learned presets (one-tap fill on new expenses)
            if (presets.isNotEmpty) ...[
              const SizedBox(height: 12),
              SizedBox(
                height: 30,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: presets.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 6),
                  itemBuilder: (_, i) {
                    final p = presets[i];
                    return GestureDetector(
                      onTap: () => _applyPreset(p),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: c.surfaceSubtle.withValues(alpha: 0.9),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '${p.title} · ${widget.controller.formatMoney(p.amount)}',
                          style: PaceTheme.tabular(
                            TextStyle(
                              fontFamily: PaceTheme.fontFamily,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                              color: c.muted,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],

            // Giant serene centered amount
            Flexible(
              child: Padding(
                padding: EdgeInsets.symmetric(
                  vertical: isCompactH ? 18 : 26,
                  horizontal: 24,
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        '${cur.symbol}$sep$displayAmount',
                        maxLines: 1,
                        style: PaceTheme.tabular(
                          TextStyle(
                            fontFamily: PaceTheme.fontFamily,
                            fontSize: 48,
                            fontWeight: FontWeight.w500,
                            letterSpacing: -1.8,
                            color: _rawAmount.isEmpty
                                ? c.muted.withValues(alpha: 0.45)
                                : (_isIncome ? c.sage : c.ink),
                          ),
                        ),
                      ),
                      AnimatedOpacity(
                        opacity: _cursorOn ? 0.65 : 0.0,
                        duration: const Duration(milliseconds: 120),
                        child: Container(
                          width: 2,
                          height: 36,
                          margin: const EdgeInsets.only(left: 4),
                          decoration: BoxDecoration(
                            color: _isIncome ? c.sage : c.ink,
                            borderRadius: BorderRadius.circular(1),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Horizontal pastel category chips
            if (!_isIncome && categories.isNotEmpty)
              SizedBox(
                height: 44,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: categories.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    final cat = categories[i];
                    final selected = cat.id == _categoryId;
                    return GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _categoryId = cat.id);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: cat.swatch.tint(c.isDark),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: selected ? c.ink : Colors.transparent,
                            width: 1.4,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              cat.icon,
                              size: 16,
                              color: cat.swatch.accent(c.isDark),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              cat.name.split(' ').first,
                              style: TextStyle(
                                fontFamily: PaceTheme.fontFamily,
                                fontSize: 13,
                                fontWeight: selected
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                                color: c.ink,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),

            const SizedBox(height: 18),

            // Note · Date minimal line
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: _showNoteField
                  ? Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _noteCtrl,
                            autofocus: true,
                            textCapitalization: TextCapitalization.sentences,
                            textInputAction: TextInputAction.done,
                            style: t.bodyMedium,
                            decoration: InputDecoration(
                              hintText: 'What was this for?',
                              hintStyle:
                                  t.bodyMedium?.copyWith(color: c.muted),
                              isDense: true,
                              border: InputBorder.none,
                              contentPadding:
                                  const EdgeInsets.symmetric(vertical: 8),
                            ),
                            onSubmitted: (_) =>
                                setState(() => _showNoteField = _noteCtrl.text.trim().isNotEmpty),
                          ),
                        ),
                        TextButton(
                          onPressed: _pickDate,
                          child: Text(
                            _formatDateLabel(_date),
                            style: t.bodySmall?.copyWith(
                              color: c.sage,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    )
                  : FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          GestureDetector(
                            onTap: () => setState(() => _showNoteField = true),
                            child: Text(
                              'Add a note',
                              style: t.bodyMedium?.copyWith(
                                color: c.muted,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: Text('·', style: TextStyle(color: c.muted)),
                          ),
                          GestureDetector(
                            onTap: _pickDate,
                            child: Text(
                              _formatDateLabel(_date),
                              style: t.bodyMedium?.copyWith(
                                color: c.ink,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: Text('·', style: TextStyle(color: c.muted)),
                          ),
                          if (_receiptPath != null)
                            GestureDetector(
                              onTap: _previewReceipt,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(6),
                                    child: Image.file(
                                      File(_receiptPath!),
                                      width: 22,
                                      height: 22,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) => Icon(
                                        Icons.receipt_outlined,
                                        size: 16,
                                        color: c.sage,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  GestureDetector(
                                    onTap: () =>
                                        setState(() => _receiptPath = null),
                                    child: Icon(
                                      Icons.close_rounded,
                                      size: 15,
                                      color: c.muted,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          else
                            GestureDetector(
                              onTap: _pickReceipt,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.photo_camera_outlined,
                                    size: 15,
                                    color: c.muted,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Receipt',
                                    style: t.bodyMedium?.copyWith(
                                      color: c.muted,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          if (!_isIncome) ...[
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 8),
                              child:
                                  Text('·', style: TextStyle(color: c.muted)),
                            ),
                            GestureDetector(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setState(
                                    () => _isReimbursable = !_isReimbursable);
                              },
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    _isReimbursable
                                        ? Icons.schedule_rounded
                                        : Icons.swap_horiz_rounded,
                                    size: 15,
                                    color:
                                        _isReimbursable ? c.amber : c.muted,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    _isReimbursable ? 'Pending' : 'Split',
                                    style: t.bodyMedium?.copyWith(
                                      color:
                                          _isReimbursable ? c.amber : c.muted,
                                      fontWeight: _isReimbursable
                                          ? FontWeight.w600
                                          : FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
            ),

            const SizedBox(height: 16),

            // Hide numeric pad while typing text note so keyboard fits neatly
            if (bottomInset < 40) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Column(
                  children: [
                    _KeypadRow(
                        keys: const ['1', '2', '3'],
                        onKey: _onKey,
                        height: isCompactH ? 48 : 54),
                    _KeypadRow(
                        keys: const ['4', '5', '6'],
                        onKey: _onKey,
                        height: isCompactH ? 48 : 54),
                    _KeypadRow(
                        keys: const ['7', '8', '9'],
                        onKey: _onKey,
                        height: isCompactH ? 48 : 54),
                    _KeypadRow(
                        keys: const ['.', '0', 'back'],
                        onKey: _onKey,
                        height: isCompactH ? 48 : 54),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],

            // Save button
            Padding(
              padding: EdgeInsets.fromLTRB(
                22,
                0,
                22,
                bottomInset > 0 ? 12 : (bottomSafe > 0 ? bottomSafe + 10 : 20),
              ),
              child: SizedBox(
                width: double.infinity,
                height: 54,
                child: FilledButton(
                  onPressed: _parsedAmount > 0 ? _save : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: c.ink,
                    disabledBackgroundColor: c.surfaceSubtle,
                    foregroundColor: c.background,
                    disabledForegroundColor: c.muted,
                    shape: const StadiumBorder(),
                    elevation: 0,
                  ),
                  child: Text(
                    widget.editing != null ? 'Update' : 'Save',
                    style: const TextStyle(
                      fontFamily: PaceTheme.fontFamily,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _KeypadRow extends StatelessWidget {
  const _KeypadRow({
    required this.keys,
    required this.onKey,
    this.height = 54,
  });

  final List<String> keys;
  final ValueChanged<String> onKey;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    return Row(
      children: keys.map((k) {
        return Expanded(
          child: InkWell(
            onTap: () => onKey(k),
            borderRadius: BorderRadius.circular(18),
            child: SizedBox(
              height: height,
              child: Center(
                child: k == 'back'
                    ? Icon(Icons.backspace_outlined, size: 21, color: c.ink)
                    : Text(
                        k,
                        style: PaceTheme.tabular(
                          TextStyle(
                            fontFamily: PaceTheme.fontFamily,
                            fontSize: 23,
                            fontWeight: FontWeight.w500,
                            color: c.ink,
                          ),
                        ),
                      ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
