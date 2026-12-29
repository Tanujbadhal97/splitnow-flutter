import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../calc/qr_encoder.dart';
import '../calc/split_calc.dart';
import '../i18n/strings.dart';
import '../models/models.dart';
import '../services/platform_intent.dart';
import '../services/splitnow_store.dart';
import '../theme/splitnow_theme.dart';
import 'expense_sheet.dart';

class GroupDetailScreen extends StatelessWidget {
  final SplitNowStore store;
  final String groupId;
  const GroupDetailScreen({super.key, required this.store, required this.groupId});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final s = S(store.lang);
        GroupModel? group;
        for (final g in store.groups) {
          if (g.id == groupId) {
            group = g;
            break;
          }
        }
        if (group == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('SplitNow')),
            body: Center(child: Text(s.groupNotFound)),
          );
        }
        final g = group;
        final stats = computeGroupStats(g);
        final dups = detectDuplicateMembers(g);
        final isOwner = g.ownerId == store.uid;
        GroupMember? myMember;
        for (final m in g.members) {
          if (m.uid == store.uid) {
            myMember = m;
            break;
          }
        }
        final inviteUrl = 'https://splitnow.cloud.run/?join=${g.inviteCode}';
        final isExpired = g.inviteExpiresAt != null && g.inviteExpiresAt!.isBefore(DateTime.now());

        return Scaffold(
          appBar: AppBar(
            title: Text(g.name, overflow: TextOverflow.ellipsis),
            actions: [
              IconButton(
                tooltip: s.shareSummary,
                icon: const Icon(Icons.share_rounded, size: 20),
                onPressed: () => _shareGroupSummary(g, stats),
              ),
              IconButton(
                tooltip: s.exportCsv,
                icon: const Icon(Icons.download_rounded, size: 21),
                onPressed: () => _exportCsv(g),
              ),
              if (isOwner)
                IconButton(
                  tooltip: s.deleteGroup,
                  icon: const Icon(Icons.delete_outline_rounded, color: SplitNowColors.danger),
                  onPressed: () => _confirmDeleteGroup(context, g),
                ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            backgroundColor: SplitNowColors.primary,
            foregroundColor: Colors.white,
            onPressed: () => openSplitNowExpenseSheet(context, store: store, initialGroup: g),
            icon: const Icon(Icons.add_rounded),
            label: Text(s.addExpense, style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
          body: RefreshIndicator(
            color: SplitNowColors.mint,
            backgroundColor: SplitNowColors.surface,
            onRefresh: store.loadAllData,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 130),
              children: [
                if (dups.isNotEmpty) ...[
                  _DuplicateBanner(
                    pair: dups.first,
                    s: s,
                    onMerge: () => _confirmMergeMembers(
                      context,
                      g,
                      dups.first.source,
                      dups.first.target,
                      successMsg: s.msgMerged,
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                // Summary metrics
                Row(
                  children: [
                    Expanded(
                      child: _MetricCard(
                        label: s.totalSpend,
                        value: formatMoney(stats.totalSpendPaise, g.currency),
                        color: SplitNowColors.text,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _MetricCard(
                        label: s.pendingBalance,
                        value: formatMoney(stats.totalPendingPaise, g.currency),
                        color: stats.totalPendingPaise == 0
                            ? SplitNowColors.mint
                            : SplitNowColors.amber,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _MetricCard(
                        label: s.avgPerPerson,
                        value: formatMoney(stats.avgPaise, g.currency),
                        color: SplitNowColors.primaryLight,
                      ),
                    ),
                  ],
                ),
                if (stats.totalSpendPaise > 0) ...[
                  const SizedBox(height: 12),
                  _CategoryBreakdownCard(stats: stats, currency: g.currency, lang: store.lang),
                ],
                const SizedBox(height: 14),
                // Invite & scannable QR card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            QrCodeWidget(data: inviteUrl, size: 112),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(s.inviteCode,
                                          style: const TextStyle(color: SplitNowColors.muted, fontSize: 12)),
                                      const SizedBox(width: 6),
                                      if (g.inviteRevoked)
                                        Text(s.revokedBadge,
                                            style: const TextStyle(color: SplitNowColors.danger, fontSize: 10.5, fontWeight: FontWeight.w800))
                                      else if (isExpired)
                                        Text(s.expiredBadge,
                                            style: const TextStyle(color: SplitNowColors.amber, fontSize: 10.5, fontWeight: FontWeight.w800)),
                                    ],
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    g.inviteCode,
                                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: 1),
                                  ),
                                  if (g.inviteExpiresAt != null && !g.inviteRevoked) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      s.validTill(g.inviteExpiresAt!.toLocal().toIso8601String().substring(0, 10)),
                                      style: const TextStyle(color: SplitNowColors.muted, fontSize: 11),
                                    ),
                                  ],
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    children: [
                                      _MiniBtn(
                                        icon: Icons.copy_rounded,
                                        label: s.copy,
                                        onTap: () {
                                          Clipboard.setData(ClipboardData(text: g.inviteCode));
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(content: Text(s.msgInviteCopied)),
                                          );
                                        },
                                      ),
                                      _MiniBtn(
                                        icon: Icons.share_rounded,
                                        label: s.whatsapp,
                                        color: SplitNowColors.mint,
                                        onTap: () {
                                          final msg =
                                              'Join "${g.name}" on SplitNow!\nInvite code: ${g.inviteCode}\n$inviteUrl';
                                          PlatformIntent.openUrl(
                                            'https://wa.me/?text=${Uri.encodeQueryComponent(msg)}',
                                          );
                                        },
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        if (isOwner) ...[
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () async {
                                    String? err;
                                    try {
                                      err = await store.rotateInvite(g.id, action: 'rotate');
                                    } catch (e) {
                                      err = friendlyErrorMessage(e, hi: store.isHi);
                                    }
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(content: Text(err ?? s.msgCodeRotated)),
                                      );
                                    }
                                  },
                                  child: Text(s.rotateInvite),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () => _confirmRevokeInvite(context, g),
                                  child: Text(s.revokeInvite),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                // Who owes whom
                Text(s.whoOwesWhom, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                if (stats.transfers.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        s.settledUp,
                        style: const TextStyle(color: SplitNowColors.mint, fontWeight: FontWeight.w700),
                      ),
                    ),
                  )
                else
                  for (final tr in stats.transfers) ...[
                    _TransferCard(
                      group: g,
                      transfer: tr,
                      s: s,
                      onSettle: () => _openSettleDialog(context, g, tr),
                      onUpi: () => _openUpi(context, g, tr),
                      onRemind: () => _remindWhatsApp(g, tr),
                    ),
                    const SizedBox(height: 8),
                  ],
                const SizedBox(height: 16),
                // Member Balances with Merge / Remove controls
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        s.memberBalances,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => _openAddFriendSheet(context, g),
                      icon: const Icon(Icons.person_add_alt_1_rounded, size: 17),
                      label: Text(s.addFriend),
                    ),
                  ],
                ),
                for (final m in g.members) ...[
                  Builder(builder: (_) {
                    final ms = stats.byMember[m.id];
                    final net = ms?.netPaise ?? 0;
                    final paid = ms?.paidPaise ?? 0;
                    final share = ms?.sharePaise ?? 0;
                    final isUsed = g.expenses.any((e) =>
                            e.payers.any((p) => p.memberId == m.id) ||
                            e.splits.any((sp) => sp.memberId == m.id)) ||
                        g.settlements.any((st) => st.fromId == m.id || st.toId == m.id);
                    final canRemove = isOwner && m.uid.isEmpty && !isUsed;
                    final canMergeOwner = isOwner && m.uid.isEmpty && g.members.length > 1;
                    final canSelfMerge = !isOwner &&
                        m.uid.isEmpty &&
                        myMember != null &&
                        ((normalizePhone(m.phone).length == 10 &&
                                normalizePhone(m.phone) == normalizePhone(myMember.phone)) ||
                            (m.name.trim().length >= 3 &&
                                (myMember.name.toLowerCase().startsWith('${m.name.trim().toLowerCase()} ') ||
                                    myMember.name.toLowerCase() == m.name.trim().toLowerCase())));
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                MemberAvatar(name: m.name, colorHex: m.color),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        m.uid == store.uid ? '${m.name} (${s.youLabel})' : m.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontWeight: FontWeight.w700),
                                      ),
                                      if (m.phone.isNotEmpty || m.email.isNotEmpty)
                                        Text(
                                          [
                                            if (m.phone.isNotEmpty) formatPhone(m.phone),
                                            if (m.email.isNotEmpty) m.email,
                                          ].join(' · '),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(color: SplitNowColors.muted, fontSize: 11.5),
                                        ),
                                      Text(
                                        s.paidShareLine(
                                          formatMoney(paid, g.currency),
                                          formatMoney(share, g.currency),
                                        ),
                                        style: const TextStyle(color: SplitNowColors.muted, fontSize: 11),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  net == 0 ? s.settledUp : formatMoney(net, g.currency),
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13.5,
                                    color: net >= 0 ? SplitNowColors.mint : SplitNowColors.amber,
                                  ),
                                ),
                              ],
                            ),
                            if (canMergeOwner || canSelfMerge || canRemove) ...[
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  if (canSelfMerge)
                                    Builder(builder: (_) {
                                      final self = myMember!;
                                      return OutlinedButton(
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: SplitNowColors.amber,
                                          side: const BorderSide(color: SplitNowColors.amber),
                                          minimumSize: const Size(0, 32),
                                        ),
                                        onPressed: () => _confirmMergeMembers(
                                          context,
                                          g,
                                          m,
                                          self,
                                          successMsg: s.msgMergedSelf,
                                        ),
                                        child: Text(s.thisIsMeMerge(self.name)),
                                      );
                                    }),
                                  if (canMergeOwner)
                                    OutlinedButton(
                                      style: OutlinedButton.styleFrom(minimumSize: const Size(0, 32)),
                                      onPressed: () => _openMergePicker(context, g, m),
                                      child: Text(s.mergeInto),
                                    ),
                                  if (canRemove)
                                    OutlinedButton(
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: SplitNowColors.danger,
                                        minimumSize: const Size(0, 32),
                                      ),
                                      onPressed: () => _confirmRemoveMember(context, g, m),
                                      child: Text(s.remove),
                                    ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 8),
                ],
                const SizedBox(height: 16),
                // Activity feed
                Text(s.navActivity, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                if (g.expenses.isEmpty && g.settlements.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(s.noActivity, style: const TextStyle(color: SplitNowColors.muted)),
                    ),
                  ),
                for (final exp in g.expenses) ...[
                  Card(
                    child: ListTile(
                      onTap: () => openSplitNowExpenseSheet(
                        context,
                        store: store,
                        initialGroup: g,
                        existing: exp,
                      ),
                      leading: CircleAvatar(
                        backgroundColor: SplitNowColors.primary.withValues(alpha: 0.2),
                        child: Text(categoryById(exp.category).icon),
                      ),
                      title: Text(exp.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text(
                        '${exp.payers.length > 1 ? s.payersCount(exp.payers.length) : s.paidByText(exp.payers.isNotEmpty ? g.memberById(exp.payers.first.memberId).name : 'Member')} · ${exp.date} · v${exp.version}',
                        style: const TextStyle(color: SplitNowColors.muted, fontSize: 12),
                      ),
                      trailing: Text(
                        formatMoney(exp.amountPaise, g.currency),
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                for (final st in g.settlements) ...[
                  Card(
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: SplitNowColors.mint.withValues(alpha: 0.2),
                        child: const Text('💸'),
                      ),
                      title: Text(
                        '${g.memberById(st.fromId).name} → ${g.memberById(st.toId).name}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        [st.date, if (st.note.isNotEmpty) st.note].join(' · '),
                        style: const TextStyle(color: SplitNowColors.muted, fontSize: 12),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            formatMoney(st.amountPaise, g.currency),
                            style: const TextStyle(fontWeight: FontWeight.w800, color: SplitNowColors.mint),
                          ),
                          IconButton(
                            tooltip: s.undo,
                            icon: const Icon(Icons.undo_rounded, size: 18, color: SplitNowColors.muted),
                            onPressed: () => _confirmUndoSettlement(context, g, st),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  void _shareGroupSummary(GroupModel g, GroupStats st) {
    final lines = [
      '${g.name} — SplitNow',
      'Total spend: ${formatMoney(st.totalSpendPaise, g.currency)}',
      'Outstanding: ${formatMoney(st.totalPendingPaise, g.currency)}',
      '',
      if (st.transfers.isEmpty) '✅ All settled up!'
      else for (final tr in st.transfers)
        '• ${g.memberById(tr.fromId).name} → ${g.memberById(tr.toId).name}: ${formatMoney(tr.amountPaise, g.currency)}',
      '',
      'Join link: https://splitnow.cloud.run/?join=${g.inviteCode}',
    ];
    PlatformIntent.shareText(lines.join('\n'), subject: '${g.name} summary');
  }

  void _confirmMergeMembers(
    BuildContext context,
    GroupModel g,
    GroupMember src,
    GroupMember tgt, {
    required String successMsg,
  }) {
    final s = S(store.lang);
    showDialog<void>(
      context: context,
      builder: (dCtx) => AlertDialog(
        backgroundColor: SplitNowColors.surface,
        title: Text(s.confirmMergeTitle),
        content: Text(s.confirmMergeBody(src.name, tgt.name)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dCtx), child: Text(s.cancel)),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: SplitNowColors.amber,
              foregroundColor: const Color(0xFF1F120A),
              minimumSize: const Size(100, 40),
            ),
            onPressed: () async {
              Navigator.pop(dCtx);
              String? err;
              try {
                err = await store.mergeMember(
                  groupId: g.id,
                  sourceId: src.id,
                  targetId: tgt.id,
                );
              } catch (e) {
                err = friendlyErrorMessage(e, hi: store.isHi);
              }
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(err ?? successMsg)),
                );
              }
            },
            child: Text(s.mergeNow),
          ),
        ],
      ),
    );
  }

  void _confirmRevokeInvite(BuildContext context, GroupModel g) {
    final s = S(store.lang);
    showDialog<void>(
      context: context,
      builder: (dCtx) => AlertDialog(
        backgroundColor: SplitNowColors.surface,
        title: Text(s.confirmRevokeTitle),
        content: Text(s.confirmRevokeBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dCtx), child: Text(s.cancel)),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: SplitNowColors.danger,
              minimumSize: const Size(100, 40),
            ),
            onPressed: () async {
              Navigator.pop(dCtx);
              String? err;
              try {
                err = await store.rotateInvite(g.id, action: 'revoke');
              } catch (e) {
                err = friendlyErrorMessage(e, hi: store.isHi);
              }
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(err ?? s.msgCodeRevoked)),
                );
              }
            },
            child: Text(s.revokeInvite),
          ),
        ],
      ),
    );
  }

  void _confirmRemoveMember(BuildContext context, GroupModel g, GroupMember m) {
    final s = S(store.lang);
    showDialog<void>(
      context: context,
      builder: (dCtx) => AlertDialog(
        backgroundColor: SplitNowColors.surface,
        title: Text(s.confirmRemoveMemberTitle),
        content: Text(s.confirmRemoveMemberBody(m.name)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dCtx), child: Text(s.cancel)),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: SplitNowColors.danger,
              minimumSize: const Size(100, 40),
            ),
            onPressed: () async {
              Navigator.pop(dCtx);
              String? err;
              try {
                err = await store.removeMember(groupId: g.id, memberId: m.id);
              } catch (e) {
                err = friendlyErrorMessage(e, hi: store.isHi);
              }
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(err ?? s.msgRemoved)),
                );
              }
            },
            child: Text(s.remove),
          ),
        ],
      ),
    );
  }

  Future<void> _openMergePicker(BuildContext context, GroupModel g, GroupMember src) async {
    final s = S(store.lang);
    final targets = g.members.where((m) => m.id != src.id).toList();
    if (targets.isEmpty) return;
    showDialog<void>(
      context: context,
      builder: (dCtx) => SimpleDialog(
        backgroundColor: SplitNowColors.surface,
        title: Text(s.mergePickerTitle(src.name), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        children: targets
            .map((t) => SimpleDialogOption(
                  onPressed: () {
                    Navigator.pop(dCtx);
                    _confirmMergeMembers(
                      context,
                      g,
                      src,
                      t,
                      successMsg: s.msgMergedInto(src.name, t.name),
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Text(t.uid == store.uid ? '${t.name} (${s.youLabel})' : t.name),
                  ),
                ))
            .toList(),
      ),
    );
  }

  void _confirmUndoSettlement(BuildContext context, GroupModel g, SettlementItem st) {
    final s = S(store.lang);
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
              String? err;
              try {
                err = await store.undoSettlement(g, st.id);
              } catch (e) {
                err = friendlyErrorMessage(e, hi: store.isHi);
              }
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

  Future<void> _openUpi(BuildContext context, GroupModel g, TransferItem tr) async {
    final s = S(store.lang);
    final payee = g.memberById(tr.toId);
    final url = buildUpiPayUrl(
      upiId: payee.upiId,
      payeeName: payee.name,
      amountPaise: tr.amountPaise,
      currency: g.currency,
      note: '${g.name} settlement',
    );
    if (url.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.msgNoUpi(payee.name))),
      );
      return;
    }
    final ok = await PlatformIntent.openUrl(url);
    if (!ok && context.mounted) {
      Clipboard.setData(ClipboardData(text: url));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.msgUpiCopied)),
      );
    }
  }

  void _remindWhatsApp(GroupModel g, TransferItem tr) {
    final from = g.memberById(tr.fromId);
    final to = g.memberById(tr.toId);
    final msg =
        'Hi ${from.name}, friendly reminder for "${g.name}" on SplitNow: please pay ${formatMoney(tr.amountPaise, g.currency)} to ${to.name}. https://splitnow.cloud.run';
    final phone = normalizePhone(from.phone);
    final url = phone.length == 10
        ? 'https://wa.me/91$phone?text=${Uri.encodeQueryComponent(msg)}'
        : 'https://wa.me/?text=${Uri.encodeQueryComponent(msg)}';
    PlatformIntent.openUrl(url);
  }

  void _exportCsv(GroupModel g) {
    final lines = [
      ['Date', 'Type', 'Title', 'Category', 'Amount', 'Currency', 'Details']
          .map(escapeCsvCell)
          .join(','),
    ];
    for (final e in g.expenses) {
      lines.add([
        e.date,
        'Expense',
        e.title,
        e.category,
        formatPlainAmount(e.amountPaise, g.currency),
        g.currency,
        e.note,
      ].map(escapeCsvCell).join(','));
    }
    for (final st in g.settlements) {
      lines.add([
        st.date,
        'Settlement',
        '${g.memberById(st.fromId).name} -> ${g.memberById(st.toId).name}',
        '',
        formatPlainAmount(st.amountPaise, g.currency),
        g.currency,
        st.note,
      ].map(escapeCsvCell).join(','));
    }
    PlatformIntent.shareText(lines.join('\n'), subject: '${g.name}.csv');
  }

  void _openSettleDialog(BuildContext context, GroupModel g, TransferItem tr) {
    final s = S(store.lang);
    final amtCtrl = TextEditingController(text: formatPlainAmount(tr.amountPaise, g.currency));
    final noteCtrl = TextEditingController();
    final today = DateTime.now().toIso8601String().substring(0, 10);
    bool saving = false;
    String inlineError = '';
    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: SplitNowColors.surface,
          title: Text(
            '${g.memberById(tr.fromId).name} → ${g.memberById(tr.toId).name}',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: amtCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                onChanged: (_) {
                  if (inlineError.isNotEmpty) setDialogState(() => inlineError = '');
                },
                decoration: InputDecoration(labelText: s.amount),
              ),
              const SizedBox(height: 10),
              TextField(controller: noteCtrl, decoration: InputDecoration(labelText: s.note)),
              if (inlineError.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  inlineError,
                  style: const TextStyle(color: SplitNowColors.amber, fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(onPressed: saving ? null : () => Navigator.pop(ctx), child: Text(s.cancel)),
            ElevatedButton(
              style: ElevatedButton.styleFrom(minimumSize: const Size(110, 42)),
              onPressed: saving
                  ? null
                  : () async {
                      final paise = toPaise(amtCtrl.text);
                      if (paise <= 0) {
                        setDialogState(() => inlineError = s.msgEnterValidAmount);
                        return;
                      }
                      setDialogState(() {
                        saving = true;
                        inlineError = '';
                      });
                      try {
                        final err = await store.recordSettlement(
                          group: g,
                          fromId: tr.fromId,
                          toId: tr.toId,
                          amountPaise: paise,
                          date: today,
                          note: noteCtrl.text,
                        );
                        if (!ctx.mounted) return;
                        if (err != null) {
                          setDialogState(() => inlineError = err);
                        } else {
                          Navigator.pop(ctx);
                        }
                      } catch (e) {
                        if (ctx.mounted) {
                          setDialogState(() => inlineError = friendlyErrorMessage(e, hi: store.isHi));
                        }
                      } finally {
                        if (ctx.mounted) {
                          setDialogState(() => saving = false);
                        }
                      }
                    },
              child: saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : Text(s.save),
            ),
          ],
        ),
      ),
    );
  }

  void _openAddFriendSheet(BuildContext context, GroupModel g) {
    final s = S(store.lang);
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    bool saving = false;
    String inlineError = '';
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(18, 18, 18, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(s.addFriend, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              TextField(
                controller: nameCtrl,
                onChanged: (_) {
                  if (inlineError.isNotEmpty) setModalState(() => inlineError = '');
                },
                decoration: InputDecoration(hintText: s.friendName),
              ),
              const SizedBox(height: 10),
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
                      child: Text('+91', style: TextStyle(color: SplitNowColors.muted, fontWeight: FontWeight.w700)),
                    ),
                    Container(width: 1, height: 22, color: SplitNowColors.border),
                    Expanded(
                      child: TextField(
                        controller: phoneCtrl,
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
              const SizedBox(height: 10),
              TextField(
                controller: emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(hintText: s.emailOptional),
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
                onPressed: saving
                    ? null
                    : () async {
                        final name = nameCtrl.text.trim();
                        if (name.isEmpty) {
                          setModalState(() => inlineError = s.msgNeedFriendName);
                          return;
                        }
                        final digits = normalizePhone(phoneCtrl.text);
                        if (phoneCtrl.text.trim().isNotEmpty && digits.length != 10) {
                          setModalState(() => inlineError = s.errBadPhone);
                          return;
                        }
                        final em = emailCtrl.text.trim().toLowerCase();
                        final c = SplitNowColors.chartPalette[g.members.length % SplitNowColors.chartPalette.length];
                        final hex = '#${c.toARGB32().toRadixString(16).substring(2).toUpperCase()}';
                        setModalState(() {
                          saving = true;
                          inlineError = '';
                        });
                        try {
                          final err = await store.addMemberToGroup(
                            g,
                            GroupMember(
                              id: 'm_${DateTime.now().millisecondsSinceEpoch}',
                              name: name,
                              phone: digits.length == 10 ? digits : '',
                              email: em,
                              color: hex,
                            ),
                          );
                          if (!ctx.mounted) return;
                          if (err != null) {
                            setModalState(() => inlineError = err);
                          } else {
                            Navigator.pop(ctx);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(s.msgAddedFriend(name))),
                              );
                            }
                          }
                        } catch (e) {
                          if (ctx.mounted) {
                            setModalState(() => inlineError = friendlyErrorMessage(e, hi: store.isHi));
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
                    : Text(s.addFriend),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmDeleteGroup(BuildContext context, GroupModel g) {
    final s = S(store.lang);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: SplitNowColors.surface,
        title: Text('${s.deleteGroup}?'),
        content: Text(s.confirmDeleteGroupBody(g.name)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.cancel)),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: SplitNowColors.danger,
              minimumSize: const Size(100, 42),
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              String? err;
              try {
                err = await store.deleteGroup(g.id);
              } catch (e) {
                err = friendlyErrorMessage(e, hi: store.isHi);
              }
              if (!context.mounted) return;
              if (err != null) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
              } else {
                Navigator.pop(context);
              }
            },
            child: Text(s.delete),
          ),
        ],
      ),
    );
  }

}

