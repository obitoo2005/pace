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
    _categoryId = e != null
        ? e.categoryId
        : widget.presetCategoryId ?? (cats.length == 1 ? cats.first.id : null);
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

  String _catName(String? id) => widget.controller.categoryById(id)?.name ?? '';

  @override
  void dispose() {
    _blink?.cancel();
    _noteCtrl.dispose();
    super.dispose();
  }

  bool get _hasMathOp => MathExpressionEvaluator.hasOperator(_rawAmount);

  double get _parsedAmount {
    if (_hasMathOp) {
      return (MathExpressionEvaluator.evaluate(_rawAmount) ?? 0.0).clamp(
        0.0,
        99999999.0,
      );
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
    if (item == null ||
        item.originalCurrency == null ||
        item.originalAmount == null) {
      return false;
    }
    if (_usingTravel &&
        item.originalCurrency !=
            widget.controller.settings.travelCurrencyCode) {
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
      id: widget.editing?.id ?? 'tx_${DateTime.now().microsecondsSinceEpoch}',
      title: title,
      amount: homeAmt,
      isIncome: _isIncome,
      categoryId: _isIncome ? null : _categoryId,
      date: _date,
      note: note,
      receiptPath: _receiptPath,
      isReimbursable: _isIncome
          ? false
          : (_isReimbursable || _splits.any((sp) => !sp.settled)),
      splits: _isIncome ? const [] : _splits,
      walletId: editing?.walletId,
      originalCurrency: keepConversion
          ? editing!.originalCurrency
          : usingTravel
          ? s.travelCurrencyCode
          : null,
      originalAmount: keepConversion
          ? editing!.originalAmount
          : usingTravel
          ? enteredAmt
          : null,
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
              subtitle: Text(
                'Offline auto-fill total, merchant & date',
                style: t.bodySmall,
              ),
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
        const SnackBar(
          content: Text('Receipt scanned offline — please review'),
        ),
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
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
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
              onPressed: () =>
                  Navigator.pop(ctx, mode == 0 ? 'pending' : 'split'),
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

  Future<void> _pickCategory() async {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    final categories = widget.controller.categories;
    if (categories.isEmpty) return;
    HapticFeedback.selectionClick();
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: c.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(PaceRadii.xxl),
        ),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: c.divider,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Category',
                style: t.titleMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: categories.length + 1,
                  separatorBuilder: (_, _) =>
                      Divider(height: 1, color: c.divider),
                  itemBuilder: (_, i) {
                    if (i == 0) {
                      final selected = _categoryId == null;
                      return InkWell(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _categoryId = null);
                          Navigator.pop(ctx);
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          child: Row(
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: c.surfaceSubtle,
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                child: Icon(
                                  Icons.remove_rounded,
                                  size: 18,
                                  color: c.muted,
                                ),
                              ),
                              const SizedBox(width: 13),
                              Expanded(
                                child: Text(
                                  'None',
                                  style: t.bodyLarge?.copyWith(
                                    fontWeight: selected
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (selected)
                                Icon(
                                  Icons.check_rounded,
                                  size: 19,
                                  color: c.ink,
                                ),
                            ],
                          ),
                        ),
                      );
                    }
                    final cat = categories[i - 1];
                    final selected = cat.id == _categoryId;
                    return InkWell(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _categoryId = cat.id);
                        Navigator.pop(ctx);
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        child: Row(
                          children: [
                            PaceCategoryBadge(
                              category: cat,
                              size: 38,
                              iconSize: 18,
                            ),
                            const SizedBox(width: 13),
                            Expanded(
                              child: Text(
                                cat.name,
                                style: t.bodyLarge?.copyWith(
                                  fontWeight: selected
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (selected)
                              Icon(Icons.check_rounded, size: 19, color: c.ink),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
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
    final presets = widget.editing == null && !_isIncome && !isCompactH
        ? widget.controller.frequentPresets
        : const <QuickPreset>[];
    final showTravelToggle =
        s.travelModeEnabled && s.travelCurrencyCode != s.currencyCode;
    final mathEval = _hasMathOp
        ? MathExpressionEvaluator.evaluate(_rawAmount)
        : null;
    final selectedCat = _isIncome
        ? null
        : widget.controller.categoryById(_categoryId);
    final onInk = c.isDark ? const Color(0xFF0B0B0D) : Colors.white;
    final rowH = isCompactH ? 40.0 : 46.0;
    final noteText = _noteCtrl.text.trim();

    return Padding(
      padding: EdgeInsets.only(top: isCompactH ? 14 : 30, bottom: bottomInset),
      child: SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        child: Container(
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(PaceRadii.xxl),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(height: isCompactH ? 8 : 10),
              // Drag handle
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: c.divider,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              SizedBox(height: isCompactH ? 4 : 6),

              // ── Header: Cancel · centered title · mic / delete
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: SizedBox(
                  height: isCompactH ? 38 : 44,
                  child: Row(
                    children: [
                      SizedBox(
                        width: 68,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton(
                            onPressed: () => Navigator.pop(context),
                            style: TextButton.styleFrom(
                              foregroundColor: c.muted,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                              minimumSize: const Size(0, 38),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              textStyle: const TextStyle(
                                fontFamily: PaceTheme.fontFamily,
                                fontSize: 14.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            child: const FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text('Cancel'),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          widget.editing != null
                              ? 'Edit Expense'
                              : 'New Expense',
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.titleMedium?.copyWith(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 68,
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: widget.editing == null
                              ? IconButton(
                                  tooltip: 'Quick voice/text add',
                                  visualDensity: VisualDensity.compact,
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(
                                    minWidth: 36,
                                    minHeight: 36,
                                  ),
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
                              : IconButton(
                                  onPressed: _delete,
                                  visualDensity: VisualDensity.compact,
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(
                                    minWidth: 36,
                                    minHeight: 36,
                                  ),
                                  tooltip: 'Delete',
                                  icon: Icon(
                                    Icons.delete_outline_rounded,
                                    color: c.danger,
                                    size: 21,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Quick-add learned presets (roomy screens only)
              if (presets.isNotEmpty) ...[
                const SizedBox(height: 2),
                SizedBox(
                  height: 30,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(
                      horizontal: PaceSpacing.screenH,
                    ),
                    itemCount: presets.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 6),
                    itemBuilder: (_, i) {
                      final p = presets[i];
                      return GestureDetector(
                        onTap: () => _applyPreset(p),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: c.surfaceSubtle,
                            borderRadius: BorderRadius.circular(PaceRadii.pill),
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

              // ── Large centered amount (+ live math preview / travel chip)
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: isCompactH ? 6 : 12,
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
                                fontSize: _hasMathOp
                                    ? (isCompactH ? 32 : 36)
                                    : (isCompactH ? 42 : 50),
                                fontWeight: FontWeight.w600,
                                letterSpacing: -1.8,
                                height: 1.12,
                                color: _rawAmount.isEmpty
                                    ? c.mutedSoft.withValues(alpha: 0.7)
                                    : c.ink,
                              ),
                            ),
                          ),
                          AnimatedOpacity(
                            opacity: _cursorOn ? 0.7 : 0.0,
                            duration: const Duration(milliseconds: 120),
                            child: Container(
                              width: 2,
                              height: isCompactH ? 28 : 34,
                              margin: const EdgeInsets.only(left: 4),
                              decoration: BoxDecoration(
                                color: c.ink,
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
                          t.bodySmall?.copyWith(
                            color: c.ink,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ] else if (showTravelToggle) ...[
                      const SizedBox(height: 5),
                      GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(
                            () => _useTravelCurrency = !_useTravelCurrency,
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: c.surfaceSubtle,
                            borderRadius: BorderRadius.circular(PaceRadii.pill),
                          ),
                          child: Text(
                            _useTravelCurrency
                                ? '${s.travelCurrencyCode} → ${widget.controller.formatMoney(_homeAmount)}'
                                : 'Tap to log in ${s.travelCurrencyCode}',
                            style: t.bodySmall?.copyWith(
                              fontSize: 11,
                              color: c.ink,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              // ── Expense | Income pill segmented control
              PaceSegmentedToggle(
                options: const ['Expense', 'Income'],
                selectedIndex: _isIncome ? 1 : 0,
                compact: isCompactH,
                onChanged: (idx) => setState(() => _isIncome = idx == 1),
              ),
              SizedBox(height: isCompactH ? 8 : 12),

              // ── Hairline detail rows: Category · Date · Note
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: PaceSpacing.screenH,
                ),
                child: Column(
                  children: [
                    if (!_isIncome)
                      _SheetDetailRow(
                        height: rowH,
                        label: 'Category',
                        onTap: _pickCategory,
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (selectedCat != null) ...[
                              PaceCategoryBadge(
                                category: selectedCat,
                                size: 24,
                                iconSize: 13,
                              ),
                              const SizedBox(width: 8),
                            ],
                            Flexible(
                              child: Text(
                                selectedCat?.name ?? 'None',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: t.bodyMedium?.copyWith(
                                  fontSize: 14,
                                  color: selectedCat == null ? c.muted : c.ink,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    _SheetDetailRow(
                      height: rowH,
                      label: 'Date',
                      value: _formatDateLabel(_date),
                      onTap: _pickDate,
                    ),
                    if (_showNoteField)
                      Container(
                        constraints: BoxConstraints(minHeight: rowH),
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(color: c.divider, width: 1),
                          ),
                        ),
                        child: Row(
                          children: [
                            Text(
                              'Note',
                              style: t.bodySmall?.copyWith(
                                fontSize: 13,
                                color: c.muted,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: TextField(
                                controller: _noteCtrl,
                                autofocus: widget.editing == null,
                                textCapitalization:
                                    TextCapitalization.sentences,
                                textInputAction: TextInputAction.done,
                                style: t.bodyMedium?.copyWith(
                                  fontSize: 14,
                                  color: c.ink,
                                ),
                                decoration: InputDecoration(
                                  hintText: 'What was this for?',
                                  hintStyle: t.bodyMedium?.copyWith(
                                    color: c.mutedSoft,
                                    fontSize: 14,
                                  ),
                                  isDense: true,
                                  filled: false,
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  contentPadding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                ),
                                onSubmitted: (_) =>
                                    setState(() => _showNoteField = false),
                              ),
                            ),
                            if (_scanningOcr)
                              const Padding(
                                padding: EdgeInsets.only(right: 6),
                                child: SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                              ),
                            IconButton(
                              tooltip: 'Done editing note',
                              visualDensity: VisualDensity.compact,
                              onPressed: () =>
                                  setState(() => _showNoteField = false),
                              icon: Icon(
                                Icons.check_rounded,
                                color: c.ink,
                                size: 20,
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      _SheetDetailRow(
                        height: rowH,
                        label: 'Note',
                        value: noteText.isEmpty ? 'Add a note' : noteText,
                        mutedValue: noteText.isEmpty,
                        onTap: () => setState(() => _showNoteField = true),
                      ),
                  ],
                ),
              ),

              // ── Hairline action row: Receipt · Split / Pending
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: PaceSpacing.screenH,
                ),
                child: Container(
                  height: isCompactH ? 38 : 42,
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: c.divider, width: 1),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(child: _buildReceiptAction(c, t)),
                      if (!_isIncome) ...[
                        Container(width: 1, height: 18, color: c.divider),
                        Expanded(child: _buildSplitAction(c, t)),
                      ],
                    ],
                  ),
                ),
              ),
              SizedBox(height: isCompactH ? 8 : 12),

              // ── Full-width ink pill CTA
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: PaceSpacing.screenH,
                ),
                child: SizedBox(
                  width: double.infinity,
                  height: isCompactH ? 46 : 52,
                  child: FilledButton(
                    onPressed: _parsedAmount > 0 ? _save : null,
                    style: FilledButton.styleFrom(
                      backgroundColor: c.ink,
                      disabledBackgroundColor: c.isDark
                          ? c.surfaceSubtle
                          : const Color(0xFFE5E7EB),
                      foregroundColor: onInk,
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

              // ── Inline math operator strip + borderless numeric keypad
              if (bottomInset < 40) ...[
                SizedBox(height: isCompactH ? 6 : 10),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: ['+', '-', '×', '÷', '='].map((op) {
                      final activeOp = op == '=' && _hasMathOp;
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () => _onKey(op),
                            child: Container(
                              height: isCompactH ? 26 : 30,
                              decoration: BoxDecoration(
                                color: activeOp ? c.ink : Colors.transparent,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Center(
                                child: Text(
                                  op,
                                  style: TextStyle(
                                    fontFamily: PaceTheme.fontFamily,
                                    fontSize: 17,
                                    fontWeight: FontWeight.w500,
                                    color: activeOp ? onInk : c.muted,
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
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Column(
                    children: [
                      _KeypadRow(
                        keys: const ['1', '2', '3'],
                        onKey: _onKey,
                        height: isCompactH ? 36 : 46,
                      ),
                      _KeypadRow(
                        keys: const ['4', '5', '6'],
                        onKey: _onKey,
                        height: isCompactH ? 36 : 46,
                      ),
                      _KeypadRow(
                        keys: const ['7', '8', '9'],
                        onKey: _onKey,
                        height: isCompactH ? 36 : 46,
                      ),
                      _KeypadRow(
                        keys: const ['.', '0', 'back'],
                        onKey: _onKey,
                        height: isCompactH ? 36 : 46,
                      ),
                    ],
                  ),
                ),
                SizedBox(height: isCompactH ? 4 : 6),
              ] else
                SizedBox(height: isCompactH ? 8 : 12),

              SizedBox(
                height: bottomSafe > 0
                    ? bottomSafe + 8
                    : (isCompactH ? 10 : 14),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReceiptAction(PaceColors c, TextTheme t) {
    final hasReceipt = _receiptPath != null;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: hasReceipt ? _previewReceipt : _pickReceipt,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (_scanningOcr)
            const SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else if (hasReceipt)
            ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: Image.file(
                File(_receiptPath!),
                width: 22,
                height: 22,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) =>
                    Icon(Icons.receipt_outlined, size: 16, color: c.muted),
              ),
            )
          else
            Icon(Icons.document_scanner_outlined, size: 16, color: c.muted),
          const SizedBox(width: 6),
          Text(
            _scanningOcr ? 'Scanning...' : 'Receipt',
            style: t.bodyMedium?.copyWith(
              fontSize: 13.5,
              color: hasReceipt ? c.ink : c.muted,
              fontWeight: FontWeight.w500,
            ),
          ),
          if (hasReceipt) ...[
            const SizedBox(width: 2),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => setState(() => _receiptPath = null),
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Icon(Icons.close_rounded, size: 15, color: c.muted),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSplitAction(PaceColors c, TextTheme t) {
    final active = _isReimbursable;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _editSplits,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            active ? Icons.schedule_rounded : Icons.swap_horiz_rounded,
            size: 16,
            color: active ? c.ink : c.muted,
          ),
          const SizedBox(width: 6),
          Text(
            _splits.isNotEmpty
                ? 'Split (${_splits.length + 1})'
                : (active ? 'Pending' : 'Split'),
            style: t.bodyMedium?.copyWith(
              fontSize: 13.5,
              color: active ? c.ink : c.muted,
              fontWeight: active ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _SheetDetailRow extends StatelessWidget {
  const _SheetDetailRow({
    required this.label,
    required this.height,
    this.value,
    this.trailing,
    this.onTap,
    this.mutedValue = false,
  });

  final String label;
  final double height;
  final String? value;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool mutedValue;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: c.divider, width: 1)),
        ),
        child: Row(
          children: [
            Text(
              label,
              style: t.bodySmall?.copyWith(
                fontSize: 13,
                color: c.muted,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Align(
                alignment: Alignment.centerRight,
                child:
                    trailing ??
                    Text(
                      value ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.right,
                      style: t.bodyMedium?.copyWith(
                        fontSize: 14,
                        color: mutedValue ? c.mutedSoft : c.ink,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
              ),
            ),
            const SizedBox(width: 2),
            Icon(Icons.chevron_right_rounded, size: 18, color: c.mutedSoft),
          ],
        ),
      ),
    );
  }
}

class _KeypadRow extends StatelessWidget {
  const _KeypadRow({required this.keys, required this.onKey, this.height = 46});

  final List<String> keys;
  final ValueChanged<String> onKey;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final keySize = height <= 38 ? 21.0 : 23.0;
    return Row(
      children: keys.map((k) {
        return Expanded(
          child: InkWell(
            onTap: () => onKey(k),
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(
              height: height,
              child: Center(
                child: k == 'back'
                    ? Icon(Icons.backspace_outlined, size: 20, color: c.ink)
                    : Text(
                        k,
                        style: PaceTheme.tabular(
                          TextStyle(
                            fontFamily: PaceTheme.fontFamily,
                            fontSize: keySize,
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
