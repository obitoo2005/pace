import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../state/pace_controller.dart';
import '../theme/pace_theme.dart';
import '../widgets/pace_widgets.dart';

class WalletsScreen extends StatelessWidget {
  const WalletsScreen({super.key, required this.controller});

  final PaceController controller;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final wallets = controller.wallets;
        final totals = controller.walletTotals;
        if (totals.isEmpty) totals[controller.currency.code] = 0;

        return Scaffold(
          backgroundColor: c.background,
          appBar: AppBar(
            title: Text('Wallets', style: t.headlineSmall),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
              onPressed: () => Navigator.pop(context),
            ),
            actions: [
              if (wallets.length >= 2)
                IconButton(
                  tooltip: 'Transfer between wallets',
                  icon: Icon(Icons.swap_horiz_rounded, color: c.sage, size: 24),
                  onPressed: () => _openTransferSheet(context),
                ),
              IconButton(
                tooltip: 'Add wallet',
                icon: Icon(Icons.add_rounded, color: c.ink, size: 25),
                onPressed: () => _openEditor(context, null),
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
                padding: const EdgeInsets.all(22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('NET LIQUID CASH', style: t.labelSmall),
                    const SizedBox(height: 6),
                    for (final total in totals.entries)
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          controller.displayMoney(
                            total.value,
                            overrideCurrencyCode: total.key,
                          ),
                          style: PaceTheme.tabular(
                            t.headlineMedium!.copyWith(
                              fontSize: 32,
                              color: c.ink,
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(height: 4),
                    Text(
                      wallets.isEmpty
                          ? 'Track cash, bank accounts, and vaults offline.'
                          : 'Across ${wallets.length} ${wallets.length == 1 ? 'account' : 'accounts'} · Transfers never inflate spend',
                      style: t.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              if (wallets.isEmpty)
                PaceCard(
                  padding: const EdgeInsets.all(26),
                  child: Column(
                    children: [
                      Icon(
                        Icons.account_balance_wallet_outlined,
                        size: 36,
                        color: c.sage,
                      ),
                      const SizedBox(height: 10),
                      Text('No wallets yet', style: t.titleSmall),
                      const SizedBox(height: 6),
                      Text(
                        'Add Cash, Main Bank, or Savings Vault to track your real liquid balances.',
                        textAlign: TextAlign.center,
                        style: t.bodySmall,
                      ),
                      const SizedBox(height: 14),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: c.ink,
                          foregroundColor: c.background,
                          shape: const StadiumBorder(),
                        ),
                        onPressed: () => _openEditor(context, null),
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text('Add wallet'),
                      ),
                    ],
                  ),
                )
              else
                ...wallets.map((w) {
                  final badgeInk = c.isDark
                      ? const Color(0xFF0B0B0D)
                      : Colors.white;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: PaceCard(
                      padding: const EdgeInsets.all(18),
                      onTap: () => _openEditor(context, w),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: c.ink,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(w.icon, size: 20, color: badgeInk),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  w.name,
                                  style: t.titleMedium?.copyWith(
                                    fontSize: 15.5,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  w.currencyCode,
                                  style: t.bodySmall?.copyWith(fontSize: 11.5),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            controller.displayMoney(
                              w.balance,
                              overrideCurrencyCode: w.currencyCode,
                            ),
                            style: PaceTheme.tabular(
                              t.titleMedium!.copyWith(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: w.balance < 0 ? c.danger : c.ink,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),

              if (wallets.length >= 2) ...[
                const SizedBox(height: 8),
                Center(
                  child: FilledButton.tonalIcon(
                    style: FilledButton.styleFrom(
                      backgroundColor: c.sageMist,
                      foregroundColor: c.sage,
                      shape: const StadiumBorder(),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                    ),
                    onPressed: () => _openTransferSheet(context),
                    icon: const Icon(Icons.swap_horiz_rounded, size: 19),
                    label: const Text('Transfer between wallets'),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  void _openEditor(BuildContext context, WalletAccount? editing) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    final nameCtrl = TextEditingController(text: editing?.name ?? '');
    final balCtrl = TextEditingController(
      text: editing != null ? editing.balance.toStringAsFixed(2) : '',
    );
    var colorKey = editing?.colorKey ?? 'sage';
    var currencyCode = editing?.currencyCode ?? controller.currency.code;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final bottomInset = MediaQuery.viewInsetsOf(ctx).bottom;
          return Padding(
            padding: EdgeInsets.only(bottom: bottomInset),
            child: Container(
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(28),
                ),
              ),
              padding: EdgeInsets.fromLTRB(
                24,
                14,
                24,
                MediaQuery.paddingOf(ctx).bottom + 20,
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
                    Row(
                      children: [
                        Text(
                          editing != null ? 'Edit wallet' : 'New wallet',
                          style: t.headlineSmall,
                        ),
                        const Spacer(),
                        if (editing != null)
                          IconButton(
                            icon: Icon(
                              Icons.delete_outline_rounded,
                              color: c.danger,
                            ),
                            onPressed: () async {
                              await controller.deleteWallet(editing.id);
                              if (ctx.mounted) Navigator.pop(ctx);
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: nameCtrl,
                      textCapitalization: TextCapitalization.words,
                      style: t.bodyLarge,
                      decoration: InputDecoration(
                        labelText: 'Account name',
                        hintText: 'e.g. Main Bank, Cash, Savings Vault',
                        filled: true,
                        fillColor: c.surfaceSubtle,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: balCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                        signed: true,
                      ),
                      style: PaceTheme.tabular(t.bodyLarge!),
                      decoration: InputDecoration(
                        labelText: 'Current balance ($currencyCode)',
                        filled: true,
                        fillColor: c.surfaceSubtle,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text('COLOR', style: t.labelSmall),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 10,
                      children: CategoryPalette.swatches.asMap().entries.map((
                        entry,
                      ) {
                        final s = entry.value;
                        final active = s.key == colorKey;
                        final shades = [
                          c.ink,
                          c.muted,
                          c.mutedSoft,
                          c.ringTrack,
                        ];
                        final dot = shades[entry.key % shades.length];
                        return GestureDetector(
                          onTap: () => setSheetState(() => colorKey = s.key),
                          child: Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: c.surfaceSubtle,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: active ? c.ink : Colors.transparent,
                                width: 2,
                              ),
                            ),
                            child: Center(
                              child: Container(
                                width: 12,
                                height: 12,
                                decoration: BoxDecoration(
                                  color: dot,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                    Text('CURRENCY', style: t.labelSmall),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: CurrencyOption.all.take(6).map((cur) {
                        final active = cur.code == currencyCode;
                        return ChoiceChip(
                          label: Text(cur.code),
                          selected: active,
                          showCheckmark: false,
                          selectedColor: c.sageMist,
                          backgroundColor: c.surfaceSubtle,
                          side: BorderSide.none,
                          shape: const StadiumBorder(),
                          onSelected: (_) =>
                              setSheetState(() => currencyCode = cur.code),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),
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
                          if (name.isEmpty) return;
                          final bal =
                              double.tryParse(balCtrl.text.trim()) ?? 0.0;
                          HapticFeedback.mediumImpact();
                          await controller.saveWallet(
                            WalletAccount(
                              id:
                                  editing?.id ??
                                  'wal_${DateTime.now().microsecondsSinceEpoch}',
                              name: name,
                              balance: bal,
                              currencyCode: currencyCode,
                              colorKey: colorKey,
                              sortOrder:
                                  editing?.sortOrder ??
                                  controller.wallets.length,
                            ),
                          );
                          if (ctx.mounted) Navigator.pop(ctx);
                        },
                        child: Text(
                          editing != null ? 'Save wallet' : 'Create wallet',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _openTransferSheet(BuildContext context) {
    final wallets = controller.wallets;
    if (wallets.length < 2) return;
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    var fromId = wallets[0].id;
    var toId = wallets[1].id;
    var amountText = '';
    var receivedText = '';
    var saving = false;
    String? error;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final fromCode = wallets
              .firstWhere((w) => w.id == fromId)
              .currencyCode;
          final toCode = wallets.firstWhere((w) => w.id == toId).currencyCode;
          final convert = fromCode != toCode;
          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(ctx).bottom,
            ),
            child: Container(
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(28),
                ),
              ),
              padding: EdgeInsets.fromLTRB(
                24,
                16,
                24,
                MediaQuery.paddingOf(ctx).bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Transfer funds', style: t.headlineSmall),
                    const SizedBox(height: 6),
                    Text(
                      'Moves balance between accounts without counting as spending.',
                      style: t.bodySmall,
                    ),
                    const SizedBox(height: 16),
                    Text('FROM', style: t.labelSmall),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: wallets.map((w) {
                        return ChoiceChip(
                          label: Text(w.name),
                          selected: fromId == w.id,
                          showCheckmark: false,
                          selectedColor: c.sageMist,
                          backgroundColor: c.surfaceSubtle,
                          side: BorderSide.none,
                          shape: const StadiumBorder(),
                          onSelected: (_) => setSheetState(() {
                            fromId = w.id;
                            receivedText = '';
                            error = null;
                          }),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),
                    Text('TO', style: t.labelSmall),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: wallets.map((w) {
                        return ChoiceChip(
                          label: Text(w.name),
                          selected: toId == w.id,
                          showCheckmark: false,
                          selectedColor: c.sageMist,
                          backgroundColor: c.surfaceSubtle,
                          side: BorderSide.none,
                          shape: const StadiumBorder(),
                          onSelected: (_) => setSheetState(() {
                            toId = w.id;
                            receivedText = '';
                            error = null;
                          }),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      onChanged: (value) => amountText = value,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      style: PaceTheme.tabular(t.bodyLarge!),
                      decoration: InputDecoration(
                        labelText: 'Amount ($fromCode)',
                        filled: true,
                        fillColor: c.surfaceSubtle,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    if (convert) ...[
                      const SizedBox(height: 10),
                      TextField(
                        key: ValueKey((fromId, toId)),
                        onChanged: (value) => receivedText = value,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: 'Amount received ($toCode)',
                        ),
                      ),
                    ],
                    if (error != null)
                      Text(
                        error!,
                        style: t.bodySmall?.copyWith(color: c.danger),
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
                        onPressed: saving
                            ? null
                            : () async {
                                final amt =
                                    double.tryParse(amountText.trim()) ?? 0;
                                final credit = convert
                                    ? double.tryParse(receivedText.trim()) ??
                                          0.0
                                    : amt;
                                if (fromId == toId) {
                                  setSheetState(
                                    () =>
                                        error = 'Choose two different wallets.',
                                  );
                                  return;
                                }
                                if (amt <= 0 ||
                                    !amt.isFinite ||
                                    credit <= 0 ||
                                    !credit.isFinite) {
                                  setSheetState(
                                    () => error = 'Enter a positive amount for each wallet.',
                                  );
                                  return;
                                }
                                setSheetState(() => saving = true);
                                HapticFeedback.mediumImpact();
                                try {
                                  await controller.transferBetweenWallets(
                                    fromId: fromId,
                                    toId: toId,
                                    amount: amt,
                                    receivedAmount: credit,
                                  );
                                  if (ctx.mounted) Navigator.pop(ctx);
                                } catch (_) {
                                  if (ctx.mounted) {
                                    setSheetState(() {
                                      saving = false;
                                      error = 'Transfer failed. Check your wallets and try again.';
                                    });
                                  }
                                }
                              },
                        child: const Text('Move funds'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
