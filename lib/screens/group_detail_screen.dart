import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../calc/qr_encoder.dart';
import '../calc/split_calc.dart';
import '../i18n/strings.dart';
import '../models/models.dart';
import '../services/platform_intent.dart';
import '../services/splitnow_store.dart';
import '../theme/splitnow_theme.dart';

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
            body: const Center(child: Text('Group not found or deleted.')),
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
                tooltip: 'Share summary',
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
            onPressed: () => _openExpenseSheet(context, g, null),
            icon: const Icon(Icons.add_rounded),
            label: Text(s.addExpense, style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
          body: RefreshIndicator(
            color: SplitNowColors.mint,
            backgroundColor: SplitNowColors.surface,
            onRefresh: store.loadAllData,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              children: [
                if (dups.isNotEmpty) ...[
                  _DuplicateBanner(
                    pair: dups.first,
                    s: s,
                    onMerge: () async {
                      final err = await store.mergeMember(
                        groupId: g.id,
                        sourceId: dups.first.source.id,
                        targetId: dups.first.target.id,
                      );
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(err ?? 'Merged and fixed equal splits!'),
                          ),
                        );
                      }
                    },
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
                        label: 'Avg / person',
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
                                        const Text('REVOKED',
                                            style: TextStyle(color: SplitNowColors.danger, fontSize: 10.5, fontWeight: FontWeight.w800))
                                      else if (isExpired)
                                        const Text('EXPIRED',
                                            style: TextStyle(color: SplitNowColors.amber, fontSize: 10.5, fontWeight: FontWeight.w800)),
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
                                      'Valid till ${g.inviteExpiresAt!.toLocal().toIso8601String().substring(0, 10)}',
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
                                            const SnackBar(content: Text('Invite code copied')),
                                          );
                                        },
                                      ),
                                      _MiniBtn(
                                        icon: Icons.share_rounded,
                                        label: 'WhatsApp',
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
                                    final err = await store.rotateInvite(g.id, action: 'rotate');
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(content: Text(err ?? 'New invite code created!')),
                                      );
                                    }
                                  },
                                  child: Text(s.rotateInvite),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () async {
                                    final err = await store.rotateInvite(g.id, action: 'revoke');
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(content: Text(err ?? 'Invite link revoked.')),
                                      );
                                    }
                                  },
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
                    Text(s.memberBalances, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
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
                                        m.uid == store.uid ? '${m.name} (You)' : m.name,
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
                                        'Paid ${formatMoney(paid, g.currency)} · Share ${formatMoney(share, g.currency)}',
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
                                        onPressed: () async {
                                          final err = await store.mergeMember(
                                            groupId: g.id,
                                            sourceId: m.id,
                                            targetId: self.id,
                                          );
                                          if (context.mounted) {
                                            ScaffoldMessenger.of(context).showSnackBar(
                                              SnackBar(content: Text(err ?? 'Merged into your account!')),
                                            );
                                          }
                                        },
                                        child: Text('This is me — Merge with ${self.name}'),
                                      );
                                    }),
                                  if (canMergeOwner)
                                    OutlinedButton(
                                      style: OutlinedButton.styleFrom(minimumSize: const Size(0, 32)),
                                      onPressed: () => _openMergePicker(context, g, m),
                                      child: const Text('Merge into…'),
                                    ),
                                  if (canRemove)
                                    OutlinedButton(
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: SplitNowColors.danger,
                                        minimumSize: const Size(0, 32),
                                      ),
                                      onPressed: () => store.removeMember(groupId: g.id, memberId: m.id),
                                      child: const Text('Remove'),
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
                      onTap: () => _openExpenseSheet(context, g, exp),
                      leading: CircleAvatar(
                        backgroundColor: SplitNowColors.primary.withValues(alpha: 0.2),
                        child: Text(categoryById(exp.category).icon),
                      ),
                      title: Text(exp.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text(
                        '${exp.payers.length > 1 ? '${exp.payers.length} payers' : 'Paid by ${exp.payers.isNotEmpty ? g.memberById(exp.payers.first.memberId).name : 'Member'}'} · ${exp.date} · v${exp.version}',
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

  Future<void> _openMergePicker(BuildContext context, GroupModel g, GroupMember src) async {
    final targets = g.members.where((m) => m.id != src.id).toList();
    if (targets.isEmpty) return;
    showDialog<void>(
      context: context,
      builder: (dCtx) => SimpleDialog(
        backgroundColor: SplitNowColors.surface,
        title: Text('Merge "${src.name}" into…', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        children: targets
            .map((t) => SimpleDialogOption(
                  onPressed: () async {
                    Navigator.pop(dCtx);
                    final err = await store.mergeMember(
                      groupId: g.id,
                      sourceId: src.id,
                      targetId: t.id,
                    );
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(err ?? 'Merged "${src.name}" into "${t.name}"!')),
                      );
                    }
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Text(t.uid == store.uid ? '${t.name} (You)' : t.name),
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
          'Undo ${formatMoney(st.amountPaise, g.currency)} from ${g.memberById(st.fromId).name} to ${g.memberById(st.toId).name}?',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dCtx), child: Text(s.cancel)),
          ElevatedButton(
            style: ElevatedButton.styleFrom(minimumSize: const Size(90, 40)),
            onPressed: () async {
              Navigator.pop(dCtx);
              final err = await store.undoSettlement(g, st.id);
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
        SnackBar(content: Text('${payee.name} has not saved a UPI ID yet (or currency is not INR).')),
      );
      return;
    }
    final ok = await PlatformIntent.openUrl(url);
    if (!ok && context.mounted) {
      Clipboard.setData(ClipboardData(text: url));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('UPI link copied to clipboard.')),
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
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: SplitNowColors.surface,
        title: Text(
          '${g.memberById(tr.fromId).name} → ${g.memberById(tr.toId).name}',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: amtCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(labelText: s.amount),
            ),
            const SizedBox(height: 10),
            TextField(controller: noteCtrl, decoration: InputDecoration(labelText: s.note)),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.cancel)),
          ElevatedButton(
            style: ElevatedButton.styleFrom(minimumSize: const Size(110, 42)),
            onPressed: () async {
              final paise = toPaise(amtCtrl.text);
              if (paise <= 0) return;
              final err = await store.recordSettlement(
                group: g,
                fromId: tr.fromId,
                toId: tr.toId,
                amountPaise: paise,
                date: today,
                note: noteCtrl.text,
              );
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
              if (err != null && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
              }
            },
            child: Text(s.save),
          ),
        ],
      ),
    );
  }

  void _openAddFriendSheet(BuildContext context, GroupModel g) {
    final s = S(store.lang);
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    bool saving = false;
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
              TextField(controller: nameCtrl, decoration: InputDecoration(hintText: s.friendName)),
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
                decoration: const InputDecoration(hintText: 'Email (optional)'),
              ),
              const SizedBox(height: 14),
              ElevatedButton(
                onPressed: saving
                    ? null
                    : () async {
                        final name = nameCtrl.text.trim();
                        if (name.isEmpty) return;
                        final digits = normalizePhone(phoneCtrl.text);
                        final em = emailCtrl.text.trim().toLowerCase();
                        final c = SplitNowColors.chartPalette[g.members.length % SplitNowColors.chartPalette.length];
                        final hex = '#${c.toARGB32().toRadixString(16).substring(2).toUpperCase()}';
                        setModalState(() => saving = true);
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
                        setModalState(() => saving = false);
                        if (err != null) {
                          ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(err)));
                        } else {
                          Navigator.pop(ctx);
                        }
                      },
                child: Text(s.addFriend),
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
        content: Text('This will permanently delete "${g.name}" and all its expenses for every member.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.cancel)),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: SplitNowColors.danger,
              minimumSize: const Size(100, 42),
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              final err = await store.deleteGroup(g.id);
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

  void _openExpenseSheet(BuildContext context, GroupModel g, ExpenseItem? existing) {
    final s = S(store.lang);
    final dups = detectDuplicateMembers(g);
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final amtCtrl = TextEditingController(
      text: existing != null ? formatPlainAmount(existing.amountPaise, g.currency) : '',
    );
    final noteCtrl = TextEditingController(text: existing?.note ?? '');
    String dateStr = existing?.date ?? DateTime.now().toIso8601String().substring(0, 10);
    String category = existing?.category ?? 'food';
    String payerId = existing != null && existing.payers.isNotEmpty
        ? existing.payers.first.memberId
        : (g.members.isNotEmpty ? g.members.first.id : '');
    bool multiPayer = existing != null && existing.payers.length > 1;
    final payerCtrls = <String, TextEditingController>{
      for (final m in g.members)
        m.id: TextEditingController(
          text: existing != null
              ? (() {
                  for (final p in existing.payers) {
                    if (p.memberId == m.id) return formatPlainAmount(p.amountPaise, g.currency);
                  }
                  return '';
                })()
              : '',
        ),
    };
    String splitMode = existing?.splitMode ?? 'equal';
    final selectedIds = existing != null
        ? existing.splits.map((x) => x.memberId).toList()
        : g.members.map((m) => m.id).toList();
    final customCtrls = <String, TextEditingController>{
      for (final m in g.members)
        m.id: TextEditingController(
          text: existing != null
              ? (() {
                  for (final sp in existing.splits) {
                    if (sp.memberId == m.id) {
                      return splitMode == 'exact'
                          ? formatPlainAmount(sp.amountPaise, g.currency)
                          : sp.value.toString();
                    }
                  }
                  return splitMode == 'shares' ? '1' : '';
                })()
              : (splitMode == 'shares' ? '1' : ''),
        ),
    };
    final reqId = 'req_${DateTime.now().microsecondsSinceEpoch}';
    bool saving = false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final currentPaise = toPaise(amtCtrl.text);
          final customMap = {
            for (final id in selectedIds) id: customCtrls[id]?.text ?? '',
          };
          final preview = computeSplitsForMode(splitMode, currentPaise, selectedIds, customValues: customMap);
          final previewMap = {for (final sp in preview.splits) sp.memberId: sp.amountPaise};

          return DraggableScrollableSheet(
            initialChildSize: 0.9,
            minChildSize: 0.55,
            maxChildSize: 0.97,
            expand: false,
            builder: (_, scrollCtrl) => ListView(
              controller: scrollCtrl,
              padding: EdgeInsets.fromLTRB(18, 18, 18, MediaQuery.of(ctx).viewInsets.bottom + 24),
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      existing == null ? s.addExpense : s.editExpense,
                      style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                    ),
                    if (existing != null)
                      TextButton.icon(
                        onPressed: () async {
                          final hist = await store.fetchExpenseHistory(g.id, existing.id);
                          if (!ctx.mounted) return;
                          showDialog<void>(
                            context: ctx,
                            builder: (dialogCtx) => AlertDialog(
                              backgroundColor: SplitNowColors.surface,
                              title: Text(s.history),
                              content: SizedBox(
                                width: 320,
                                child: hist.isEmpty
                                    ? const Text('No history entries yet.')
                                    : SingleChildScrollView(
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: hist
                                              .map((h) => Padding(
                                                    padding: const EdgeInsets.only(bottom: 8),
                                                    child: Text(
                                                      'v${h.version} · ${h.actorName}: ${h.summary}',
                                                      style: const TextStyle(fontSize: 13),
                                                    ),
                                                  ))
                                              .toList(),
                                        ),
                                      ),
                              ),
                              actions: [
                                TextButton(onPressed: () => Navigator.pop(dialogCtx), child: const Text('OK')),
                              ],
                            ),
                          );
                        },
                        icon: const Icon(Icons.history_rounded, size: 17),
                        label: Text(s.history),
                      ),
                  ],
                ),
                if (dups.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  _DuplicateBanner(
                    pair: dups.first,
                    s: s,
                    onMerge: () async {
                      final err = await store.mergeMember(
                        groupId: g.id,
                        sourceId: dups.first.source.id,
                        targetId: dups.first.target.id,
                      );
                      if (!ctx.mounted) return;
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(err ?? 'Merged! Re-open expense to verify splits.')),
                      );
                    },
                  ),
                ],
                const SizedBox(height: 12),
                TextField(controller: titleCtrl, decoration: InputDecoration(labelText: s.title)),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: amtCtrl,
                        onChanged: (_) => setModalState(() {}),
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(
                          labelText: '${s.amount} (${kCurrencies[g.currency]?.symbol ?? '₹'})',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: InkWell(
                        onTap: () async {
                          final initial = DateTime.tryParse(dateStr) ?? DateTime.now();
                          final picked = await showDatePicker(
                            context: ctx,
                            initialDate: initial,
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2035),
                          );
                          if (picked != null) {
                            setModalState(() => dateStr = picked.toIso8601String().substring(0, 10));
                          }
                        },
                        child: InputDecorator(
                          decoration: InputDecoration(labelText: s.date),
                          child: Text(dateStr),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: category,
                  dropdownColor: SplitNowColors.surface2,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: kCategories
                      .map((c) => DropdownMenuItem(
                            value: c.id,
                            child: Text('${c.icon} ${store.lang == 'hi' ? c.hi : c.en}'),
                          ))
                      .toList(),
                  onChanged: (v) => setModalState(() => category = v ?? 'food'),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(s.paidBy, style: const TextStyle(fontWeight: FontWeight.w700)),
                    if (g.members.length > 1)
                      TextButton(
                        onPressed: () => setModalState(() => multiPayer = !multiPayer),
                        child: Text(multiPayer ? 'Single payer' : 'Multiple payers'),
                      ),
                  ],
                ),
                if (!multiPayer)
                  DropdownButtonFormField<String>(
                    initialValue: payerId,
                    dropdownColor: SplitNowColors.surface2,
                    items: g.members
                        .map((m) => DropdownMenuItem(
                              value: m.id,
                              child: Text(m.name, overflow: TextOverflow.ellipsis),
                            ))
                        .toList(),
                    onChanged: (v) => setModalState(() => payerId = v ?? payerId),
                  )
                else
                  for (final m in g.members)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        children: [
                          Expanded(child: Text(m.name)),
                          SizedBox(
                            width: 110,
                            child: TextField(
                              controller: payerCtrls[m.id],
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              decoration: InputDecoration(
                                isDense: true,
                                contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                hintText: '0.00',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(s.splitAmong, style: const TextStyle(fontWeight: FontWeight.w700)),
                    if (currentPaise > 0 && !preview.valid)
                      Text(
                        preview.reason == 'exact_mismatch'
                            ? 'Diff: ${formatMoney(preview.diffPaise, g.currency)}'
                            : (preview.reason == 'percent_mismatch' ? 'Must total 100%' : 'Check splits'),
                        style: const TextStyle(color: SplitNowColors.amber, fontSize: 12, fontWeight: FontWeight.w700),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  children: [
                    for (final m in [
                      ('equal', s.splitEqual),
                      ('exact', s.splitExact),
                      ('percent', s.splitPercent),
                      ('shares', s.splitShares),
                    ])
                      ChoiceChip(
                        label: Text(m.$2),
                        selected: splitMode == m.$1,
                        onSelected: (_) => setModalState(() => splitMode = m.$1),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                for (final m in g.members)
                  CheckboxListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    value: selectedIds.contains(m.id),
                    onChanged: (checked) => setModalState(() {
                      if (checked == true && !selectedIds.contains(m.id)) {
                        selectedIds.add(m.id);
                      } else if (checked == false && selectedIds.length > 1) {
                        selectedIds.remove(m.id);
                      }
                    }),
                    title: Text(m.name),
                    subtitle: selectedIds.contains(m.id) && currentPaise > 0
                        ? Text(
                            formatMoney(previewMap[m.id] ?? 0, g.currency),
                            style: const TextStyle(color: SplitNowColors.mint, fontSize: 11.5),
                          )
                        : null,
                    secondary: splitMode == 'equal' || !selectedIds.contains(m.id)
                        ? null
                        : SizedBox(
                            width: 92,
                            child: TextField(
                              controller: customCtrls[m.id],
                              onChanged: (_) => setModalState(() {}),
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              decoration: InputDecoration(
                                isDense: true,
                                contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                hintText: splitMode == 'percent' ? '%' : (splitMode == 'shares' ? '1' : '0'),
                              ),
                            ),
                          ),
                  ),
                const SizedBox(height: 10),
                TextField(controller: noteCtrl, decoration: InputDecoration(labelText: s.note)),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final paise = toPaise(amtCtrl.text);
                          final title = titleCtrl.text.trim();
                          if (title.isEmpty || paise <= 0) {
                            ScaffoldMessenger.of(ctx).showSnackBar(
                              const SnackBar(content: Text('Enter a valid title and amount.')),
                            );
                            return;
                          }
                          final payers = <ExpensePayer>[];
                          if (!multiPayer) {
                            payers.add(ExpensePayer(memberId: payerId, amountPaise: paise));
                          } else {
                            var sumP = 0;
                            for (final m in g.members) {
                              final pAmt = toPaise(payerCtrls[m.id]?.text ?? '');
                              if (pAmt > 0) {
                                sumP += pAmt;
                                payers.add(ExpensePayer(memberId: m.id, amountPaise: pAmt));
                              }
                            }
                            if (sumP != paise || payers.isEmpty) {
                              ScaffoldMessenger.of(ctx).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Payer amounts (${formatMoney(sumP, g.currency)}) must equal total (${formatMoney(paise, g.currency)}).',
                                  ),
                                ),
                              );
                              return;
                            }
                          }
                          final mapVals = {
                            for (final id in selectedIds) id: customCtrls[id]?.text ?? '',
                          };
                          final res = computeSplitsForMode(splitMode, paise, selectedIds, customValues: mapVals);
                          if (!res.valid) {
                            ScaffoldMessenger.of(ctx).showSnackBar(
                              SnackBar(content: Text('Check split values (${res.reason}).')),
                            );
                            return;
                          }
                          setModalState(() => saving = true);
                          final err = await store.saveExpense(
                            group: g,
                            existing: existing,
                            title: title,
                            amountPaise: paise,
                            category: category,
                            date: dateStr,
                            note: noteCtrl.text,
                            payers: payers,
                            splitMode: splitMode,
                            splits: res.splits,
                            clientRequestId: reqId,
                          );
                          if (!ctx.mounted) return;
                          setModalState(() => saving = false);
                          if (err != null) {
                            ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(err)));
                          } else {
                            Navigator.pop(ctx);
                          }
                        },
                  child: saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
                        )
                      : Text(s.save),
                ),
                if (existing != null) ...[
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: SplitNowColors.danger,
                      side: const BorderSide(color: SplitNowColors.danger),
                      minimumSize: const Size.fromHeight(44),
                    ),
                    onPressed: () async {
                      Navigator.pop(ctx);
                      final err = await store.deleteExpense(g, existing);
                      if (err != null && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
                      }
                    },
                    icon: const Icon(Icons.delete_outline_rounded, size: 18),
                    label: Text(s.delete),
                  ),
                ],
              ],
            ),
          );
        },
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
