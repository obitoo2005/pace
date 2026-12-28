import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../data/pace_database.dart';
import '../services/pace_platform.dart';
import '../state/pace_controller.dart';
import '../theme/pace_theme.dart';
import '../widgets/pace_widgets.dart';

class LanSyncScreen extends StatefulWidget {
  const LanSyncScreen({super.key, required this.controller});

  final PaceController controller;

  @override
  State<LanSyncScreen> createState() => _LanSyncScreenState();
}

class _LanSyncScreenState extends State<LanSyncScreen> {
  int _tab = 0; // 0 = Host (Show QR), 1 = Join (Paste code)
  String? _pairingUri;
  String? _hostAddress;
  String? _status;
  bool _busy = false;
  final _codeCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    PacePlatform.setLanSyncHandler(_handleIncomingPayload);
  }

  @override
  void dispose() {
    PacePlatform.setLanSyncHandler(null);
    PacePlatform.stopLanSyncHost();
    _codeCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleIncomingPayload(String jsonPayload) async {
    try {
      final remote = PaceExportHelper.parseJsonBackup(jsonPayload);
      final added = await widget.controller.mergeSyncBackup(remote);
      if (!mounted) return;
      HapticFeedback.heavyImpact();
      setState(() {
        _status = added > 0
            ? 'Synced! Merged $added new items over encrypted Wi-Fi.'
            : 'Already up to date — zero new items.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _status = 'Sync payload error: $e');
    }
  }

  Future<void> _startHost() async {
    setState(() {
      _busy = true;
      _status = null;
    });
    try {
      final info =
          await PacePlatform.startLanSyncHost(widget.controller.exportJson());
      if (!mounted) return;
      setState(() {
        _pairingUri = info?['pairingUri'] as String?;
        final ip = info?['ip'] as String? ?? '—';
        final port = info?['port']?.toString() ?? '';
        _hostAddress = '$ip:$port';
        _status = 'Listening on your Wi-Fi with AES-256-GCM ephemeral key.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _status = 'Could not start host: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _connectClient() async {
    final uri = _codeCtrl.text.trim();
    if (!uri.startsWith('pace-sync://')) {
      setState(() => _status = 'Paste a valid pace-sync:// pairing code.');
      return;
    }
    setState(() {
      _busy = true;
      _status = 'Exchanging encrypted snapshot...';
    });
    try {
      final remoteJson = await PacePlatform.connectLanSyncClient(
        pairingUri: uri,
        localJson: widget.controller.exportJson(),
      );
      final remote = PaceExportHelper.parseJsonBackup(remoteJson);
      final added = await widget.controller.mergeSyncBackup(remote);
      if (!mounted) return;
      HapticFeedback.heavyImpact();
      setState(() {
        _status = added > 0
            ? 'Synced! Merged $added new items from peer device.'
            : 'Both devices already match!';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _status = 'Connection failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        title: Text('Local Wi-Fi Sync', style: t.headlineSmall),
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
            color: c.sageMist,
            borderColor: Colors.transparent,
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('ZERO-KNOWLEDGE PEER SYNC', style: t.labelSmall),
                const SizedBox(height: 6),
                Text(
                  'Direct device-to-device merge on the same Wi-Fi using a one-time 256-bit AES-GCM key. Zero cloud, zero accounts.',
                  style: t.bodySmall?.copyWith(height: 1.4),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          PaceSegmentedToggle(
            options: const ['Host (QR)', 'Join'],
            selectedIndex: _tab,
            onChanged: (idx) => setState(() => _tab = idx),
          ),
          const SizedBox(height: 20),

          if (_tab == 0) ...[
            if (_pairingUri == null)
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: c.ink,
                    foregroundColor: c.background,
                    shape: const StadiumBorder(),
                  ),
                  onPressed: _busy ? null : _startHost,
                  icon: const Icon(Icons.wifi_tethering_rounded, size: 20),
                  label: Text(_busy ? 'Starting...' : 'Start secure Wi-Fi host'),
                ),
              )
            else
              PaceCard(
                padding: const EdgeInsets.all(22),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: QrImageView(
                        data: _pairingUri!,
                        size: 200,
                        backgroundColor: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Host $_hostAddress',
                      style: PaceTheme.tabular(t.titleSmall!),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Scan or copy this ephemeral code into the second phone under Local Wi-Fi Sync → Join.',
                      textAlign: TextAlign.center,
                      style: t.bodySmall?.copyWith(fontSize: 12),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.tonalIcon(
                            style: FilledButton.styleFrom(
                              backgroundColor: c.sageMist,
                              foregroundColor: c.sage,
                              shape: const StadiumBorder(),
                            ),
                            onPressed: () {
                              Clipboard.setData(
                                ClipboardData(text: _pairingUri!),
                              );
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Copied pairing code'),
                                ),
                              );
                            },
                            icon: const Icon(Icons.copy_rounded, size: 17),
                            label: const Text('Copy code'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: c.border),
                            foregroundColor: c.ink,
                            shape: const StadiumBorder(),
                          ),
                          onPressed: () async {
                            await PacePlatform.stopLanSyncHost();
                            if (mounted) {
                              setState(() {
                                _pairingUri = null;
                                _hostAddress = null;
                                _status = 'Host stopped.';
                              });
                            }
                          },
                          child: const Text('Stop'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
          ] else ...[
            TextField(
              controller: _codeCtrl,
              maxLines: 3,
              style: t.bodySmall?.copyWith(color: c.ink),
              decoration: InputDecoration(
                labelText: 'Paste pairing code (pace-sync://...)',
                filled: true,
                fillColor: c.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: c.ink,
                  foregroundColor: c.background,
                  shape: const StadiumBorder(),
                ),
                onPressed: _busy ? null : _connectClient,
                icon: const Icon(Icons.sync_rounded, size: 20),
                label: Text(_busy ? 'Syncing...' : 'Connect & merge'),
              ),
            ),
          ],

          if (_status != null) ...[
            const SizedBox(height: 16),
            Center(
              child: Text(
                _status!,
                textAlign: TextAlign.center,
                style: t.bodySmall?.copyWith(
                  color: c.sage,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
