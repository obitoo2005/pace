import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../services/pace_backup_service.dart';
import '../services/pace_parsers.dart';
import '../services/pace_platform.dart';
import '../state/pace_controller.dart';
import '../theme/pace_theme.dart';
import '../widgets/pace_widgets.dart';
import 'quick_add_sheet.dart';

Future<void> showAddExpenseSheet(
  BuildContext context, {
  required PaceController controller,
  TransactionItem? editing,
  String? presetCategoryId,
  DateTime? presetDate,
  String? initialReceiptPath,
  bool autoScanReceipt = false,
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
      initialReceiptPath: initialReceiptPath,
      autoScanReceipt: autoScanReceipt,
    ),
  );
}

class _AddExpenseSheet extends StatefulWidget {
  const _AddExpenseSheet({
    required this.controller,
    this.editing,
    this.presetCategoryId,
    this.presetDate,
    this.initialReceiptPath,
    this.autoScanReceipt = false,
  });

  final PaceController controller;
  final TransactionItem? editing;
  final String? presetCategoryId;
  final DateTime? presetDate;
  final String? initialReceiptPath;
  final bool autoScanReceipt;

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
  List<ExpenseSplit> _splits = [];
  bool _useTravelCurrency = false;
  bool _scanningOcr = false;
  late TextEditingController _noteCtrl;
  bool _showNoteField = false;
  bool _cursorOn = true;
  Timer? _blink;

