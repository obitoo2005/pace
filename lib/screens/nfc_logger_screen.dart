import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../services/pace_platform.dart';
import '../state/pace_controller.dart';
import '../theme/pace_theme.dart';
import '../widgets/pace_widgets.dart';

class NfcLoggerScreen extends StatefulWidget {
  const NfcLoggerScreen({super.key, required this.controller});

  final PaceController controller;

  @override
  State<NfcLoggerScreen> createState() => _NfcLoggerScreenState();
}

class _NfcLoggerScreenState extends State<NfcLoggerScreen> {
  final _titleCtrl = TextEditingController(text: 'Coffee');
  final _amountCtrl = TextEditingController(text: '6.50');
  String? _categoryId;
  bool _nfcReady = false;
  bool _writing = false;
  String? _statusMsg;

  @override
  void initState() {
    super.initState();
    _categoryId = widget.controller.categories.isNotEmpty
        ? widget.controller.categories.first.id
        : null;
    _checkNfc();
  }

  @override
  void dispose() {
    if (_writing) PacePlatform.cancelNfcTagWrite();
    _titleCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  Future<void> _checkNfc() async {
    final ok = await PacePlatform.isNfcAvailable();
    if (mounted) setState(() => _nfcReady = ok);
  }

  String _buildUri() {
    final title = _titleCtrl.text.trim().isNotEmpty
        ? _titleCtrl.text.trim()
        : 'Expense';
    final amount = double.tryParse(_amountCtrl.text.trim()) ?? 0;
    final params = <String, String>{
      'title': title,
      'amount': amount.toStringAsFixed(2),
      'cat': ?_categoryId,
    };
    return Uri(scheme: 'pace', host: 'log', queryParameters: params).toString();
  }

  Future<void> _writeTag() async {
    final amount = double.tryParse(_amountCtrl.text.trim()) ?? 0;
    if (amount <= 0) return;
    setState(() {
      _writing = true;
      _statusMsg = 'Hold an NFC sticker near the back of your phone...';
    });
    try {
      final ok = await PacePlatform.prepareNfcTagWrite(_buildUri());
      if (!mounted) return;
      if (ok) HapticFeedback.heavyImpact();
      setState(() {
        _writing = false;
        _statusMsg = ok
            ? 'Tag written! Tap it anytime to log instantly.'
            : 'Write cancelled or tag is read-only.';
      });
    } on PlatformException catch (e) {
      if (!mounted) return;
      setState(() {
        _writing = false;
        _statusMsg = e.message ?? 'Could not write NFC tag.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    final ctrl = widget.controller;
    final previewUri = _buildUri();

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        title: Text('NFC Instant Logger', style: t.headlineSmall),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          24,
          12,
          24,
          math.max(40.0, MediaQuery.paddingOf(context).bottom + 24.0),
        ),
        children: [
          PaceCard(
            color: _nfcReady ? c.sageMist : c.amberMist,
            borderColor: Colors.transparent,
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Icon(
                  Icons.nfc_rounded,
                  size: 26,
                  color: _nfcReady ? c.sage : c.amber,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _nfcReady ? 'NFC ready' : 'NFC off or unavailable',
                        style: t.titleSmall?.copyWith(
                          color: _nfcReady ? c.sage : c.amber,
                        ),
                      ),
                      Text(
                        'Program a \$0.30 NFC tag by your espresso machine or wallet — tap phone to log instantly.',
                        style: t.bodySmall?.copyWith(fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          TextField(
            controller: _titleCtrl,
            onChanged: (_) => setState(() {}),
            textCapitalization: TextCapitalization.words,
            style: t.bodyLarge,
            decoration: InputDecoration(
              labelText: 'Expense title',
              filled: true,
              fillColor: c.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _amountCtrl,
            onChanged: (_) => setState(() {}),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: PaceTheme.tabular(t.bodyLarge!),
            decoration: InputDecoration(
              labelText: 'Amount (${ctrl.currency.symbol})',
              filled: true,
              fillColor: c.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text('CATEGORY', style: t.labelSmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: ctrl.categories.map((cat) {
              return ChoiceChip(
                label: Text(cat.name),
                selected: _categoryId == cat.id,
                showCheckmark: false,
                selectedColor: c.ink,
                backgroundColor: c.surfaceSubtle,
                side: BorderSide.none,
                shape: const StadiumBorder(),
                onSelected: (_) => setState(() => _categoryId = cat.id),
              );
            }).toList(),
          ),
          const SizedBox(height: 20),

          PaceCard(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    previewUri,
                    style: t.bodySmall?.copyWith(fontSize: 11.5),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  tooltip: 'Copy link',
                  icon: Icon(Icons.copy_rounded, size: 18, color: c.muted),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: previewUri));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Copied NFC link')),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          if (_statusMsg != null) ...[
            Center(
              child: Text(
                _statusMsg!,
                textAlign: TextAlign.center,
                style: t.bodySmall?.copyWith(
                  color: _writing ? c.amber : c.sage,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],

          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: c.ink,
                foregroundColor: c.background,
                shape: const StadiumBorder(),
              ),
              onPressed: _writing
                  ? () {
                      PacePlatform.cancelNfcTagWrite();
                      setState(() {
                        _writing = false;
                        _statusMsg = 'Cancelled.';
                      });
                    }
                  : _writeTag,
              icon: Icon(
                _writing ? Icons.close_rounded : Icons.nfc_rounded,
                size: 19,
              ),
              label: Text(
                _writing ? 'Cancel waiting for tag' : 'Write to NFC tag',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
