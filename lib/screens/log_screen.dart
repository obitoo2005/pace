import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../state/pace_controller.dart';
import '../theme/pace_theme.dart';
import '../widgets/pace_widgets.dart';
import 'add_expense_sheet.dart';

class LogScreen extends StatefulWidget {
  const LogScreen({
    super.key,
    required this.controller,
    this.initialCategoryId,
    this.showBackButton = false,
  });

  final PaceController controller;
  final String? initialCategoryId;
  final bool showBackButton;

  @override
  State<LogScreen> createState() => _LogScreenState();
}

class _LogScreenState extends State<LogScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String? _selectedCategoryId;
  String _entryFilter = 'all'; // all | expense | income | receipts | pending
  bool _allTime = false;

  @override
  void initState() {
    super.initState();
    _selectedCategoryId = widget.initialCategoryId;
  }

  @override
  void didUpdateWidget(covariant LogScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialCategoryId != oldWidget.initialCategoryId) {
      _selectedCategoryId = widget.initialCategoryId;
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  String _dayHeader(DateTime day) {
    final now = widget.controller.now;
    final today = DateTime(now.year, now.month, now.day);
    final diff = today.difference(day).inDays;
    if (diff == 0) return 'TODAY';
    if (diff == 1) return 'YESTERDAY';
    return DateFormat('MMM d').format(day).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) => _buildLog(context),
    );
  }

  Widget _buildLog(BuildContext context) {
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    final groups = widget.controller.groupedLog(
      query: _searchCtrl.text,
      categoryId: _selectedCategoryId,
      entryFilter: _entryFilter,
      allTime: _allTime,
    );
    final categories = widget.controller.categories;
    final filteredItems = groups.expand((g) => g.items).toList();
    final filteredSpent = filteredItems
        .where((i) => !i.isIncome && !i.isReimbursable)
        .fold(0.0, (s, i) => s + i.amount);
    final filteredIncome = filteredItems
        .where((i) => i.isIncome)
        .fold(0.0, (s, i) => s + i.amount);
    final pendingTotal = filteredItems.fold<double>(
      0,
      (sum, item) => sum +
          (item.splits.isEmpty ? item.amount : item.unsettledSplitTotal),
    );
    final hasActiveFilter = _searchCtrl.text.trim().isNotEmpty ||
        _selectedCategoryId != null ||
        _entryFilter != 'all' ||
        _allTime;

    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 14),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (widget.showBackButton) ...[
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                                minWidth: 32, minHeight: 32),
                            icon: Icon(
                              Icons.arrow_back_ios_new_rounded,
                              size: 18,
                              color: c.ink,
                            ),
                            onPressed: () => Navigator.pop(context),
                          ),
                          const SizedBox(width: 6),
                        ],
                        Text('Log', style: t.headlineMedium),
                        const Spacer(),
                        if (!_allTime)
                          PacePeriodSwitcher(
                            label: DateFormat('MMM')
                                .format(widget.controller.selectedMonth),
                            onPrev: () => widget.controller.shiftMonth(-1),
                            onNext: () => widget.controller.shiftMonth(1),
                          ),
                        const SizedBox(width: 4),
                        GestureDetector(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() => _allTime = !_allTime);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: _allTime ? c.ink : c.surfaceSubtle,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              'All',
                              style: TextStyle(
                                fontFamily: PaceTheme.fontFamily,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: _allTime ? c.background : c.muted,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Delicate single-line search pill
                    Container(
                      height: 44,
                      decoration: BoxDecoration(
                        color: c.surface,
                        borderRadius: BorderRadius.circular(999),
                        border: c.isDark
                            ? Border.all(color: c.border, width: 0.7)
                            : null,
                        boxShadow: c.isDark
                            ? null
                            : [
                                BoxShadow(
                                  color: c.shadow,
                                  blurRadius: 14,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                      ),
                      child: TextField(
                        controller: _searchCtrl,
                        onChanged: (_) => setState(() {}),
                        textAlignVertical: TextAlignVertical.center,
                        style: t.bodyMedium,
                        decoration: InputDecoration(
                          hintText: 'Search spending...',
                          hintStyle: t.bodyMedium?.copyWith(color: c.muted),
                          prefixIcon: Icon(
                            Icons.search_rounded,
                            size: 19,
                            color: c.muted,
                          ),
                          suffixIcon: _searchCtrl.text.isNotEmpty
                              ? IconButton(
                                  icon: Icon(
                                    Icons.close_rounded,
                                    size: 17,
                                    color: c.muted,
                                  ),
                                  onPressed: () {
                                    _searchCtrl.clear();
                                    setState(() {});
                                  },
                                )
                              : null,
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding:
                              const EdgeInsets.symmetric(vertical: 11),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Filter pills
            SliverToBoxAdapter(
              child: SizedBox(
                height: 36,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  children: [
                    _FilterPill(
                      label: 'All',
                      active: _selectedCategoryId == null && _entryFilter == 'all',
                      onTap: () => setState(() {
                        _selectedCategoryId = null;
                        _entryFilter = 'all';
                      }),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: _FilterPill(
                        label: 'Expenses',
                        active: _entryFilter == 'expense',
                        onTap: () => setState(
                          () => _entryFilter =
                              _entryFilter == 'expense' ? 'all' : 'expense',
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: _FilterPill(
                        label: 'Income',
                        active: _entryFilter == 'income',
                        onTap: () => setState(
                          () => _entryFilter =
                              _entryFilter == 'income' ? 'all' : 'income',
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: _FilterPill(
                        label: 'Receipts',
                        active: _entryFilter == 'receipts',
                        onTap: () => setState(
                          () => _entryFilter =
                              _entryFilter == 'receipts' ? 'all' : 'receipts',
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: _FilterPill(
                        label: 'Pending',
                        active: _entryFilter == 'pending',
                        onTap: () => setState(
                          () => _entryFilter =
                              _entryFilter == 'pending' ? 'all' : 'pending',
                        ),
                      ),
                    ),
                    ...categories.map(
                      (cat) => Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: _FilterPill(
                          label: cat.name.split(' ').first,
                          active: _selectedCategoryId == cat.id,
                          onTap: () => setState(
                            () => _selectedCategoryId =
                                _selectedCategoryId == cat.id ? null : cat.id,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Live filtered summary bar
            if (hasActiveFilter && filteredItems.isNotEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(26, 14, 26, 0),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: 8,
                    children: [
                      Text(
                        '${filteredItems.length} ${filteredItems.length == 1 ? 'entry' : 'entries'}',
                        style: t.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      Text(
                        _entryFilter == 'income'
                            ? '+${widget.controller.displayMoney(filteredIncome)}'
                            : _entryFilter == 'pending'
                                ? '${widget.controller.displayMoney(pendingTotal)} pending'
                                : '${widget.controller.displayMoney(filteredSpent)} spent',
                        style: PaceTheme.tabular(
                          t.bodySmall!.copyWith(
                            color: _entryFilter == 'income' ? c.sage : c.ink,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            const SliverToBoxAdapter(child: SizedBox(height: 18)),

            if (groups.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 80),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.receipt_long_outlined,
                          size: 36,
                          color: c.muted.withValues(alpha: 0.45),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          hasActiveFilter
                              ? 'No matching entries'
                              : 'Nothing logged this month',
                          style: t.bodyMedium?.copyWith(color: c.muted),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  24,
                  0,
                  24,
                  PaceBottomBar.clearanceFor(context) + 18,
                ),
                sliver: SliverList.builder(
                  itemCount: groups.length,
                  itemBuilder: (context, gIdx) {
                    final group = groups[gIdx];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: Row(
                              children: [
                                Text(_dayHeader(group.day), style: t.labelSmall),
                                const Spacer(),
                                Text(
                                  widget.controller
                                      .displayMoney(group.totalSpent),
                                  style: PaceTheme.tabular(t.labelSmall!),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          PaceCard(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Column(
                              children:
                                  List.generate(group.items.length, (idx) {
                                final item = group.items[idx];
                                final cat = widget.controller
                                    .categoryById(item.categoryId);
                                return Column(
                                  children: [
                                    Dismissible(
                                      key: ValueKey(item.id),
                                      direction: DismissDirection.endToStart,
                                      background: Container(
                                        alignment: Alignment.centerRight,
                                        padding:
                                            const EdgeInsets.only(right: 22),
                                        decoration: BoxDecoration(
                                          color: c.dangerMist,
                                          borderRadius:
                                              BorderRadius.circular(18),
                                        ),
                                        child: Icon(
                                          Icons.delete_outline_rounded,
                                          color: c.danger,
                                          size: 20,
                                        ),
                                      ),
                                      onDismissed: (_) {
                                        HapticFeedback.mediumImpact();
                                        final controller = widget.controller;
                                        final profile = controller.activeProfile.id;
                                        controller.deleteTransaction(
                                          item.id,
                                          keepReceipt: true,
                                        );
                                        ScaffoldMessenger.of(context)
                                            .clearSnackBars();
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            content:
                                                Text('Removed "${item.title}"'),
                                            action: SnackBarAction(
                                              label: 'Undo',
                                              onPressed: () {
                                                if (controller.activeProfile.id == profile) {
                                                  controller.restoreTransaction(item);
                                                }
                                              },
                                            ),
                                          ),
                                        ).closed.then((reason) {
                                          if (reason != SnackBarClosedReason.action &&
                                              controller.activeProfile.id == profile) {
                                            controller.removeUnusedReceipt(item.receiptPath);
                                          }
                                        });
                                      },
                                      child: InkWell(
                                        onTap: () => showAddExpenseSheet(
                                          context,
                                          controller: widget.controller,
                                          editing: item,
                                        ),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 18,
                                            vertical: 13,
                                          ),
                                          child: Row(
                                            children: [
                                              PaceCategoryBadge(
                                                category: cat,
                                                size: 34,
                                                iconSize: 17,
                                              ),
                                              const SizedBox(width: 13),
                                              Expanded(
                                                child: Wrap(
                                                  spacing: 6,
                                                  runSpacing: 4,
                                                  crossAxisAlignment: WrapCrossAlignment.center,
                                                  children: [
                                                    Text(
                                                      item.title,
                                                      style: t.bodyLarge?.copyWith(
                                                        fontSize: 14.5,
                                                      ),
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                    ),
                                                    if (item.isReimbursable) ...[
                                                      Container(
                                                        padding:
                                                            const EdgeInsets
                                                                .symmetric(
                                                          horizontal: 6,
                                                          vertical: 2,
                                                        ),
                                                        decoration:
                                                            BoxDecoration(
                                                          color: c.amberMist,
                                                          borderRadius:
                                                              BorderRadius
                                                                  .circular(
                                                                      999),
                                                        ),
                                                        child: Text(
                                                          item.splits.isNotEmpty
                                                              ? 'Split (${item.splits.length + 1})'
                                                              : 'Pending',
                                                          style: TextStyle(
                                                            fontFamily: PaceTheme
                                                                .fontFamily,
                                                            fontSize: 9.5,
                                                            fontWeight:
                                                                FontWeight.w600,
                                                            color: c.amber,
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                    if (item.receiptPath !=
                                                            null &&
                                                        item.receiptPath!
                                                            .isNotEmpty) ...[
                                                      Icon(
                                                        Icons.receipt_outlined,
                                                        size: 13.5,
                                                        color: c.muted
                                                            .withValues(
                                                                alpha: 0.7),
                                                      ),
                                                    ],
                                                  ],
                                                ),
                                              ),
                                              const SizedBox(width: 12),
                                              Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.end,
                                                children: [
                                                  Text(
                                                    item.isIncome
                                                        ? '+${widget.controller.displayMoney(item.amount)}'
                                                        : widget.controller
                                                            .displayMoney(
                                                                item.amount),
                                                    style: PaceTheme.tabular(
                                                      TextStyle(
                                                        fontFamily:
                                                            PaceTheme.fontFamily,
                                                        fontSize: 14.5,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        color: item.isIncome
                                                            ? c.sage
                                                            : c.ink,
                                                      ),
                                                    ),
                                                  ),
                                                  if (item.originalCurrency !=
                                                          null &&
                                                      item.originalAmount !=
                                                          null)
                                                    Text(
                                                      widget.controller
                                                          .displayMoney(
                                                        item.originalAmount!,
                                                        overrideCurrencyCode:
                                                            item.originalCurrency,
                                                      ),
                                                      style: PaceTheme.tabular(
                                                        t.bodySmall!.copyWith(
                                                          fontSize: 10.5,
                                                        ),
                                                      ),
                                                    ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                    if (idx != group.items.length - 1)
                                      Padding(
                                        padding:
                                            const EdgeInsets.only(left: 65),
                                        child: Divider(
                                            height: 1, color: c.divider),
                                      ),
                                  ],
                                );
                              }),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.pace;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 7),
        decoration: BoxDecoration(
          color: active ? c.ink : c.surface,
          borderRadius: BorderRadius.circular(999),
          border: c.isDark && !active
              ? Border.all(color: c.border, width: 0.7)
              : null,
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontFamily: PaceTheme.fontFamily,
              fontSize: 12.5,
              fontWeight: active ? FontWeight.w600 : FontWeight.w500,
              color: active ? c.background : c.muted,
            ),
          ),
        ),
      ),
    );
  }
}