class _MetricCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _MetricCard({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(11),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: SplitNowColors.muted, fontSize: 10.5)),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(value, style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w900, color: color)),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryBreakdownCard extends StatelessWidget {
  final GroupStats stats;
  final String currency;
  final String lang;
  const _CategoryBreakdownCard({required this.stats, required this.currency, required this.lang});

  @override
  Widget build(BuildContext context) {
    final active = kCategories
        .where((c) => (stats.catTotals[c.id] ?? 0) > 0)
        .toList()
      ..sort((a, b) => (stats.catTotals[b.id] ?? 0).compareTo(stats.catTotals[a.id] ?? 0));
    if (active.isEmpty) return const SizedBox.shrink();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: active.map((c) {
            final amt = stats.catTotals[c.id] ?? 0;
            final ratio = stats.totalSpendPaise > 0 ? amt / stats.totalSpendPaise : 0.0;
            return Padding(
              padding: const EdgeInsets.only(bottom: 7),
              child: Row(
                children: [
                  Text('${c.icon} ', style: const TextStyle(fontSize: 13)),
                  SizedBox(
                    width: 78,
                    child: Text(
                      lang == 'hi' ? c.hi : c.en,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: ratio.clamp(0.0, 1.0),
                        minHeight: 6,
                        backgroundColor: SplitNowColors.bg,
                        valueColor: AlwaysStoppedAnimation(SplitNowColors.parseHex(c.colorHex)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    formatMoney(amt, currency),
                    style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

class _MiniBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _MiniBtn({
    required this.icon,
    required this.label,
    this.color = SplitNowColors.text,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(9),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: SplitNowColors.bg,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: SplitNowColors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 5),
            Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color)),
          ],
        ),
      ),
    );
  }
}

class _DuplicateBanner extends StatelessWidget {
  final DuplicatePair pair;
  final S s;
  final VoidCallback onMerge;
  const _DuplicateBanner({required this.pair, required this.s, required this.onMerge});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: SplitNowColors.amber.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: SplitNowColors.amber.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            s.dupBanner(pair.source.name, pair.target.name),
            style: const TextStyle(color: SplitNowColors.amber, fontWeight: FontWeight.w700, fontSize: 12.5),
          ),
          const SizedBox(height: 8),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: SplitNowColors.amber,
              foregroundColor: const Color(0xFF1F120A),
              minimumSize: const Size(120, 36),
            ),
            onPressed: onMerge,
            child: Text(s.mergeNow),
          ),
        ],
      ),
    );
  }
}

class _TransferCard extends StatelessWidget {
  final GroupModel group;
  final TransferItem transfer;
  final S s;
  final VoidCallback onSettle;
  final VoidCallback onUpi;
  final VoidCallback onRemind;
  const _TransferCard({
    required this.group,
    required this.transfer,
    required this.s,
    required this.onSettle,
    required this.onUpi,
    required this.onRemind,
  });

  @override
  Widget build(BuildContext context) {
    final from = group.memberById(transfer.fromId);
    final to = group.memberById(transfer.toId);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: [
                MemberAvatar(name: from.name, colorHex: from.color, radius: 15),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${from.name} → ${to.name}',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                ),
                Text(
                  formatMoney(transfer.amountPaise, group.currency),
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    color: SplitNowColors.amber,
                    fontSize: 14.5,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: SplitNowColors.mint,
                      foregroundColor: const Color(0xFF06231C),
                      minimumSize: const Size.fromHeight(36),
                    ),
                    onPressed: onSettle,
                    child: Text(s.settle),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(minimumSize: const Size(74, 36)),
                  onPressed: onUpi,
                  child: Text(s.payUpi),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(minimumSize: const Size(74, 36)),
                  onPressed: onRemind,
                  child: Text(s.remind),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
