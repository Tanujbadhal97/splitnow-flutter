import 'package:flutter/material.dart';

import '../calc/split_calc.dart';
import '../i18n/strings.dart';
import '../services/splitnow_store.dart';
import '../theme/splitnow_theme.dart';

class FriendsTab extends StatelessWidget {
  final SplitNowStore store;
  const FriendsTab({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    final s = S(store.lang);
    final agg = <String, _FriendAgg>{};

    for (final g in store.groups) {
      final st = computeGroupStats(g);
      for (final m in g.members) {
        if (m.uid == store.uid) continue;
        final phone = normalizePhone(m.phone);
        final key = phone.length == 10 ? 'ph:$phone' : 'nm:${m.name.toLowerCase()}';
        final row = agg.putIfAbsent(
          key,
          () => _FriendAgg(name: m.name, phone: phone, color: m.color),
        );
        row.groupCount += 1;
        row.netByCurrency[g.currency] =
            (row.netByCurrency[g.currency] ?? 0) + (st.byMember[m.id]?.netPaise ?? 0);
      }
    }

    final rows = agg.values.toList()..sort((a, b) => a.name.compareTo(b.name));
    if (rows.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(s.noFriends, style: const TextStyle(color: SplitNowColors.muted)),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      itemCount: rows.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, idx) {
        final f = rows[idx];
        final subtitleParts = <String>[
          if (f.phone.length == 10) formatPhone(f.phone),
          '${f.groupCount} ${f.groupCount == 1 ? 'group' : 'groups'}',
        ];
        final primaryEntry = f.netByCurrency.entries.first;
        return Card(
          child: ListTile(
            leading: MemberAvatar(name: f.name, colorHex: f.color),
            title: Text(f.name, style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text(
              subtitleParts.join(' · '),
              style: const TextStyle(color: SplitNowColors.muted, fontSize: 12.5),
            ),
            trailing: Text(
              formatMoney(primaryEntry.value, primaryEntry.key),
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: primaryEntry.value == 0
                    ? SplitNowColors.mint
                    : (primaryEntry.value > 0 ? SplitNowColors.mint : SplitNowColors.amber),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _FriendAgg {
  final String name;
  final String phone;
  final String color;
  int groupCount = 0;
  final Map<String, int> netByCurrency = {};
  _FriendAgg({required this.name, required this.phone, required this.color});
}
