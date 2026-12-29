import 'package:flutter/material.dart';

import '../calc/split_calc.dart';
import '../i18n/strings.dart';
import '../models/models.dart';
import '../services/splitnow_store.dart';
import '../theme/splitnow_theme.dart';

/// Shared Add Friend bottom sheet used from both the Friends tab FAB
/// (with a Group selector when multiple groups exist) and GroupDetailScreen.
Future<void> openSplitNowAddFriendSheet(
  BuildContext context, {
  required SplitNowStore store,
  GroupModel? initialGroup,
}) async {
  final s = S(store.lang);
  if (store.groups.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(s.msgNeedGroupForFriend)),
    );
    return;
  }

  GroupModel selectedGroup = initialGroup ?? store.groups.first;
  final nameCtrl = TextEditingController();
  final phoneCtrl = TextEditingController();
  final emailCtrl = TextEditingController();
  bool saving = false;
  String inlineError = '';

  await showModalBottomSheet<void>(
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
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      s.addFriend,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                    ),
                  ),
                  IconButton(
                    tooltip: s.cancel,
                    icon: const Icon(Icons.close_rounded, color: SplitNowColors.muted),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              if (initialGroup == null && store.groups.length > 1) ...[
                const SizedBox(height: 6),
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
                    final next = store.groups.firstWhere(
                      (x) => x.id == gid,
                      orElse: () => selectedGroup,
                    );
                    setModalState(() {
                      selectedGroup = next;
                      inlineError = '';
                    });
                  },
                ),
                const SizedBox(height: 10),
              ] else
                const SizedBox(height: 8),
              TextField(
                controller: nameCtrl,
                textCapitalization: TextCapitalization.words,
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
                      child: Text(
                        '+91',
                        style: TextStyle(color: SplitNowColors.muted, fontWeight: FontWeight.w700),
                      ),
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
                    style: const TextStyle(
                      color: SplitNowColors.amber,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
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
                        final g = selectedGroup;
                        final c = SplitNowColors.chartPalette[
                            g.members.length % SplitNowColors.chartPalette.length];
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
    ),
  );
  nameCtrl.dispose();
  phoneCtrl.dispose();
  emailCtrl.dispose();
}
