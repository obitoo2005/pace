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
  });

  final PaceController controller;
  final String? initialCategoryId;

  @override
  State<LogScreen> createState() => _LogScreenState();
}

class _LogScreenState extends State<LogScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String? _selectedCategoryId;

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
    final c = context.pace;
    final t = Theme.of(context).textTheme;
    final groups = widget.controller.groupedLog(
      query: _searchCtrl.text,
      categoryId: _selectedCategoryId,
    );
    final categories = widget.controller.categories;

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
                        Text('Log', style: t.headlineMedium),
                        const Spacer(),
                        PacePeriodSwitcher(
                          label: DateFormat('MMM')
                              .format(widget.controller.selectedMonth),
                          onPrev: () => widget.controller.shiftMonth(-1),
                          onNext: () => widget.controller.shiftMonth(1),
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
                      active: _selectedCategoryId == null,
                      onTap: () => setState(() => _selectedCategoryId = null),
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

            const SliverToBoxAdapter(child: SizedBox(height: 22)),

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
                          _searchCtrl.text.isNotEmpty ||
                                  _selectedCategoryId != null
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
                                      .formatMoney(group.totalSpent),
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
                                        widget.controller
                                            .deleteTransaction(item.id);
                                        ScaffoldMessenger.of(context)
                                            .clearSnackBars();
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            content:
                                                Text('Removed "${item.title}"'),
                                            action: SnackBarAction(
                                              label: 'Undo',
                                              onPressed: () => widget.controller
                                                  .restoreTransaction(item),
                                            ),
                                          ),
                                        );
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
                                                child: Row(
                                                  children: [
                                                    Flexible(
                                                      child: Text(
                                                        item.title,
                                                        style: t.bodyLarge
                                                            ?.copyWith(
                                                          fontSize: 14.5,
                                                        ),
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                      ),
                                                    ),
                                                    if (item.receiptPath !=
                                                            null &&
                                                        item.receiptPath!
                                                            .isNotEmpty) ...[
                                                      const SizedBox(width: 6),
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
                                              Text(
                                                item.isIncome
                                                    ? '+${widget.controller.formatMoney(item.amount)}'
                                                    : widget.controller
                                                        .formatMoney(
                                                            item.amount),
                                                style: PaceTheme.tabular(
                                                  TextStyle(
                                                    fontFamily:
                                                        PaceTheme.fontFamily,
                                                    fontSize: 14.5,
                                                    fontWeight: FontWeight.w600,
                                                    color: item.isIncome
                                                        ? c.sage
                                                        : c.ink,
                                                  ),
                                                ),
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
