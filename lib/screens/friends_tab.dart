import 'package:flutter/material.dart';

import '../calc/split_calc.dart';
import '../i18n/strings.dart';
import '../services/platform_intent.dart';
import '../services/splitnow_store.dart';
import '../theme/splitnow_theme.dart';
import 'add_friend_sheet.dart';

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
        final key = phone.length == 10
            ? 'ph:$phone'
            : (m.email.isNotEmpty ? 'em:${m.email.toLowerCase()}' : 'nm:${m.name.toLowerCase()}');
        final row = agg.putIfAbsent(
          key,
          () => _FriendAgg(name: m.name, phone: phone, email: m.email, color: m.color),
        );
        row.groupCount += 1;
        row.groupNames.add(g.name);
        row.lastInviteCode = g.inviteCode;
        row.lastGroupName = g.name;
        row.netByCurrency[g.currency] =
            (row.netByCurrency[g.currency] ?? 0) + (st.byMember[m.id]?.netPaise ?? 0);
      }
    }

    final rows = agg.values.toList()..sort((a, b) => a.name.compareTo(b.name));
    if (rows.isEmpty) {
      return RefreshIndicator(
        color: SplitNowColors.mint,
        backgroundColor: SplitNowColors.surface,
        onRefresh: store.loadAllData,
        child: ListView(
          children: [
            const SizedBox(height: 120),
            Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const Icon(Icons.people_outline_rounded, size: 44, color: SplitNowColors.muted),
                    const SizedBox(height: 10),
                    Text(
                      s.noFriends,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: SplitNowColors.muted, fontSize: 14.5),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: SplitNowColors.mint,
                        foregroundColor: const Color(0xFF06231C),
                        minimumSize: const Size(180, 44),
                      ),
                      onPressed: () => openSplitNowAddFriendSheet(context, store: store),
                      icon: const Icon(Icons.person_add_alt_1_rounded, size: 19),
                      label: Text(s.addFriend, style: const TextStyle(fontWeight: FontWeight.w800)),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      color: SplitNowColors.mint,
      backgroundColor: SplitNowColors.surface,
      onRefresh: store.loadAllData,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        itemCount: rows.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (_, idx) {
          final f = rows[idx];
          final subtitleParts = <String>[
            if (f.phone.length == 10) formatPhone(f.phone),
            if (f.email.isNotEmpty) f.email,
            s.groupsCount(f.groupCount),
          ];
          final primaryEntry = f.netByCurrency.entries.first;
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  MemberAvatar(name: f.name, colorHex: f.color),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          f.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitleParts.join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: SplitNowColors.muted, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        primaryEntry.value == 0
                            ? s.settledUp
                            : formatMoney(primaryEntry.value, primaryEntry.key),
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                          color: primaryEntry.value >= 0
                              ? SplitNowColors.mint
                              : SplitNowColors.amber,
                        ),
                      ),
                      const SizedBox(height: 4),
                      InkWell(
                        onTap: () {
                          final msg =
                              'Hi ${f.name}, join "${f.lastGroupName}" on SplitNow! Code: ${f.lastInviteCode} https://splitnow.cloud.run/?join=${f.lastInviteCode}';
                          final url = f.phone.length == 10
                              ? 'https://wa.me/91${f.phone}?text=${Uri.encodeQueryComponent(msg)}'
                              : 'https://wa.me/?text=${Uri.encodeQueryComponent(msg)}';
                          PlatformIntent.openUrl(url);
                        },
                        child: Text(
                          s.whatsapp,
                          style: const TextStyle(
                            color: SplitNowColors.mint,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _FriendAgg {
  final String name;
  final String phone;
  final String email;
  final String color;
  int groupCount = 0;
  String lastInviteCode = '';
  String lastGroupName = '';
  final List<String> groupNames = [];
  final Map<String, int> netByCurrency = {};
  _FriendAgg({required this.name, required this.phone, required this.email, required this.color});
}
