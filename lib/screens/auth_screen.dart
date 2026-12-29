import 'package:flutter/material.dart';

import '../i18n/strings.dart';
import '../services/splitnow_store.dart';
import '../theme/splitnow_theme.dart';

class AuthScreen extends StatefulWidget {
  final SplitNowStore store;
  const AuthScreen({super.key, required this.store});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool _isSignIn = true;
  bool _hideLoginPw = true;
  bool _hideSignupPw = true;
  String _error = '';

  final _loginPhoneCtrl = TextEditingController();
  final _loginPwCtrl = TextEditingController();
  final _signupNameCtrl = TextEditingController();
  final _signupPhoneCtrl = TextEditingController();
  final _signupPwCtrl = TextEditingController();

  @override
  void dispose() {
    _loginPhoneCtrl.dispose();
    _loginPwCtrl.dispose();
    _signupNameCtrl.dispose();
    _signupPhoneCtrl.dispose();
    _signupPwCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _error = '');
    String? err;
    if (_isSignIn) {
      err = await widget.store.signInWithIdentifier(
        identifier: _loginPhoneCtrl.text,
        password: _loginPwCtrl.text,
      );
    } else {
      err = await widget.store.signUpWithPhone(
        fullName: _signupNameCtrl.text,
        rawPhone: _signupPhoneCtrl.text,
        password: _signupPwCtrl.text,
      );
    }
    if (err != null && mounted) {
      setState(() => _error = err!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S(widget.store.lang);
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: SplitNowColors.mint,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'SplitNow',
                        style: TextStyle(
                          color: SplitNowColors.primaryLight,
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                  OutlinedButton(
                    onPressed: widget.store.toggleLanguage,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      minimumSize: Size.zero,
                    ),
                    child: Text(widget.store.lang == 'en' ? 'हिंदी' : 'EN'),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              const SplitNowLogo(size: 74),
              const SizedBox(height: 16),
              const Text(
                'SplitNow',
                style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900, letterSpacing: -0.5),
              ),
              const SizedBox(height: 8),
              Text(
                s.tagline,
                textAlign: TextAlign.center,
                style: const TextStyle(color: SplitNowColors.muted, fontSize: 14, height: 1.4),
              ),
              const SizedBox(height: 24),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: SplitNowColors.bg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: SplitNowColors.border),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: _TabPill(
                                label: s.tabSignIn,
                                active: _isSignIn,
                                onTap: () => setState(() {
                                  _isSignIn = true;
                                  _error = '';
                                }),
                              ),
                            ),
                            Expanded(
                              child: _TabPill(
                                label: s.tabCreateAccount,
                                active: !_isSignIn,
                                onTap: () => setState(() {
                                  _isSignIn = false;
                                  _error = '';
                                }),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (_isSignIn) ...[
                        _PhoneInput(
                          controller: _loginPhoneCtrl,
                          hintText: s.mobileNumber,
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _loginPwCtrl,
                          obscureText: _hideLoginPw,
                          decoration: InputDecoration(
                            hintText: s.password,
                            suffixIcon: IconButton(
                              icon: Icon(
                                _hideLoginPw ? Icons.visibility_rounded : Icons.visibility_off_rounded,
                                size: 20,
                                color: SplitNowColors.muted,
                              ),
                              onPressed: () => setState(() => _hideLoginPw = !_hideLoginPw),
                            ),
                          ),
                        ),
                      ] else ...[
                        TextField(
                          controller: _signupNameCtrl,
                          textCapitalization: TextCapitalization.words,
                          decoration: InputDecoration(hintText: s.fullName),
                        ),
                        const SizedBox(height: 12),
                        _PhoneInput(
                          controller: _signupPhoneCtrl,
                          hintText: s.mobileNumber,
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _signupPwCtrl,
                          obscureText: _hideSignupPw,
                          decoration: InputDecoration(
                            hintText: s.passwordMin,
                            suffixIcon: IconButton(
                              icon: Icon(
                                _hideSignupPw ? Icons.visibility_rounded : Icons.visibility_off_rounded,
                                size: 20,
                                color: SplitNowColors.muted,
                              ),
                              onPressed: () => setState(() => _hideSignupPw = !_hideSignupPw),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          s.recoveryHint,
                          style: const TextStyle(color: SplitNowColors.muted, fontSize: 12, height: 1.35),
                        ),
                      ],
                      if (_error.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: SplitNowColors.amber.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(11),
                            border: Border.all(color: SplitNowColors.amber.withValues(alpha: 0.45)),
                          ),
                          child: Text(
                            _error,
                            style: const TextStyle(
                              color: SplitNowColors.amber,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: widget.store.busy ? null : _submit,
                        child: widget.store.busy
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                              )
                            : Text(_isSignIn ? s.signInBtn : s.createAccountBtn),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 18,
                children: [
                  TextButton(
                    onPressed: () => _showLegalDialog(context, s.privacy,
                        'SplitNow stores your name, optional phone number, optional UPI ID, groups, expenses, and settlements strictly inside your SplitNow Firebase database (dappled-tine-ctpdm). You can permanently delete your account and data anytime inside the Account tab.'),
                    child: Text(s.privacy, style: const TextStyle(color: SplitNowColors.muted, fontSize: 12)),
                  ),
                  TextButton(
                    onPressed: () => _showLegalDialog(context, s.terms,
                        'SplitNow helps friends track shared expenses and settle up accurately using integer-paise math. Invite links expire and can be rotated or revoked by group owners.'),
                    child: Text(s.terms, style: const TextStyle(color: SplitNowColors.muted, fontSize: 12)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showLegalDialog(BuildContext context, String title, String body) {
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: SplitNowColors.surface,
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
        content: Text(body, style: const TextStyle(color: SplitNowColors.muted, height: 1.45)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK')),
        ],
      ),
    );
  }
}

class _TabPill extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;
  const _TabPill({required this.label, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: active ? SplitNowColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 13.5,
            color: active ? Colors.white : SplitNowColors.muted,
          ),
        ),
      ),
    );
  }
}

class _PhoneInput extends StatelessWidget {
  final TextEditingController controller;
  final String hintText;
  const _PhoneInput({required this.controller, required this.hintText});

  @override
  Widget build(BuildContext context) {
    return Container(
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
          Container(width: 1, height: 24, color: SplitNowColors.border),
          Expanded(
            child: TextField(
              controller: controller,
              keyboardType: TextInputType.phone,
              maxLength: 10,
              decoration: InputDecoration(
                hintText: hintText,
                counterText: '',
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
