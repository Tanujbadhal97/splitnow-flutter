import 'package:flutter/material.dart';

import '../calc/split_calc.dart';
import '../i18n/strings.dart';
import '../models/models.dart';
import '../services/splitnow_store.dart';
import '../theme/splitnow_theme.dart';
import 'expense_sheet.dart';

class ActivityTab extends StatefulWidget {
  final SplitNowStore store;
  const ActivityTab({super.key, required this.store});

  @override
  State<ActivityTab> createState() => _ActivityTabState();
}

class _ActivityTabState extends State<ActivityTab> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  String _category = 'all';
  String _groupFilter = 'all';
  int _modeTab = 0; // 0 = All activity, 1 = Settlements only

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = S(widget.store.lang);
    final groups = widget.store.groups;
    final effectiveGroup = (_groupFilter != 'all' && groups.any((g) => g.id == _groupFilter))
        ? _groupFilter
        : 'all';
    final hasActiveFilters =
        _query.isNotEmpty || _category != 'all' || effectiveGroup != 'all' || _modeTab != 0;

    final entries = <_ActEntry>[];
    for (final g in groups) {
      if (effectiveGroup != 'all' && g.id != effectiveGroup) continue;
      if (_modeTab == 0) {
        for (final e in g.expenses) {
          if (_category != 'all' && e.category != _category) continue;
          final payerNames = e.payers.map((p) => g.memberById(p.memberId).name).join(', ');
          if (_query.isNotEmpty &&
              !e.title.toLowerCase().contains(_query) &&
              !g.name.toLowerCase().contains(_query) &&
              !payerNames.toLowerCase().contains(_query)) {
            continue;
          }
          entries.add(_ActEntry.expense(g, e));
        }
      }
      if (_category == 'all' || _modeTab == 1) {
        for (final st in g.settlements) {
          final label = '${g.memberById(st.fromId).name} → ${g.memberById(st.toId).name}';
          if (_query.isNotEmpty &&
              !label.toLowerCase().contains(_query) &&
              !g.name.toLowerCase().contains(_query)) {
            continue;
          }
          entries.add(_ActEntry.settlement(g, st, label));
        }
      }
    }
    entries.sort((a, b) {
      final cmp = b.date.compareTo(a.date);
      if (cmp != 0) return cmp;
      return (b.sortTime ?? DateTime(2000)).compareTo(a.sortTime ?? DateTime(2000));
    });

    return RefreshIndicator(
      color: SplitNowColors.mint,
      backgroundColor: SplitNowColors.surface,
      onRefresh: widget.store.loadAllData,
      child: Column(
        children: [
          if (widget.store.errorMessage.isNotEmpty)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: SplitNowColors.amber.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: SplitNowColors.amber.withValues(alpha: 0.5)),
              ),
              child: Text(
                widget.store.errorMessage,
                style: const TextStyle(color: SplitNowColors.amber, fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
              decoration: InputDecoration(
                hintText: s.search,
                prefixIcon: const Icon(Icons.search_rounded, size: 20, color: SplitNowColors.muted),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        tooltip: s.clearFilters,
                        icon: const Icon(Icons.close_rounded, size: 18, color: SplitNowColors.muted),
                        onPressed: () => setState(() {
                          _searchCtrl.clear();
                          _query = '';
                        }),
                      )
                    : null,
              ),
            ),
          ),
          // Clean 2-tab pill switcher (max 2 tabs)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: SplitNowColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: SplitNowColors.border),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _ActTabPill(
                      label: s.tabAllActivity,
                      active: _modeTab == 0,
                      onTap: () => setState(() => _modeTab = 0),
                    ),
                  ),
                  Expanded(
                    child: _ActTabPill(
                      label: s.tabSettlements,
                      active: _modeTab == 1,
                      onTap: () => setState(() {
                        _modeTab = 1;
                        _category = 'all';
                      }),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          // Compact side-by-side Group & Category dropdowns
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    key: const Key('activity_group_dropdown'),
                    initialValue: effectiveGroup,
                    isExpanded: true,
                    dropdownColor: SplitNowColors.surface2,
                    decoration: InputDecoration(
                      labelText: s.filterGroup,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                    items: [
                      DropdownMenuItem(
                        value: 'all',
                        child: Text(s.allGroupsLabel, overflow: TextOverflow.ellipsis),
                      ),
                      for (final g in groups)
                        DropdownMenuItem(
                          value: g.id,
                          child: Text(g.name, overflow: TextOverflow.ellipsis),
                        ),
                    ],
                    onChanged: (v) => setState(() => _groupFilter = v ?? 'all'),
                  ),
                ),
                if (_modeTab == 0) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      key: const Key('activity_category_dropdown'),
                      initialValue: _category,
                      isExpanded: true,
                      dropdownColor: SplitNowColors.surface2,
                      decoration: InputDecoration(
                        labelText: s.filterCategory,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                      items: [
                        DropdownMenuItem(
                          value: 'all',
                          child: Text(s.allCategoriesLabel, overflow: TextOverflow.ellipsis),
                        ),
                        for (final c in kCategories)
                          DropdownMenuItem(
                            value: c.id,
                            child: Text(
                              '${c.icon} ${widget.store.lang == 'hi' ? c.hi : c.en}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (v) => setState(() => _category = v ?? 'all'),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 6, 12, 4),
            child: Row(
              children: [
                Text(
                  s.activityResults(entries.length),
                  style: const TextStyle(color: SplitNowColors.muted, fontSize: 11.5, fontWeight: FontWeight.w600),
                ),
                const Spacer(),
                if (hasActiveFilters)
                  TextButton(
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: () => setState(() {
                      _searchCtrl.clear();
                      _query = '';
                      _category = 'all';
                      _groupFilter = 'all';
                      _modeTab = 0;
                    }),
                    child: Text(
                      s.clearFilters,
                      style: const TextStyle(fontSize: 12, color: SplitNowColors.mint, fontWeight: FontWeight.w700),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: entries.isEmpty
                ? ListView(
                    children: [
                      const SizedBox(height: 80),
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Column(
                            children: [
                              const Icon(Icons.receipt_long_outlined, size: 42, color: SplitNowColors.muted),
                              const SizedBox(height: 10),
                              Text(s.noActivity, style: const TextStyle(color: SplitNowColors.muted, fontSize: 14.5)),
                              if (groups.isNotEmpty) ...[
                                const SizedBox(height: 14),
                                ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(minimumSize: const Size(180, 44)),
                                  onPressed: () => openSplitNowExpenseSheet(
                                    context,
                                    store: widget.store,
                                  ),
                                  icon: const Icon(Icons.add_rounded),
                                  label: Text(s.addExpense),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                    itemCount: entries.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, idx) {
                      final item = entries[idx];
                      final exp = item.expense;
                      final st = item.settlement;
                      final payerLabel = exp != null
                          ? (exp.payers.length > 1
                              ? s.payersCount(exp.payers.length)
                              : s.paidByText(
                                  exp.payers.isNotEmpty
                                      ? item.group.memberById(exp.payers.first.memberId).name
                                      : 'Member',
                                ))
                          : '';
                      final subtitle = exp != null
                          ? '${item.group.name} · $payerLabel · ${item.date}'
                          : '${item.group.name} · ${s.settlementLabel} · ${item.date}';
                      return Card(
                        child: ListTile(
                          onTap: () {
                            if (exp != null) {
                              openSplitNowExpenseSheet(
                                context,
                                store: widget.store,
                                initialGroup: item.group,
                                existing: exp,
                              );
                            } else if (st != null) {
                              _confirmUndo(context, item.group, st, s);
                            }
                          },
                          leading: CircleAvatar(
                            backgroundColor: item.isSettlement
                                ? SplitNowColors.mint.withValues(alpha: 0.18)
                                : SplitNowColors.primary.withValues(alpha: 0.18),
                            child: Text(item.icon),
                          ),
                          title: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  item.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontWeight: FontWeight.w700),
                                ),
                              ),
                              if (exp != null && exp.version > 1)
                                Container(
                                  margin: const EdgeInsets.only(left: 6),
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                  decoration: BoxDecoration(
                                    color: SplitNowColors.surface2,
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                  child: Text(
                                    'v${exp.version}',
                                    style: const TextStyle(fontSize: 10, color: SplitNowColors.muted),
                                  ),
                                ),
                            ],
                          ),
                          subtitle: Text(
                            subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: SplitNowColors.muted, fontSize: 11.5),
                          ),
                          trailing: Text(
                            formatMoney(item.amountPaise, item.group.currency),
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: item.isSettlement ? SplitNowColors.mint : SplitNowColors.text,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  void _confirmUndo(BuildContext context, GroupModel g, SettlementItem st, S s) {
    showDialog<void>(
      context: context,
      builder: (dCtx) => AlertDialog(
        backgroundColor: SplitNowColors.surface,
        title: Text('${s.undo}?'),
        content: Text(
          s.confirmUndoBody(
            formatMoney(st.amountPaise, g.currency),
            g.memberById(st.fromId).name,
            g.memberById(st.toId).name,
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dCtx), child: Text(s.cancel)),
          ElevatedButton(
            style: ElevatedButton.styleFrom(minimumSize: const Size(90, 40)),
            onPressed: () async {
              Navigator.pop(dCtx);
              final err = await widget.store.undoSettlement(g, st.id);
              if (err != null && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
              }
            },
            child: Text(s.undo),
          ),
        ],
      ),
    );
  }
}

class _ActEntry {
  final GroupModel group;
  final ExpenseItem? expense;
  final SettlementItem? settlement;
  final String title;
  final String date;
  final DateTime? sortTime;
  final int amountPaise;
  final String icon;
  final bool isSettlement;

  _ActEntry._({
    required this.group,
    this.expense,
    this.settlement,
    required this.title,
    required this.date,
    this.sortTime,
    required this.amountPaise,
    required this.icon,
    required this.isSettlement,
  });

  factory _ActEntry.expense(GroupModel g, ExpenseItem e) => _ActEntry._(
        group: g,
        expense: e,
        title: e.title,
        date: e.date,
        sortTime: e.updatedAt ?? e.createdAt,
        amountPaise: e.amountPaise,
        icon: categoryById(e.category).icon,
        isSettlement: false,
      );

  factory _ActEntry.settlement(GroupModel g, SettlementItem s, String label) => _ActEntry._(
        group: g,
        settlement: s,
        title: label,
        date: s.date,
        sortTime: s.createdAt,
        amountPaise: s.amountPaise,
        icon: '💸',
        isSettlement: true,
      );
}

class _ActTabPill extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;
  const _ActTabPill({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: active ? SplitNowColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: active ? Colors.white : SplitNowColors.muted,
          ),
        ),
      ),
    );
  }
}
