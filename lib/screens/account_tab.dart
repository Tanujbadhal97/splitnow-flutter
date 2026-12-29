import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../calc/split_calc.dart';
import '../i18n/strings.dart';
import '../services/splitnow_store.dart';
import '../theme/splitnow_theme.dart';

class AccountTab extends StatefulWidget {
  final SplitNowStore store;
  const AccountTab({super.key, required this.store});

  @override
  State<AccountTab> createState() => _AccountTabState();
}

class _AccountTabState extends State<AccountTab> {
  bool _editingPhone = false;
  bool _editingUpi = false;
  final _phoneCtrl = TextEditingController();
  final _upiCtrl = TextEditingController();
  final _deleteCtrl = TextEditingController();

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _upiCtrl.dispose();
    _deleteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = S(widget.store.lang);
    final profile = widget.store.userProfile;
    final phone = normalizePhone(profile?.phone ?? '');
    final upi = (profile?.upiId ?? '').trim();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                MemberAvatar(
                  name: profile?.displayName ?? 'S',
                  colorHex: '#7C5CFF',
                  radius: 26,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        profile?.displayName ?? 'SplitNow',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.store.formattedAccountHandle,
                        style: const TextStyle(color: SplitNowColors.muted, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        // Phone card with Saved pill + Edit/Cancel
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.phoneLabel, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                const SizedBox(height: 8),
                if (phone.length == 10 && !_editingPhone)
                  Row(
                    children: [
                      Text(formatPhone(phone), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                      const SizedBox(width: 8),
                      _SavedBadge(label: s.saved),
                      const Spacer(),
                      OutlinedButton(
                        onPressed: () {
                          _phoneCtrl.text = phone;
                          setState(() => _editingPhone = true);
                        },
                        child: Text(s.edit),
                      ),
                    ],
                  )
                else ...[
                  TextField(
                    controller: _phoneCtrl,
                    keyboardType: TextInputType.phone,
                    maxLength: 10,
                    decoration: InputDecoration(
                      prefixText: '+91 ',
                      hintText: s.mobileNumber,
                      counterText: '',
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(minimumSize: const Size(100, 40)),
                        onPressed: () async {
                          final digits = normalizePhone(_phoneCtrl.text);
                          if (digits.length != 10) {
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.errBadPhone)));
                            return;
                          }
                          await widget.store.updateUserPrivate({'phone': digits});
                          if (!mounted) return;
                          setState(() => _editingPhone = false);
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Phone saved!')));
                        },
                        child: Text(s.save),
                      ),
                      if (phone.length == 10) ...[
                        const SizedBox(width: 8),
                        OutlinedButton(
                          onPressed: () => setState(() => _editingPhone = false),
                          child: Text(s.cancel),
                        ),
                      ],
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        // UPI card with Saved pill + Edit/Cancel
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.upiLabel, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                const SizedBox(height: 8),
                if (upi.isNotEmpty && !_editingUpi)
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          upi,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _SavedBadge(label: s.saved),
                      const SizedBox(width: 8),
                      OutlinedButton(
                        onPressed: () {
                          _upiCtrl.text = upi;
                          setState(() => _editingUpi = true);
                        },
                        child: Text(s.edit),
                      ),
                    ],
                  )
                else ...[
                  TextField(
                    controller: _upiCtrl,
                    decoration: const InputDecoration(hintText: 'yourname@upi'),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(minimumSize: const Size(100, 40)),
                        onPressed: () async {
                          final val = _upiCtrl.text.trim();
                          if (!isValidUpiId(val)) {
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.errBadUpi)));
                            return;
                          }
                          await widget.store.updateUserPrivate({'upiId': val});
                          if (!mounted) return;
                          setState(() => _editingUpi = false);
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('UPI ID saved!')));
                        },
                        child: Text(s.save),
                      ),
                      if (upi.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        OutlinedButton(
                          onPressed: () => setState(() => _editingUpi = false),
                          child: Text(s.cancel),
                        ),
                      ],
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        // Language & summary
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.language_rounded, color: SplitNowColors.primaryLight),
                title: Text(s.language),
                trailing: OutlinedButton(
                  onPressed: widget.store.toggleLanguage,
                  child: Text(widget.store.lang == 'en' ? 'हिंदी' : 'English'),
                ),
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.copy_all_rounded, color: SplitNowColors.mint),
                title: Text(s.copySummary),
                onTap: () {
                  final lines = <String>['SplitNow Summary'];
                  for (final g in widget.store.groups) {
                    final st = computeGroupStats(g);
                    lines.add('${g.name}: ${formatMoney(st.totalSpendPaise, g.currency)}');
                  }
                  Clipboard.setData(ClipboardData(text: lines.join('\n')));
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Summary copied')));
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        // Danger zone: Delete account
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  s.deleteAccount,
                  style: const TextStyle(color: SplitNowColors.danger, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _deleteCtrl,
                  decoration: const InputDecoration(hintText: 'Type DELETE to confirm'),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: SplitNowColors.danger,
                    side: const BorderSide(color: SplitNowColors.danger),
                    minimumSize: const Size.fromHeight(44),
                  ),
                  onPressed: () async {
                    if (_deleteCtrl.text.trim().toUpperCase() != 'DELETE') {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Type DELETE to confirm.')),
                      );
                      return;
                    }
                    final err = await widget.store.deleteMyAccount();
                    if (err != null && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
                    }
                  },
                  child: Text(s.deleteAccount),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(46)),
          onPressed: widget.store.signOut,
          icon: const Icon(Icons.logout_rounded, size: 18),
          label: Text(s.logOut),
        ),
      ],
    );
  }
}

class _SavedBadge extends StatelessWidget {
  final String label;
  const _SavedBadge({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: SplitNowColors.mint.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: SplitNowColors.mint.withValues(alpha: 0.45)),
      ),
      child: Text(
        '✓ $label',
        style: const TextStyle(color: SplitNowColors.mint, fontSize: 11, fontWeight: FontWeight.w800),
      ),
    );
  }
}
