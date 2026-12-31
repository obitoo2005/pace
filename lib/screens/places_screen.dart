import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../services/pace_haptics.dart';
import '../services/pace_platform.dart';
import '../state/pace_controller.dart';
import '../theme/pace_theme.dart';
import '../widgets/pace_widgets.dart';

class PlacesScreen extends StatefulWidget {
  const PlacesScreen({super.key, required this.controller});

  final PaceController controller;

  @override
  State<PlacesScreen> createState() => _PlacesScreenState();
}

class _PlacesScreenState extends State<PlacesScreen> {
  String? _status;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    final ctrl = widget.controller;

    return ListenableBuilder(
      listenable: ctrl,
      builder: (context, _) {
        final s = ctrl.settings;
        final places = ctrl.places;
        final nearby = ctrl.nearbyPlace;

        return Scaffold(
          backgroundColor: c.background,
          appBar: AppBar(
            title: Text('Smart Places', style: t.headlineSmall),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
              onPressed: () => Navigator.pop(context),
            ),
            actions: [
              IconButton(
                tooltip: 'Add place',
                icon: Icon(Icons.add_rounded, color: c.ink, size: 25),
                onPressed: () => _openEditor(context),
              ),
              const SizedBox(width: 6),
            ],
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
                    Text('100% OFFLINE GEOFENCES', style: t.labelSmall),
                    const SizedBox(height: 6),
                    Text(
                      'When you open Pace near a saved café or grocery store, a quiet one-tap button pops to the top of Home. Coordinates never leave your device.',
                      style: t.bodySmall?.copyWith(height: 1.4),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              PaceCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Enable nearby suggestions', style: t.bodyLarge),
                          Text(
                            nearby != null
                                ? 'Matched: ${nearby.name}'
                                : 'Checks coarse location only when opened',
                            style: t.bodySmall?.copyWith(fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: s.geofenceEnabled,
                      onChanged: (v) async {
                        await ctrl.updateSettings(
                          s.copyWith(geofenceEnabled: v),
                        );
                        if (v) {
                          final match = await ctrl.refreshNearbyPlace(
                            requestPermission: true,
                          );
                          if (mounted) {
                            setState(() {
                              _status = match != null
                                  ? 'You are near ${match.name}.'
                                  : 'Location ready — no saved place nearby.';
                            });
                          }
                        }
                      },
                    ),
                  ],
                ),
              ),
              if (_status != null) ...[
                const SizedBox(height: 10),
                Text(
                  _status!,
                  style: t.bodySmall?.copyWith(
                    color: c.sage,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 20),
              Divider(height: 1, color: c.divider),

              if (places.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 38),
                  child: Column(
                    children: [
                      Icon(
                        Icons.location_on_outlined,
                        size: 34,
                        color: c.muted.withValues(alpha: 0.5),
                      ),
                      const SizedBox(height: 10),
                      Text('No saved places yet', style: t.titleSmall),
                      const SizedBox(height: 4),
                      Text(
                        'Pin your favorite coffee shop or market for instant one-tap logging.',
                        textAlign: TextAlign.center,
                        style: t.bodySmall,
                      ),
                    ],
                  ),
                )
              else
                ...places.map((p) {
                  final cat = ctrl.categoryById(p.categoryId);
                  final isNearby = nearby?.id == p.id;
                  return Column(
                    children: [
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 2,
                          vertical: 6,
                        ),
                        leading: PaceCategoryBadge(
                          category: cat,
                          size: 36,
                          iconSize: 18,
                        ),
                        title: Text(
                          isNearby ? '${p.name} · Nearby' : p.name,
                          style: t.titleSmall?.copyWith(
                            color: isNearby ? c.sage : c.ink,
                          ),
                        ),
                        subtitle: Text(
                          '${ctrl.displayMoney(p.defaultAmount)} · ${p.radiusMeters.round()}m radius',
                          style: t.bodySmall?.copyWith(fontSize: 12),
                        ),
                        trailing: IconButton(
                          icon: Icon(
                            Icons.delete_outline_rounded,
                            size: 19,
                            color: c.muted,
                          ),
                          onPressed: () => ctrl.deletePlace(p.id),
                        ),
                      ),
                      Divider(height: 1, color: c.divider),
                    ],
                  );
                }),
            ],
          ),
        );
      },
    );
  }

  Future<void> _openEditor(BuildContext context) async {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    final ctrl = widget.controller;
    final nameCtrl = TextEditingController();
    final amtCtrl = TextEditingController(text: '6.50');
    final latCtrl = TextEditingController();
    final lngCtrl = TextEditingController();
    String? catId = ctrl.categories.isNotEmpty
        ? ctrl.categories.first.id
        : null;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
          child: Container(
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(28),
              ),
            ),
            padding: EdgeInsets.fromLTRB(
              24,
              18,
              24,
              MediaQuery.paddingOf(ctx).bottom + 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Add smart place', style: t.headlineSmall),
                  const SizedBox(height: 14),
                  TextField(
                    controller: nameCtrl,
                    textCapitalization: TextCapitalization.words,
                    decoration: InputDecoration(
                      labelText: 'Place / merchant name',
                      hintText: 'e.g. Blue Bottle Coffee',
                      filled: true,
                      fillColor: c.surfaceSubtle,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: amtCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Default amount (${ctrl.currency.symbol})',
                      filled: true,
                      fillColor: c.surfaceSubtle,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: latCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                            signed: true,
                          ),
                          decoration: InputDecoration(
                            labelText: 'Latitude',
                            filled: true,
                            fillColor: c.surfaceSubtle,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: lngCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                            signed: true,
                          ),
                          decoration: InputDecoration(
                            labelText: 'Longitude',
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
                  const SizedBox(height: 8),
                  TextButton.icon(
                    icon: Icon(
                      Icons.my_location_rounded,
                      size: 16,
                      color: c.sage,
                    ),
                    label: Text(
                      'Use current location',
                      style: TextStyle(color: c.sage),
                    ),
                    onPressed: () async {
                      final loc = await PacePlatform.getLastKnownLocation(
                        requestIfMissing: true,
                      );
                      if (loc != null) {
                        latCtrl.text = loc.lat.toStringAsFixed(5);
                        lngCtrl.text = loc.lng.toStringAsFixed(5);
                        setSheetState(() {});
                      }
                    },
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: ctrl.categories.map((cat) {
                      return ChoiceChip(
                        label: Text(cat.name),
                        selected: catId == cat.id,
                        showCheckmark: false,
                        selectedColor: c.ink,
                        backgroundColor: c.surfaceSubtle,
                        side: BorderSide.none,
                        shape: const StadiumBorder(),
                        onSelected: (_) => setSheetState(() => catId = cat.id),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: c.ink,
                        foregroundColor: c.background,
                        shape: const StadiumBorder(),
                      ),
                      onPressed: () async {
                        final name = nameCtrl.text.trim();
                        final amt = double.tryParse(amtCtrl.text.trim()) ?? 0;
                        final lat = double.tryParse(latCtrl.text.trim());
                        final lng = double.tryParse(lngCtrl.text.trim());
                        if (name.isEmpty ||
                            amt <= 0 ||
                            lat == null ||
                            lng == null) {
                          return;
                        }
                        PaceHaptics.saveConfirm();
                        await ctrl.savePlace(
                          SavedPlace(
                            id: 'plc_${DateTime.now().microsecondsSinceEpoch}',
                            name: name,
                            lat: lat,
                            lng: lng,
                            defaultAmount: amt,
                            categoryId: catId,
                          ),
                        );
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                      child: const Text('Save place'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
