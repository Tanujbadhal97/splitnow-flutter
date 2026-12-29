import 'package:flutter/material.dart';

import '../calc/split_calc.dart';
import '../i18n/strings.dart';
import '../models/models.dart';
import '../services/splitnow_store.dart';
import '../theme/splitnow_theme.dart';
import 'group_detail_screen.dart';

class ActivityTab extends StatefulWidget {
  final SplitNowStore store;
  const ActivityTab({super.key, required this.store});

  @override
  State<ActivityTab> createState() => _ActivityTabState();
}

class _ActivityTabState extends State<ActivityTab> {
  String _query = '';
  String _category = 'all';
  String _groupFilter = 'all';

  @override
  Widget build(BuildContext context) {
    final s = S(widget.store.lang);
    final entries = <_ActEntry>[];
    for (final g in widget.store.groups) {
      if (_groupFilter != 'all' && g.id != _groupFilter) continue;
      for (final e in g.expenses) {
        if (_category != 'all' && e.category != _category) continue;
        if (_query.isNotEmpty &&
            !e.title.toLowerCase().contains(_query) &&
            !g.name.toLowerCase().contains(_query)) {
          continue;
        }
        entries.add(_ActEntry.expense(g, e));
      }
      if (_category == 'all') {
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
    entries.sort((a, b) => b.date.compareTo(a.date));

    return RefreshIndicator(
      color: SplitNowColors.mint,
      backgroundColor: SplitNowColors.surface,
      onRefresh: widget.store.loadAllData,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
              decoration: InputDecoration(
                hintText: s.search,
                prefixIcon: const Icon(Icons.search_rounded, size: 20, color: SplitNowColors.muted),
              ),
            ),
          ),
          if (widget.store.groups.length > 1)
            SizedBox(
              height: 36,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: const Text('All groups'),
                      selected: _groupFilter == 'all',
                      onSelected: (_) => setState(() => _groupFilter = 'all'),
                    ),
                  ),
                  for (final g in widget.store.groups)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text(g.name),
                        selected: _groupFilter == g.id,
                        onSelected: (_) => setState(() => _groupFilter = g.id),
                      ),
                    ),
                ],
              ),
            ),
          const SizedBox(height: 6),
          SizedBox(
            height: 38,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: const Text('All'),
                    selected: _category == 'all',
                    onSelected: (_) => setState(() => _category = 'all'),
                  ),
                ),
                for (final c in kCategories)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text('${c.icon} ${widget.store.lang == 'hi' ? c.hi : c.en}'),
                      selected: _category == c.id,
                      onSelected: (_) => setState(() => _category = c.id),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: entries.isEmpty
                ? ListView(
                    children: [
                      const SizedBox(height: 120),
                      Center(
                        child: Text(s.noActivity, style: const TextStyle(color: SplitNowColors.muted)),
                      ),
                    ],
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                    itemCount: entries.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, idx) {
                      final item = entries[idx];
                      return Card(
                        child: ListTile(
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  GroupDetailScreen(store: widget.store, groupId: item.group.id),
                            ),
                          ),
                          leading: CircleAvatar(
                            backgroundColor: item.isSettlement
                                ? SplitNowColors.mint.withValues(alpha: 0.18)
                                : SplitNowColors.primary.withValues(alpha: 0.18),
                            child: Text(item.icon),
                          ),
                          title: Text(
                            item.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            '${item.group.name} · ${item.date}',
                            style: const TextStyle(color: SplitNowColors.muted, fontSize: 12),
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
}

class _ActEntry {
  final GroupModel group;
  final String title;
  final String date;
  final int amountPaise;
  final String icon;
  final bool isSettlement;

  _ActEntry._({
    required this.group,
    required this.title,
    required this.date,
    required this.amountPaise,
    required this.icon,
    required this.isSettlement,
  });

  factory _ActEntry.expense(GroupModel g, ExpenseItem e) => _ActEntry._(
        group: g,
        title: e.title,
        date: e.date,
        amountPaise: e.amountPaise,
        icon: categoryById(e.category).icon,
        isSettlement: false,
      );

  factory _ActEntry.settlement(GroupModel g, SettlementItem s, String label) => _ActEntry._(
        group: g,
        title: label,
        date: s.date,
        amountPaise: s.amountPaise,
        icon: '💸',
        isSettlement: true,
      );
}
