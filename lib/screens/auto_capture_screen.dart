import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../services/pace_platform.dart';
import '../state/pace_controller.dart';
import '../theme/pace_theme.dart';
import '../widgets/pace_widgets.dart';

class AutoCaptureScreen extends StatefulWidget {
  const AutoCaptureScreen({super.key, required this.controller});

  final PaceController controller;

  @override
  State<AutoCaptureScreen> createState() => _AutoCaptureScreenState();
}

class _AutoCaptureScreenState extends State<AutoCaptureScreen>
    with WidgetsBindingObserver {
  bool _listenerEnabled = false;
  Set<String> _watched = {};
  List<InstalledAppInfo> _apps = [];
  String _search = '';
  bool _loadingApps = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refresh();
    }
  }

  Future<void> _refresh() async {
    final enabled = await PacePlatform.isNotificationListenerEnabled();
    final watched = await PacePlatform.getWatchedPackages();
    await widget.controller.syncPlatformQueues();
    final apps = await PacePlatform.getInstalledApps();
    if (!mounted) return;
    setState(() {
      _listenerEnabled = enabled;
      _watched = watched.toSet();
      _apps = apps;
      _loadingApps = false;
    });
  }

  Future<void> _toggleMaster(bool v) async {
    if (v && !_listenerEnabled) {
      await PacePlatform.openNotificationListenerSettings();
      return;
    }
    await PacePlatform.setAutoCaptureEnabled(v);
    await widget.controller.updateSettings(
      widget.controller.settings.copyWith(autoCaptureEnabled: v),
    );
  }

  Future<void> _toggleApp(String pkg, bool on) async {
    HapticFeedback.selectionClick();
    final next = Set<String>.from(_watched);
    if (on) {
      next.add(pkg);
    } else {
      next.remove(pkg);
    }
    setState(() => _watched = next);
    await PacePlatform.setWatchedPackages(next.toList());
  }

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    final ctrl = widget.controller;

    return ListenableBuilder(
      listenable: ctrl,
      builder: (context, _) {
        final pending = ctrl.pendingCaptures;
        final filteredApps = _search.trim().isEmpty
            ? _apps
            : _apps
                .where((a) =>
                    a.label.toLowerCase().contains(_search.toLowerCase()) ||
                    a.packageName.toLowerCase().contains(_search.toLowerCase()))
                .toList();

        // Keep watched apps pinned at the top.
        filteredApps.sort((a, b) {
          final aw = _watched.contains(a.packageName) ? 0 : 1;
          final bw = _watched.contains(b.packageName) ? 0 : 1;
          if (aw != bw) return aw - bw;
          return a.label.toLowerCase().compareTo(b.label.toLowerCase());
        });

        return Scaffold(
          backgroundColor: c.background,
          appBar: AppBar(
            title: Text('Auto-capture', style: t.headlineSmall),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
              onPressed: () => Navigator.pop(context),
            ),
          ),
          body: ListView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              24,
              10,
              24,
              math.max(40.0, MediaQuery.paddingOf(context).bottom + 24.0),
            ),
            children: [
              // Permission / status banner
              PaceCard(
                color: _listenerEnabled ? c.sageMist : c.amberMist,
                borderColor: Colors.transparent,
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          _listenerEnabled
                              ? Icons.verified_user_outlined
                              : Icons.notifications_active_outlined,
                          color: _listenerEnabled ? c.sage : c.amber,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _listenerEnabled
                                ? 'On-device capture ready'
                                : 'Notification access needed',
                            style: t.titleSmall?.copyWith(
                              color: _listenerEnabled ? c.sage : c.amber,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Watches only apps you toggle below. Parsed strictly on your phone — zero servers, zero internet permission.',
                      style: t.bodySmall?.copyWith(height: 1.4),
                    ),
                    if (!_listenerEnabled) ...[
                      const SizedBox(height: 12),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: c.ink,
                          foregroundColor: c.background,
                          shape: const StadiumBorder(),
                        ),
                        onPressed: PacePlatform.openNotificationListenerSettings,
                        child: const Text('Grant notification access'),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),

              PaceCard(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Enable auto-capture', style: t.bodyLarge),
                          Text(
                            'Posts a one-tap [Log] / [Dismiss] chip',
                            style: t.bodySmall?.copyWith(fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: ctrl.settings.autoCaptureEnabled && _listenerEnabled,
                      onChanged: _toggleMaster,
                    ),
                  ],
                ),
              ),

              if (pending.isNotEmpty) ...[
                const SizedBox(height: 24),
                Text('DETECTED PAYMENTS (${pending.length})', style: t.labelSmall),
                const SizedBox(height: 10),
                PaceCard(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  child: Column(
                    children: List.generate(pending.length, (i) {
                      final cap = pending[i];
                      return Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        cap.title,
                                        style: t.bodyLarge?.copyWith(
                                          fontWeight: FontWeight.w600,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    Text(
                                      '${cap.isIncome ? '+' : ''}${ctrl.formatMoney(cap.amount, overrideCurrencyCode: cap.currencyHint)}',
                                      style: PaceTheme.tabular(
                                        t.titleSmall!.copyWith(
                                          color: cap.isIncome ? c.sage : c.ink,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${cap.appLabel} · ${DateFormat('MMM d, h:mm a').format(cap.timestamp)}',
                                  style: t.bodySmall?.copyWith(fontSize: 11.5),
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    FilledButton.tonal(
                                      style: FilledButton.styleFrom(
                                        backgroundColor: c.sageMist,
                                        foregroundColor: c.sage,
                                        shape: const StadiumBorder(),
                                        visualDensity: VisualDensity.compact,
                                      ),
                                      onPressed: () {
                                        HapticFeedback.mediumImpact();
                                        ctrl.approveCapture(cap);
                                      },
                                      child: const Text('Log'),
                                    ),
                                    const SizedBox(width: 8),
                                    TextButton(
                                      style: TextButton.styleFrom(
                                        visualDensity: VisualDensity.compact,
                                      ),
                                      onPressed: () => ctrl.dismissCapture(cap.id),
                                      child: Text(
                                        'Dismiss',
                                        style: TextStyle(color: c.muted),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          if (i != pending.length - 1)
                            Divider(height: 1, color: c.divider),
                        ],
                      );
                    }),
                  ),
                ),
              ],

              const SizedBox(height: 24),
              Text('WATCHED APPS (${_watched.length})', style: t.labelSmall),
              const SizedBox(height: 10),
              TextField(
                onChanged: (v) => setState(() => _search = v),
                style: t.bodyMedium,
                decoration: InputDecoration(
                  hintText: 'Filter installed apps...',
                  hintStyle: t.bodySmall,
                  prefixIcon: Icon(Icons.search_rounded, size: 18, color: c.muted),
                  filled: true,
                  fillColor: c.surface,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              if (_loadingApps)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (filteredApps.isEmpty)
                PaceCard(
                  padding: const EdgeInsets.all(20),
                  child: Center(
                    child: Text(
                      'No apps listed (Android device required).',
                      style: t.bodySmall,
                    ),
                  ),
                )
              else
                PaceCard(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  child: Column(
                    children: List.generate(
                      math.min(filteredApps.length, 60),
                      (i) {
                        final app = filteredApps[i];
                        final active = _watched.contains(app.packageName);
                        return Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          app.label,
                                          style: t.bodyMedium?.copyWith(
                                            fontWeight: active
                                                ? FontWeight.w600
                                                : FontWeight.w400,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        Text(
                                          app.packageName,
                                          style: t.bodySmall?.copyWith(fontSize: 10.5),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                  Switch(
                                    value: active,
                                    onChanged: (v) =>
                                        _toggleApp(app.packageName, v),
                                  ),
                                ],
                              ),
                            ),
                            if (i != math.min(filteredApps.length, 60) - 1)
                              Divider(height: 1, color: c.divider),
                          ],
                        );
                      },
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