  @override
  void initState() {
    super.initState();
    final e = widget.editing;
    final cats = widget.controller.categories;
    final s = widget.controller.settings;
    _isIncome = e?.isIncome ?? false;
    _useTravelCurrency = e != null
        ? (s.travelModeEnabled &&
            e.originalCurrency == s.travelCurrencyCode &&
            e.originalAmount != null &&
            e.originalCurrency != s.currencyCode)
        : s.travelModeEnabled;
    final initAmt = (_useTravelCurrency && e?.originalAmount != null)
        ? e!.originalAmount!
        : e?.amount;
    _rawAmount = initAmt != null
        ? (initAmt == initAmt.roundToDouble()
            ? initAmt.toStringAsFixed(0)
            : initAmt.toStringAsFixed(2))
        : '';
    _categoryId = e?.categoryId ??
        widget.presetCategoryId ??
        (cats.isNotEmpty ? cats.first.id : null);
    _date = e?.date ?? widget.presetDate ?? widget.controller.now;
    _receiptPath = e?.receiptPath ?? widget.initialReceiptPath;
    _isReimbursable = e?.isReimbursable ?? false;
    _splits = e?.splits ?? [];
    final initialNote = e?.title ?? '';
    _noteCtrl = TextEditingController(
      text: e != null
          ? (e.note.isNotEmpty
              ? e.note
              : (e.title == _catName(e.categoryId) ? '' : initialNote))
          : '',
    );
    _showNoteField = _noteCtrl.text.isNotEmpty;
    _blink = Timer.periodic(const Duration(milliseconds: 560), (_) {
      if (mounted) setState(() => _cursorOn = !_cursorOn);
    });

    if (widget.initialReceiptPath != null && e == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scanReceiptOcr(widget.initialReceiptPath!, autoFill: true);
      });
    } else if (widget.autoScanReceipt && e == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _pickReceipt();
      });
    }
  }

  String _catName(String? id) =>
      widget.controller.categoryById(id)?.name ?? '';

  @override
  void dispose() {
    _blink?.cancel();
    _noteCtrl.dispose();
    super.dispose();
  }

  bool get _hasMathOp => MathExpressionEvaluator.hasOperator(_rawAmount);

  double get _parsedAmount {
    if (_hasMathOp) {
      return (MathExpressionEvaluator.evaluate(_rawAmount) ?? 0.0)
          .clamp(0.0, 99999999.0);
    }
    return double.tryParse(_rawAmount) ?? 0.0;
  }

  CurrencyOption get _activeCurrency {
    final s = widget.controller.settings;
    if (_useTravelCurrency && s.travelModeEnabled) {
      return s.travelCurrency;
    }
    return widget.controller.currency;
  }

  void _onKey(String key) {
    HapticFeedback.selectionClick();
    setState(() {
      if (key == 'back') {
        if (_rawAmount.isNotEmpty) {
          _rawAmount = _rawAmount.substring(0, _rawAmount.length - 1);
        }
        return;
      }
      if (key == '=') {
        final v = MathExpressionEvaluator.evaluate(_rawAmount);
        if (v != null && v >= 0) {
          _rawAmount = MathExpressionEvaluator.formatResult(v);
        }
        return;
      }
      if (const ['+', '-', '×', '÷'].contains(key)) {
        if (_rawAmount.isEmpty) return;
        if (RegExp(r'[+\-×÷]$').hasMatch(_rawAmount)) {
          _rawAmount = _rawAmount.substring(0, _rawAmount.length - 1) + key;
        } else {
          _rawAmount += key;
        }
        return;
      }
      if (key == '.') {
        final lastSeg = _rawAmount.split(RegExp(r'[+\-×÷]')).last;
        if (lastSeg.contains('.')) return;
        _rawAmount = lastSeg.isEmpty ? '${_rawAmount}0.' : '$_rawAmount.';
        return;
      }
      final lastSeg = _rawAmount.split(RegExp(r'[+\-×÷]')).last;
      if (lastSeg.contains('.')) {
        final parts = lastSeg.split('.');
        if (parts[1].length >= 2) return;
      } else {
        if (lastSeg.length >= 7) return;
      }
      if (_rawAmount.length >= 28) return;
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

  bool get _usingTravel {
    final s = widget.controller.settings;
    return _useTravelCurrency &&
        s.travelModeEnabled &&
        s.travelCurrencyCode != s.currencyCode;
  }

  // Editing a note or splitting a past purchase must retain its original rate.
  bool get _keepConversion {
    final item = widget.editing;
    if (item == null || item.originalCurrency == null || item.originalAmount == null) {
      return false;
    }
    if (_usingTravel && item.originalCurrency != widget.controller.settings.travelCurrencyCode) {
      return false;
    }
    final initial = _usingTravel ? item.originalAmount! : item.amount;
    return _parsedAmount == double.parse(initial.toStringAsFixed(2));
  }

  double get _homeAmount {
    if (_keepConversion) return widget.editing!.amount;
    return _usingTravel
        ? _parsedAmount * widget.controller.settings.travelExchangeRate
        : _parsedAmount;
  }

  Future<void> _save() async {
    final enteredAmt = _parsedAmount;
    if (enteredAmt <= 0) {
      HapticFeedback.heavyImpact();
      return;
    }
    HapticFeedback.mediumImpact();
    final s = widget.controller.settings;
    final editing = widget.editing;
    final usingTravel = _usingTravel;
    final keepConversion = _keepConversion;
    final homeAmt = _homeAmount;

    final note = _noteCtrl.text.trim();
    final fallbackTitle = _isIncome
        ? 'Income'
        : (widget.controller.categoryById(_categoryId)?.name ?? 'Expense');
    final title = note.isNotEmpty ? note : fallbackTitle;
    final item = TransactionItem(
      id: widget.editing?.id ??
          'tx_${DateTime.now().microsecondsSinceEpoch}',
      title: title,
      amount: homeAmt,
      isIncome: _isIncome,
      categoryId: _isIncome ? null : _categoryId,
      date: _date,
      note: note,
      receiptPath: _receiptPath,
      isReimbursable: _isIncome ? false : (_isReimbursable || _splits.any((sp) => !sp.settled)),
      splits: _isIncome ? const [] : _splits,
      walletId: editing?.walletId,
      originalCurrency: keepConversion
          ? editing!.originalCurrency
          : usingTravel ? s.travelCurrencyCode : null,
      originalAmount: keepConversion
          ? editing!.originalAmount
          : usingTravel ? enteredAmt : null,
      createdAt: widget.editing?.createdAt ?? DateTime.now(),
    );
    await widget.controller.saveTransaction(item);
    if (widget.editing == null) {
      widget.controller.setMonth(widget.controller.periodAnchorFor(_date));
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
              leading: Icon(Icons.document_scanner_outlined, color: c.sage),
              title: Text('Scan receipt (camera)', style: t.bodyLarge),
              subtitle: Text('Offline auto-fill total, merchant & date',
                  style: t.bodySmall),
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
        imageQuality: 85,
      );
      if (picked == null) return;
      final saved = await PaceLocalFiles.persistReceiptImage(picked.path);
      if (saved != null && mounted) {
        HapticFeedback.selectionClick();
        setState(() => _receiptPath = saved);
        if (_rawAmount.isEmpty) {
          await _scanReceiptOcr(saved, autoFill: true);
        }
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not attach receipt photo')),
        );
      }
    }
  }

  Future<void> _scanReceiptOcr(String path, {bool autoFill = false}) async {
    if (_scanningOcr) return;
    setState(() => _scanningOcr = true);
    try {
      final rawText = await PacePlatform.extractReceiptText(path);
      if (!mounted) return;
      if (rawText.trim().isEmpty) {
        if (!autoFill) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('No readable text found on receipt')),
          );
        }
        return;
      }
      final parsed = ReceiptParser.parse(
        rawText,
        categories: widget.controller.categories,
        history: widget.controller.transactions,
      );
      setState(() {
        if (parsed.amount != null && parsed.amount! > 0) {
          _rawAmount = MathExpressionEvaluator.formatResult(parsed.amount!);
        }
        if (parsed.title != null &&
            parsed.title!.isNotEmpty &&
            _noteCtrl.text.trim().isEmpty) {
          _noteCtrl.text = parsed.title!;
          _showNoteField = true;
        }
        if (parsed.date != null) {
          _date = parsed.date!;
        }
        if (parsed.categoryId != null) {
          _categoryId = parsed.categoryId;
        }
      });
      HapticFeedback.mediumImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Receipt scanned offline — please review')),
      );
    } finally {
      if (mounted) setState(() => _scanningOcr = false);
    }
  }

  Future<void> _editSplits() async {
    final total = _homeAmount;
    if (total <= 0) {
      setState(() => _isReimbursable = !_isReimbursable);
      return;
    }
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    var names = _splits.map((s) => s.name).join(', ');
    var peopleCount = _splits.isNotEmpty ? _splits.length + 1 : 2;
    var mode = _splits.isNotEmpty ? 1 : 0; // 0 = just pending, 1 = split evenly

    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          backgroundColor: c.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          scrollable: true,
          title: Text('Pending / Split', style: t.headlineSmall),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PaceSegmentedToggle(
                options: const ['Pending', 'Split bill'],
                compact: true,
                selectedIndex: mode,
                onChanged: (idx) => setD(() => mode = idx),
              ),
              const SizedBox(height: 14),
              if (mode == 0)
                Text(
                  'Excludes this expense from your safe-to-spend until reimbursed.',
                  style: t.bodySmall,
                )
              else ...[
                Text(
                  'Split ${widget.controller.formatMoney(total)} with how many people (including you)?',
                  style: t.bodySmall,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    IconButton.filledTonal(
                      onPressed: peopleCount > 2
                          ? () => setD(() => peopleCount--)
                          : null,
                      icon: const Icon(Icons.remove_rounded),
                    ),
                    Expanded(
                      child: Center(
                        child: Text(
                          '$peopleCount people · ${widget.controller.formatMoney(total / peopleCount)} each',
                          style: PaceTheme.tabular(t.titleSmall!),
                        ),
                      ),
                    ),
                    IconButton.filledTonal(
                      onPressed: peopleCount < 12
                          ? () => setD(() => peopleCount++)
                          : null,
                      icon: const Icon(Icons.add_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextFormField(
                  initialValue: names,
                  onChanged: (value) => names = value,
                  decoration: InputDecoration(
                    labelText: 'Names (optional, comma-separated)',
                    hintText: 'Sam, Maya',
                    filled: true,
                    fillColor: c.surfaceSubtle,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, 'clear'),
              child: Text('Clear', style: TextStyle(color: c.muted)),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: c.ink,
                foregroundColor: c.background,
                shape: const StadiumBorder(),
              ),
              onPressed: () => Navigator.pop(ctx, mode == 0 ? 'pending' : 'split'),
              child: const Text('Apply'),
            ),
          ],
        ),
      ),
    );

    if (result == 'clear') {
      setState(() {
        _isReimbursable = false;
        _splits = [];
      });
    } else if (result == 'pending') {
      setState(() {
        _isReimbursable = true;
        _splits = [];
      });
    } else if (result == 'split') {
      final rawNames = names
          .split(',')
          .map((n) => n.trim())
          .where((n) => n.isNotEmpty)
          .toList();
      final share = total / peopleCount;
      final othersCount = peopleCount - 1;
      final nextSplits = List.generate(othersCount, (i) {
        final name = i < rawNames.length ? rawNames[i] : 'Friend ${i + 1}';
        return ExpenseSplit(name: name, amount: share);
      });
      setState(() {
        _isReimbursable = true;
        _splits = nextSplits;
      });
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
              left: 8,
              child: FilledButton.tonalIcon(
                onPressed: () {
                  Navigator.pop(ctx);
                  _scanReceiptOcr(path);
                },
                icon: const Icon(Icons.document_scanner_outlined, size: 16),
                label: const Text('Scan OCR'),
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
      _useTravelCurrency = false;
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
    final s = widget.controller.settings;
    final cur = _activeCurrency;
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
    final showTravelToggle = s.travelModeEnabled && s.travelCurrencyCode != s.currencyCode;
    final mathEval = _hasMathOp ? MathExpressionEvaluator.evaluate(_rawAmount) : null;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        12,
        isCompactH ? 24 : 42,
        12,
        bottomInset > 0
            ? bottomInset + 8
            : (bottomSafe > 0 ? bottomSafe + 10 : 14),
      ),
      child: Container(
        decoration: BoxDecoration(
          color: c.isDark ? c.surface : const Color(0xFFFFFFFF),
          borderRadius: BorderRadius.circular(32),
          border: Border.all(
            color: c.isDark ? c.border : const Color(0xFFE6E8EC),
            width: 0.9,
          ),
          boxShadow: c.isDark
              ? null
              : [
                  BoxShadow(
                    color: const Color(0xFF0F1012).withValues(alpha: 0.12),
                    blurRadius: 32,
                    offset: const Offset(0, 10),
                  ),
                ],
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
            const SizedBox(height: 14),

            // Top row: Quick voice/text | Expense/Income | Delete
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  SizedBox(
                    width: 40,
                    child: widget.editing == null
                        ? IconButton(
                            tooltip: 'Quick voice/text add',
                            onPressed: () {
                              Navigator.pop(context);
                              showQuickAddSheet(
                                context,
                                controller: widget.controller,
                              );
                            },
                            icon: Icon(
                              Icons.mic_none_rounded,
                              color: c.muted,
                              size: 21,
                            ),
                          )
                        : null,
                  ),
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

            // Quick-add learned presets
            if (presets.isNotEmpty) ...[
              const SizedBox(height: 10),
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
                          '${p.title} · ${widget.controller.displayMoney(p.amount)}',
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

            // Giant serene centered amount (+ live math preview + travel currency chip)
            Flexible(
              child: Padding(
                padding: EdgeInsets.symmetric(
                  vertical: isCompactH ? 12 : 20,
                  horizontal: 24,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FittedBox(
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
                                fontSize: _hasMathOp ? 36 : 48,
                                fontWeight: FontWeight.w500,
                                letterSpacing: -1.6,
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
                              height: 32,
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
                    if (_hasMathOp && mathEval != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        '= ${widget.controller.formatMoney(mathEval, overrideCurrencyCode: cur.code)}',
                        style: PaceTheme.tabular(
                          t.bodySmall!.copyWith(
                            color: c.sage,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ] else if (showTravelToggle) ...[
                      const SizedBox(height: 6),
                      GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(
                              () => _useTravelCurrency = !_useTravelCurrency);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: c.sageMist,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            _useTravelCurrency
                                ? '${s.travelCurrencyCode} → ${widget.controller.formatMoney(_homeAmount)}'
                                : 'Tap to log in ${s.travelCurrencyCode}',
                            style: t.bodySmall?.copyWith(
                              fontSize: 11,
                              color: c.sage,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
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
                          color: selected
                              ? (c.isDark ? const Color(0xFFF5F6F8) : c.ink)
                              : (c.isDark ? c.surfaceSubtle : c.surface),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              cat.name.split(' ').first,
                              style: TextStyle(
                                fontFamily: PaceTheme.fontFamily,
                                fontSize: 13,
                                fontWeight: selected
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                                color: selected
                                    ? (c.isDark
                                        ? const Color(0xFF000000)
                                        : Colors.white)
                                    : c.ink,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),

            const SizedBox(height: 14),

            // Note · Date · Receipt · Split line
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: _showNoteField
                  ? Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _noteCtrl,
                            autofocus: widget.editing == null,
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
                                setState(() => _showNoteField = false),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Done editing note',
                          onPressed: () => setState(() => _showNoteField = false),
                          icon: Icon(Icons.check_rounded, color: c.sage),
                        ),
                        if (_scanningOcr)
                          const Padding(
                            padding: EdgeInsets.only(right: 6),
                            child: SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2),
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
                              _noteCtrl.text.trim().isEmpty ? 'Add a note' : 'Edit note',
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
                                    Icons.document_scanner_outlined,
                                    size: 15,
                                    color: c.muted,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    _scanningOcr ? 'Scanning...' : 'Receipt',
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
                              onTap: _editSplits,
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
                                    _splits.isNotEmpty
                                        ? 'Split (${_splits.length + 1})'
                                        : (_isReimbursable ? 'Pending' : 'Split'),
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

            const SizedBox(height: 12),

            // Inline math operator strip + numeric keypad
            if (bottomInset < 40) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 22),
                child: Row(
                  children: ['+', '-', '×', '÷', '='].map((op) {
                    final activeOp = op == '=' && _hasMathOp;
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => _onKey(op),
                          child: Container(
                            height: 32,
                            decoration: BoxDecoration(
                              color: activeOp ? c.sageMist : c.surfaceSubtle,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Center(
                              child: Text(
                                op,
                                style: TextStyle(
                                  fontFamily: PaceTheme.fontFamily,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: activeOp ? c.sage : c.muted,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Column(
                  children: [
                    _KeypadRow(
                        keys: const ['1', '2', '3'],
                        onKey: _onKey,
                        height: isCompactH ? 44 : 50),
                    _KeypadRow(
                        keys: const ['4', '5', '6'],
                        onKey: _onKey,
                        height: isCompactH ? 44 : 50),
                    _KeypadRow(
                        keys: const ['7', '8', '9'],
                        onKey: _onKey,
                        height: isCompactH ? 44 : 50),
                    _KeypadRow(
                        keys: const ['.', '0', 'back'],
                        onKey: _onKey,
                        height: isCompactH ? 44 : 50),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],

            // Save button
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  onPressed: _parsedAmount > 0 ? _save : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: c.isDark ? const Color(0xFFF5F6F8) : c.ink,
                    disabledBackgroundColor: c.surfaceSubtle,
                    foregroundColor: c.isDark ? const Color(0xFF000000) : Colors.white,
                    disabledForegroundColor: c.muted,
                    shape: const StadiumBorder(),
                    elevation: 0,
                  ),
                  child: Text(
                    _parsedAmount > 0
                        ? '${widget.editing != null ? 'Update' : 'Save'} ${widget.controller.formatMoney(_parsedAmount, overrideCurrencyCode: cur.code)}'
                        : (widget.editing != null ? 'Update' : 'Save'),
                    style: PaceTheme.tabular(
                      const TextStyle(
                        fontFamily: PaceTheme.fontFamily,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w600,
                      ),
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
    this.height = 50,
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
