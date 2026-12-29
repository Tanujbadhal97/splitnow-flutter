import 'dart:math';

import 'package:flutter/material.dart';

import '../calc/split_calc.dart';
import '../i18n/strings.dart';
import '../models/models.dart';
import '../services/platform_intent.dart';
import '../services/splitnow_store.dart';
import '../theme/splitnow_theme.dart';
import 'group_detail_screen.dart';

class GroupsTab extends StatelessWidget {
  final SplitNowStore store;
  const GroupsTab({super.key, required this.store});

  List<GroupMember> _knownFriends() {
    final seen = <String, GroupMember>{};
    for (final g in store.groups) {
      for (final m in g.members) {
        if (m.uid == store.uid) continue;
        final phone = normalizePhone(m.phone);
        final key = phone.length == 10
            ? 'ph:$phone'
            : (m.email.isNotEmpty ? 'em:${m.email.toLowerCase()}' : 'nm:${m.name.toLowerCase()}');
        seen.putIfAbsent(key, () => m);
      }
    }
    return seen.values.toList();
  }

  @override
  Widget build(BuildContext context) {
    final s = S(store.lang);
    return RefreshIndicator(
      color: SplitNowColors.mint,
      backgroundColor: SplitNowColors.surface,
      onRefresh: store.loadAllData,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        children: [
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _openNewGroupSheet(context),
                  icon: const Icon(Icons.add_rounded, size: 19),
                  label: Text(s.newGroup),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                  onPressed: () => _openJoinSheet(context),
                  icon: const Icon(Icons.qr_code_rounded, size: 18),
                  label: Text(s.joinGroup),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (store.errorMessage.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: SplitNowColors.amber.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: SplitNowColors.amber.withValues(alpha: 0.5)),
              ),
              child: Text(
                store.errorMessage,
                style: const TextStyle(color: SplitNowColors.amber, fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (store.groups.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  children: [
                    const SplitNowLogo(size: 54),
                    const SizedBox(height: 14),
                    Text(
                      s.noGroupsTitle,
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      s.noGroupsBody,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: SplitNowColors.muted, fontSize: 13.5),
                    ),
                  ],
                ),
              ),
            )
          else
            for (final group in store.groups) ...[
              _GroupCard(
                group: group,
                store: store,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => GroupDetailScreen(store: store, groupId: group.id),
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
        ],
      ),
    );
  }

  bool _looksLikeSelf(String friendName, String friendPhone) {
    final myPhone = normalizePhone(store.userProfile?.phone ?? '');
    if (myPhone.length == 10 && friendPhone == myPhone) return true;
    final fn = friendName.trim().toLowerCase();
    final myName = store.displayName.trim().toLowerCase();
    if (fn.length >= 3 && myName.length >= 3) {
      return fn == myName || myName.startsWith('$fn ') || fn.startsWith('$myName ');
    }
    return false;
  }

  void _openNewGroupSheet(BuildContext context) {
    final s = S(store.lang);
    final nameCtrl = TextEditingController();
    final friendNameCtrl = TextEditingController();
    final friendPhoneCtrl = TextEditingController();
    final friendEmailCtrl = TextEditingController();
    final known = _knownFriends();
    String theme = 'trip';
    String currency = 'INR';
    final draftFriends = <GroupMember>[];
    String warnText = '';
    bool saving = false;

    void tryAddTypedFriend(StateSetter setModalState) {
      final fn = friendNameCtrl.text.trim();
      if (fn.isEmpty) return;
      final digits = normalizePhone(friendPhoneCtrl.text);
      final em = friendEmailCtrl.text.trim().toLowerCase();
      if (_looksLikeSelf(fn, digits)) {
        setModalState(() {
          warnText = s.selfWarnText(fn);
        });
        return;
      }
      if (friendPhoneCtrl.text.trim().isNotEmpty && digits.length != 10) {
        setModalState(() {
          warnText = s.errBadPhone;
        });
        return;
      }
      final alreadyAdded = draftFriends.any((d) =>
          (digits.length == 10 && d.phone == digits) ||
          (em.isNotEmpty && d.email.toLowerCase() == em) ||
          (digits.isEmpty && em.isEmpty && d.name.toLowerCase() == fn.toLowerCase()));
      if (alreadyAdded) {
        setModalState(() {
          warnText = '';
          friendNameCtrl.clear();
          friendPhoneCtrl.clear();
          friendEmailCtrl.clear();
        });
        return;
      }
      final color = SplitNowColors.chartPalette[
          (draftFriends.length + 1) % SplitNowColors.chartPalette.length];
      final hex = '#${color.toARGB32().toRadixString(16).substring(2).toUpperCase()}';
      setModalState(() {
        warnText = '';
        draftFriends.add(GroupMember(
          id: 'm_${Random().nextInt(999999)}_${DateTime.now().millisecondsSinceEpoch % 10000}',
          name: fn.length > 80 ? fn.substring(0, 80) : fn,
          phone: digits.length == 10 ? digits : '',
          email: em,
          color: hex,
        ));
        friendNameCtrl.clear();
        friendPhoneCtrl.clear();
        friendEmailCtrl.clear();
      });
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            18,
            18,
            18,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(s.newGroup, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                const SizedBox(height: 14),
                TextField(
                  controller: nameCtrl,
                  decoration: InputDecoration(hintText: s.groupName),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: theme,
                        dropdownColor: SplitNowColors.surface2,
                        decoration: InputDecoration(labelText: s.theme),
                        items: ['trip', 'home', 'party', 'food', 'road', 'misc']
                            .map((id) => DropdownMenuItem(value: id, child: Text(s.themeLabel(id))))
                            .toList(),
                        onChanged: (v) => setModalState(() => theme = v ?? 'trip'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: currency,
                        dropdownColor: SplitNowColors.surface2,
                        decoration: InputDecoration(labelText: s.currency),
                        items: kCurrencies.values
                            .map((c) => DropdownMenuItem(value: c.code, child: Text(c.label)))
                            .toList(),
                        onChanged: (v) => setModalState(() => currency = v ?? 'INR'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  s.addFriendOptionalHint,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                    color: SplitNowColors.muted,
                  ),
                ),
                const SizedBox(height: 8),
                if (known.isNotEmpty) ...[
                  Text(
                    s.knownFriendsHint(known.length),
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: SplitNowColors.primaryLight,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: known.map((kf) {
                      final kfPhone = normalizePhone(kf.phone);
                      final matchIdx = draftFriends.indexWhere((d) =>
                          (kfPhone.length == 10 && d.phone == kfPhone) ||
                          (kf.email.isNotEmpty && d.email.toLowerCase() == kf.email.toLowerCase()) ||
                          d.name.toLowerCase() == kf.name.toLowerCase());
                      final added = matchIdx >= 0;
                      return ActionChip(
                        backgroundColor: added
                            ? SplitNowColors.mint.withValues(alpha: 0.2)
                            : SplitNowColors.surface2,
                        label: Text(added ? '✓ ${kf.name}' : '+ ${kf.name}'),
                        onPressed: () {
                          setModalState(() {
                            if (added) {
                              draftFriends.removeAt(matchIdx);
                            } else {
                              draftFriends.add(GroupMember(
                                id: 'm_${Random().nextInt(999999)}_${draftFriends.length}',
                                name: kf.name,
                                phone: kfPhone.length == 10 ? kfPhone : '',
                                email: kf.email,
                                color: kf.color,
                              ));
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 10),
                ],
                TextField(
                  controller: friendNameCtrl,
                  onChanged: (_) {
                    if (warnText.isNotEmpty) setModalState(() => warnText = '');
                  },
                  decoration: InputDecoration(hintText: s.friendName),
                ),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(
                    color: SplitNowColors.bg,
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(color: SplitNowColors.border),
                  ),
                  child: Row(
                    children: [
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 14),
                        child: Text(
                          '+91',
                          style: TextStyle(color: SplitNowColors.muted, fontWeight: FontWeight.w700),
                        ),
                      ),
                      Container(width: 1, height: 22, color: SplitNowColors.border),
                      Expanded(
                        child: TextField(
                          controller: friendPhoneCtrl,
                          keyboardType: TextInputType.phone,
                          maxLength: 10,
                          decoration: InputDecoration(
                            hintText: s.mobileNumber,
                            counterText: '',
                            filled: false,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: friendEmailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(hintText: s.emailOptional),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(44)),
                  onPressed: () => tryAddTypedFriend(setModalState),
                  icon: const Icon(Icons.person_add_alt_1_rounded, size: 17),
                  label: Text(s.addFriend),
                ),
                if (warnText.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: SplitNowColors.amber.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: SplitNowColors.amber.withValues(alpha: 0.45)),
                    ),
                    child: Text(
                      warnText,
                      style: const TextStyle(color: SplitNowColors.amber, fontSize: 12.5, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
                if (draftFriends.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    s.selectedFriends(draftFriends.length),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: SplitNowColors.mint,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: draftFriends
                        .map((f) => Chip(
                              backgroundColor: SplitNowColors.surface2,
                              label: Text(
                                f.phone.isNotEmpty ? '${f.name} · ${f.phone}' : f.name,
                              ),
                              onDeleted: () => setModalState(() => draftFriends.remove(f)),
                            ))
                        .toList(),
                  ),
                ],
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                          if (nameCtrl.text.trim().isEmpty) {
                            setModalState(() => warnText = s.msgNeedGroupName);
                            return;
                          }
                          final pendingName = friendNameCtrl.text.trim();
                          if (pendingName.isNotEmpty) {
                            final pDigits = normalizePhone(friendPhoneCtrl.text);
                            if (friendPhoneCtrl.text.trim().isNotEmpty && pDigits.length != 10) {
                              setModalState(() => warnText = s.errBadPhone);
                              return;
                            }
                            if (!_looksLikeSelf(pendingName, pDigits)) {
                              tryAddTypedFriend(setModalState);
                            }
                          }
                          setModalState(() {
                            saving = true;
                            warnText = '';
                          });
                          try {
                            final res = await store.createGroup(
                              name: nameCtrl.text,
                              theme: theme,
                              currency: currency,
                              extraFriends: List<GroupMember>.from(draftFriends),
                            );
                            if (!ctx.mounted) return;
                            if (res.error != null) {
                              setModalState(() => warnText = res.error!);
                            } else {
                              final newGroupId = res.groupId;
                              Navigator.pop(ctx);
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(s.msgGroupCreated)),
                              );
                              if (newGroupId != null && newGroupId.isNotEmpty) {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => GroupDetailScreen(store: store, groupId: newGroupId),
                                  ),
                                );
                              }
                            }
                          } catch (e) {
                            if (ctx.mounted) {
                              setModalState(() => warnText = friendlyErrorMessage(e, hi: store.isHi));
                            }
                          } finally {
                            if (ctx.mounted) {
                              setModalState(() => saving = false);
                            }
                          }
                        },
                  child: saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
                        )
                      : Text(s.createGroup),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openJoinSheet(BuildContext context) {
    final s = S(store.lang);
    final codeCtrl = TextEditingController();
    bool joining = false;
    String inlineError = '';
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            18,
            18,
            18,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(s.joinGroup, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text(
                s.scanOrPasteHint,
                style: const TextStyle(color: SplitNowColors.muted, fontSize: 12.5),
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: SplitNowColors.mint,
                  foregroundColor: const Color(0xFF06231C),
                ),
                onPressed: joining
                    ? null
                    : () async {
                        try {
                          final scan = await PlatformIntent.scanQr();
                          if (!ctx.mounted) return;
                          if (scan.cancelled) return;
                          if (scan.error != null) {
                            setModalState(() => inlineError = friendlyErrorMessage(scan.error!, hi: store.isHi));
                            return;
                          }
                          final scanned = (scan.value ?? '').trim();
                          final extracted = extractInviteCode(scanned);
                          codeCtrl.text = extracted.isNotEmpty ? extracted : scanned;
                          if (codeCtrl.text.trim().isEmpty) {
                            setModalState(() => inlineError = s.msgNeedInviteCode);
                            return;
                          }
                          setModalState(() {
                            joining = true;
                            inlineError = '';
                          });
                          final err = await store.joinGroupByCode(codeCtrl.text);
                          if (!ctx.mounted) return;
                          if (err != null) {
                            setModalState(() => inlineError = err);
                          } else {
                            Navigator.pop(ctx);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(s.msgJoinedGroup)),
                              );
                            }
                          }
                        } catch (e) {
                          if (ctx.mounted) {
                            setModalState(() => inlineError = friendlyErrorMessage(e, hi: store.isHi));
                          }
                        } finally {
                          if (ctx.mounted) {
                            setModalState(() => joining = false);
                          }
                        }
                      },
                icon: const Icon(Icons.qr_code_scanner_rounded, size: 20),
                label: Text(s.scanQrCode),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: codeCtrl,
                textCapitalization: TextCapitalization.characters,
                onChanged: (_) {
                  if (inlineError.isNotEmpty) setModalState(() => inlineError = '');
                },
                decoration: InputDecoration(hintText: s.enterInviteCode),
              ),
              if (inlineError.isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: SplitNowColors.amber.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: SplitNowColors.amber.withValues(alpha: 0.5)),
                  ),
                  child: Text(
                    inlineError,
                    style: const TextStyle(color: SplitNowColors.amber, fontSize: 12.5, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              ElevatedButton(
                onPressed: joining
                    ? null
                    : () async {
                        if (codeCtrl.text.trim().isEmpty) {
                          setModalState(() => inlineError = s.msgNeedInviteCode);
                          return;
                        }
                        setModalState(() {
                          joining = true;
                          inlineError = '';
                        });
                        try {
                          final err = await store.joinGroupByCode(codeCtrl.text);
                          if (!ctx.mounted) return;
                          if (err != null) {
                            setModalState(() => inlineError = err);
                          } else {
                            Navigator.pop(ctx);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(s.msgJoinedGroup)),
                              );
                            }
                          }
                        } catch (e) {
                          if (ctx.mounted) {
                            setModalState(() => inlineError = friendlyErrorMessage(e, hi: store.isHi));
                          }
                        } finally {
                          if (ctx.mounted) {
                            setModalState(() => joining = false);
                          }
                        }
                      },
                child: joining
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
                      )
                    : Text(s.joinGroup),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GroupCard extends StatelessWidget {
  final GroupModel group;
  final SplitNowStore store;
  final VoidCallback onTap;
  const _GroupCard({required this.group, required this.store, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final s = S(store.lang);
    final st = computeGroupStats(group);
    final hasDup = detectDuplicateMembers(group).isNotEmpty;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              GroupTileIcon(theme: group.theme, size: 52),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            group.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                          ),
                        ),
                        if (hasDup)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: SplitNowColors.amber.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              s.dupBadge,
                              style: const TextStyle(color: SplitNowColors.amber, fontSize: 10.5, fontWeight: FontWeight.w800),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${s.membersCount(group.members.length)} · ${group.inviteCode}',
                      style: const TextStyle(color: SplitNowColors.muted, fontSize: 12),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      st.totalPendingPaise == 0
                          ? '${s.totalSpend}: ${formatMoney(st.totalSpendPaise, group.currency)} · ${s.settledUp}'
                          : '${s.totalSpend}: ${formatMoney(st.totalSpendPaise, group.currency)}',
                      style: TextStyle(
                        color: st.totalPendingPaise == 0 ? SplitNowColors.mint : SplitNowColors.muted,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    formatMoney(st.totalPendingPaise, group.currency),
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                      color: st.totalPendingPaise == 0 ? SplitNowColors.mint : SplitNowColors.amber,
                    ),
                  ),
                  const SizedBox(height: 2),
                  const Icon(Icons.chevron_right_rounded, color: SplitNowColors.muted, size: 18),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
