import 'dart:math';

import 'package:flutter/material.dart';

import '../calc/split_calc.dart';
import '../i18n/strings.dart';
import '../models/models.dart';
import '../services/splitnow_store.dart';
import '../theme/splitnow_theme.dart';

/// Shared Add / Edit Expense modal bottom sheet used from GroupDetailScreen,
/// ActivityTab, and the global HomeShell "+ Add expense" button.
/// Guarantees:
/// - Inline alert banner inside the sheet (never hidden SnackBars).
/// - Currency-aware JPY whole-unit splits and accurate "each" range text.
/// - Reuses one pendingExpenseId across retries to prevent duplicates after timeouts.
/// - Always clears spinner in try/finally (never stuck offline).
/// - Confirmation dialog before deleting an expense.
Future<void> openSplitNowExpenseSheet(
  BuildContext context, {
  required SplitNowStore store,
  GroupModel? initialGroup,
  ExpenseItem? existing,
}) async {
  final s = S(store.lang);
  if (store.groups.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(s.noGroupsBody)),
    );
    return;
  }

  GroupModel selectedGroup = initialGroup ?? store.groups.first;
  final rng = Random.secure();
  final pendingExpenseId = existing?.id ??
      'ex_${List.generate(18, (_) => 'abcdefghijklmnopqrstuvwxyz0123456789'[rng.nextInt(36)]).join()}';
  final reqId = existing?.clientRequestId.isNotEmpty == true
      ? existing!.clientRequestId
      : 'req_$pendingExpenseId';

  final titleCtrl = TextEditingController(text: existing?.title ?? '');
  final amtCtrl = TextEditingController(
    text: existing != null ? formatPlainAmount(existing.amountPaise, selectedGroup.currency) : '',
  );
  final noteCtrl = TextEditingController(text: existing?.note ?? '');
  String dateStr = existing?.date ?? DateTime.now().toIso8601String().substring(0, 10);
  String category = existing?.category ?? 'food';
  String splitMode = existing?.splitMode ?? 'equal';
  String payerId = '';
  bool multiPayer = existing != null && existing.payers.length > 1;
  List<String> selectedIds = [];
  Map<String, TextEditingController> payerCtrls = {};
  Map<String, TextEditingController> customCtrls = {};

  void syncForGroup(GroupModel g, {bool keepExisting = false}) {
    payerId = (keepExisting && existing != null && existing.payers.isNotEmpty)
        ? existing.payers.first.memberId
        : (g.members.isNotEmpty ? g.members.first.id : '');
    selectedIds = (keepExisting && existing != null)
        ? existing.splits.map((x) => x.memberId).toList()
        : g.members.map((m) => m.id).toList();
    payerCtrls = {
      for (final m in g.members)
        m.id: TextEditingController(
          text: (keepExisting && existing != null)
              ? (() {
                  for (final p in existing.payers) {
                    if (p.memberId == m.id) return formatPlainAmount(p.amountPaise, g.currency);
                  }
                  return '';
                })()
              : '',
        ),
    };
    customCtrls = {
      for (final m in g.members)
        m.id: TextEditingController(
          text: (keepExisting && existing != null)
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
  }

  syncForGroup(selectedGroup, keepExisting: existing != null);
  bool saving = false;
  String inlineError = '';

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: SplitNowColors.surface,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModalState) {
        final g = selectedGroup;
        final dups = detectDuplicateMembers(g);
        final currentPaise = toPaise(amtCtrl.text);
        final mapVals = {
          for (final id in selectedIds) id: customCtrls[id]?.text ?? '',
        };
        final preview = computeSplitsForMode(
          splitMode,
          currentPaise,
          selectedIds,
          customValues: mapVals,
          currency: g.currency,
        );
        final previewMap = {for (final sp in preview.splits) sp.memberId: sp.amountPaise};

        return DraggableScrollableSheet(
          initialChildSize: 0.92,
          minChildSize: 0.55,
          maxChildSize: 0.97,
          expand: false,
          builder: (_, scrollCtrl) => ListView(
            controller: scrollCtrl,
            padding: EdgeInsets.fromLTRB(
              18,
              14,
              18,
              MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: SplitNowColors.border,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      existing == null ? s.addExpense : s.editExpense,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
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
                                      ? Text(s.noActivity)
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
                                  TextButton(
                                    onPressed: () => Navigator.pop(dialogCtx),
                                    child: const Text('OK'),
                                  ),
                                ],
                              ),
                            );
                          },
                          icon: const Icon(Icons.history_rounded, size: 17),
                          label: Text(s.history),
                        ),
                      IconButton(
                        tooltip: s.cancel,
                        icon: const Icon(Icons.close_rounded, color: SplitNowColors.muted),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                ],
              ),
              if (existing == null && store.groups.length > 1) ...[
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: selectedGroup.id,
                  dropdownColor: SplitNowColors.surface2,
                  decoration: InputDecoration(labelText: s.groupLabel),
                  items: store.groups
                      .map((grp) => DropdownMenuItem(
                            value: grp.id,
                            child: Text(grp.name, overflow: TextOverflow.ellipsis),
                          ))
                      .toList(),
                  onChanged: (gid) {
                    if (gid == null) return;
                    final next = store.groups.firstWhere((x) => x.id == gid, orElse: () => g);
                    setModalState(() {
                      selectedGroup = next;
                      inlineError = '';
                      syncForGroup(next, keepExisting: false);
                    });
                  },
                ),
              ],
              if (dups.isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: SplitNowColors.amber.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: SplitNowColors.amber.withValues(alpha: 0.5)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.dupBanner(dups.first.source.name, dups.first.target.name),
                        style: const TextStyle(
                          color: SplitNowColors.amber,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 6),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: SplitNowColors.amber,
                          foregroundColor: const Color(0xFF1F120A),
                          minimumSize: const Size(110, 34),
                        ),
                        onPressed: () async {
                          final ok = await showDialog<bool>(
                            context: ctx,
                            builder: (dCtx) => AlertDialog(
                              backgroundColor: SplitNowColors.surface,
                              title: Text(s.confirmMergeTitle),
                              content: Text(s.confirmMergeBody(dups.first.source.name, dups.first.target.name)),
                              actions: [
                                TextButton(onPressed: () => Navigator.pop(dCtx, false), child: Text(s.cancel)),
                                ElevatedButton(
                                  style: ElevatedButton.styleFrom(minimumSize: const Size(90, 38)),
                                  onPressed: () => Navigator.pop(dCtx, true),
                                  child: Text(s.mergeNow),
                                ),
                              ],
                            ),
                          );
                          if (ok != true || !ctx.mounted) return;
                          final err = await store.mergeMember(
                            groupId: g.id,
                            sourceId: dups.first.source.id,
                            targetId: dups.first.target.id,
                          );
                          if (!ctx.mounted) return;
                          if (err != null) {
                            setModalState(() => inlineError = err);
                          } else {
                            Navigator.pop(ctx);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(s.msgMerged)),
                            );
                          }
                        },
                        child: Text(s.mergeNow),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 12),
              TextField(
                controller: titleCtrl,
                textCapitalization: TextCapitalization.sentences,
                onChanged: (_) {
                  if (inlineError.isNotEmpty) setModalState(() => inlineError = '');
                },
                decoration: InputDecoration(
                  labelText: s.title,
                  hintText: s.hi ? 'जैसे होटल, खाना, पेट्रोल' : 'e.g. Hotel, Dinner, Petrol',
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: amtCtrl,
                      onChanged: (_) => setModalState(() => inlineError = ''),
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: '${s.amount} (${kCurrencies[g.currency]?.symbol ?? '₹'})',
                        hintText: '0.00',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(13),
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
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: Text(dateStr, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14)),
                            ),
                            const Icon(Icons.calendar_today_rounded, size: 15, color: SplitNowColors.muted),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: category,
                dropdownColor: SplitNowColors.surface2,
                decoration: InputDecoration(labelText: s.categoryLabel),
                items: kCategories
                    .map((c) => DropdownMenuItem(
                          value: c.id,
                          child: Text('${c.icon} ${s.hi ? c.hi : c.en}'),
                        ))
                    .toList(),
                onChanged: (v) => setModalState(() => category = v ?? 'food'),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      s.paidBy,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  if (g.members.length > 1)
                    TextButton(
                      onPressed: () => setModalState(() {
                        multiPayer = !multiPayer;
                        inlineError = '';
                      }),
                      child: Text(multiPayer ? s.singlePayer : s.multiPayer),
                    ),
                ],
              ),
              if (!multiPayer)
                DropdownButtonFormField<String>(
                  initialValue: g.members.any((m) => m.id == payerId)
                      ? payerId
                      : (g.members.isNotEmpty ? g.members.first.id : null),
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
                        Expanded(child: Text(m.name, overflow: TextOverflow.ellipsis)),
                        SizedBox(
                          width: 112,
                          child: TextField(
                            controller: payerCtrls[m.id],
                            onChanged: (_) => setModalState(() => inlineError = ''),
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: const InputDecoration(
                              isDense: true,
                              contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                              hintText: '0.00',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      s.splitAmong,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  if (currentPaise > 0) ...[
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        preview.valid
                            ? (splitMode == 'equal'
                                ? formatSplitEachSummary(preview.splits, g.currency, hi: s.hi)
                                : s.balanced)
                            : (preview.reason == 'exact_mismatch'
                                ? (s.hi
                                    ? 'अंतर: ${formatMoney(preview.diffPaise, g.currency)}'
                                    : 'Diff: ${formatMoney(preview.diffPaise, g.currency)}')
                                : (preview.reason == 'percent_mismatch'
                                    ? (s.hi ? 'कुल 100% होना चाहिए' : 'Must total 100%')
                                    : (s.hi ? 'शेयर जांचें' : 'Check splits'))),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: preview.valid ? SplitNowColors.mint : SplitNowColors.amber,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: SplitNowColors.bg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: SplitNowColors.border),
                ),
                child: Row(
                  children: [
                    for (final mode in [
                      ('equal', s.splitEqual),
                      ('exact', s.splitExact),
                      ('percent', s.splitPercent),
                      ('shares', s.splitShares),
                    ])
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setModalState(() {
                            splitMode = mode.$1;
                            inlineError = '';
                          }),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 140),
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            decoration: BoxDecoration(
                              color: splitMode == mode.$1
                                  ? SplitNowColors.primary
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: Text(
                              mode.$2,
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: splitMode == mode.$1
                                    ? Colors.white
                                    : SplitNowColors.muted,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              for (final m in g.members)
                CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  value: selectedIds.contains(m.id),
                  activeColor: SplitNowColors.primary,
                  onChanged: (checked) => setModalState(() {
                    inlineError = '';
                    if (checked == true && !selectedIds.contains(m.id)) {
                      selectedIds.add(m.id);
                    } else if (checked == false && selectedIds.length > 1) {
                      selectedIds.remove(m.id);
                    }
                  }),
                  title: Text(m.name, style: const TextStyle(fontWeight: FontWeight.w600)),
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
                            onChanged: (_) => setModalState(() => inlineError = ''),
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: InputDecoration(
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              hintText: splitMode == 'percent' ? '%' : (splitMode == 'shares' ? '1' : '0'),
                            ),
                          ),
                        ),
                ),
              const SizedBox(height: 8),
              TextField(controller: noteCtrl, decoration: InputDecoration(labelText: s.note)),
              if (inlineError.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: SplitNowColors.amber.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(color: SplitNowColors.amber.withValues(alpha: 0.55)),
                  ),
                  child: Text(
                    inlineError,
                    style: const TextStyle(
                      color: SplitNowColors.amber,
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              ElevatedButton(
                onPressed: saving
                    ? null
                    : () async {
                        final title = titleCtrl.text.trim();
                        final paise = toPaise(amtCtrl.text);
                        if (title.isEmpty) {
                          setModalState(() => inlineError = s.msgNeedTitle);
                          return;
                        }
                        if (paise <= 0) {
                          setModalState(() => inlineError = s.msgNeedAmount);
                          return;
                        }
                        final payers = <ExpensePayer>[];
                        if (!multiPayer) {
                          final pid = g.members.any((m) => m.id == payerId)
                              ? payerId
                              : g.members.first.id;
                          payers.add(ExpensePayer(memberId: pid, amountPaise: paise));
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
                            setModalState(() => inlineError = s.hi
                                ? 'भुगतान का कुल (${formatMoney(sumP, g.currency)}) रकम (${formatMoney(paise, g.currency)}) के बराबर होना चाहिए।'
                                : 'Payer amounts (${formatMoney(sumP, g.currency)}) must equal total (${formatMoney(paise, g.currency)}).');
                            return;
                          }
                        }
                        final vals = {
                          for (final id in selectedIds) id: customCtrls[id]?.text ?? '',
                        };
                        final res = computeSplitsForMode(
                          splitMode,
                          paise,
                          selectedIds,
                          customValues: vals,
                          currency: g.currency,
                        );
                        if (!res.valid) {
                          setModalState(() => inlineError = res.reason == 'exact_mismatch'
                              ? (s.hi
                                  ? 'सटीक बंटवारा ${formatMoney(res.diffPaise, g.currency)} से अलग है।'
                                  : 'Exact splits differ by ${formatMoney(res.diffPaise, g.currency)}.')
                              : (res.reason == 'percent_mismatch'
                                  ? (s.hi ? 'प्रतिशत का कुल ठीक 100% होना चाहिए।' : 'Percentages must total exactly 100%.')
                                  : (s.hi ? 'कृपया बंटवारे की संख्या जांचें।' : 'Please check split values.')));
                          return;
                        }
                        setModalState(() {
                          saving = true;
                          inlineError = '';
                        });
                        String? err;
                        try {
                          err = await store.saveExpense(
                            group: g,
                            existing: existing,
                            pendingExpenseId: pendingExpenseId,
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
                        } catch (e) {
                          err = friendlyErrorMessage(e, hi: s.hi);
                        } finally {
                          if (ctx.mounted) setModalState(() => saving = false);
                        }
                        if (!ctx.mounted) return;
                        if (err != null) {
                          setModalState(() => inlineError = err!);
                        } else {
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(existing == null ? s.msgExpenseAdded : s.msgExpenseUpdated),
                            ),
                          );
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
                  onPressed: saving
                      ? null
                      : () async {
                          final confirmed = await showDialog<bool>(
                            context: ctx,
                            builder: (dCtx) => AlertDialog(
                              backgroundColor: SplitNowColors.surface,
                              title: Text(s.confirmDeleteExpenseTitle),
                              content: Text(s.confirmDeleteExpenseBody(existing.title)),
                              actions: [
                                TextButton(onPressed: () => Navigator.pop(dCtx, false), child: Text(s.cancel)),
                                ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: SplitNowColors.danger,
                                    minimumSize: const Size(92, 40),
                                  ),
                                  onPressed: () => Navigator.pop(dCtx, true),
                                  child: Text(s.delete),
                                ),
                              ],
                            ),
                          );
                          if (confirmed != true || !ctx.mounted) return;
                          setModalState(() {
                            saving = true;
                            inlineError = '';
                          });
                          String? err;
                          try {
                            err = await store.deleteExpense(g, existing);
                          } catch (e) {
                            err = friendlyErrorMessage(e, hi: s.hi);
                          } finally {
                            if (ctx.mounted) setModalState(() => saving = false);
                          }
                          if (!ctx.mounted) return;
                          if (err != null) {
                            setModalState(() => inlineError = err!);
                          } else {
                            Navigator.pop(ctx);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(s.msgExpenseDeleted)),
                            );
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
