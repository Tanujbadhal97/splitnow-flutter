import 'package:flutter/material.dart';

import '../i18n/strings.dart';
import '../services/platform_intent.dart';
import '../services/splitnow_store.dart';
import '../theme/splitnow_theme.dart';
import 'account_tab.dart';
import 'activity_tab.dart';
import 'expense_sheet.dart';
import 'friends_tab.dart';
import 'groups_tab.dart';

class HomeShell extends StatefulWidget {
  final SplitNowStore store;
  const HomeShell({super.key, required this.store});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    widget.store.addListener(_checkLinkNotice);
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkLinkNotice());
  }

  @override
  void dispose() {
    widget.store.removeListener(_checkLinkNotice);
    super.dispose();
  }

  void _checkLinkNotice() {
    final msg = widget.store.consumeLinkNotice();
    if (msg != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  Future<void> _quickScanQr() async {
    final s = S(widget.store.lang);
    final scan = await PlatformIntent.scanQr();
    if (!mounted || scan.cancelled) return;
    if (scan.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(scan.error!)));
      return;
    }
    final err = await widget.store.joinGroupByCode(scan.value ?? '');
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(err ?? s.msgJoinedGroup)),
    );
    if (err == null) setState(() => _index = 0);
  }

  @override
  Widget build(BuildContext context) {
    final s = S(widget.store.lang);
    final titles = [s.navGroups, s.navFriends, s.navActivity, s.navAccount];

    final pages = [
      GroupsTab(store: widget.store),
      FriendsTab(store: widget.store),
      ActivityTab(store: widget.store),
      AccountTab(store: widget.store),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const SplitNowLogo(size: 30),
            const SizedBox(width: 10),
            Text(titles[_index]),
          ],
        ),
        actions: [
          if (widget.store.syncing)
            const Padding(
              padding: EdgeInsets.only(right: 8),
              child: Center(
                child: SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2, color: SplitNowColors.mint),
                ),
              ),
            ),
          IconButton(
            tooltip: s.scanQrCode,
            icon: const Icon(Icons.qr_code_scanner_rounded, size: 21, color: SplitNowColors.mint),
            onPressed: _quickScanQr,
          ),
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh_rounded, size: 21),
            onPressed: widget.store.loadAllData,
          ),
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: OutlinedButton(
              onPressed: widget.store.toggleLanguage,
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                minimumSize: Size.zero,
              ),
              child: Text(widget.store.lang == 'en' ? 'हिंदी' : 'EN', style: const TextStyle(fontSize: 12)),
            ),
          ),
        ],
      ),
      floatingActionButton: (_index != 3 && widget.store.groups.isNotEmpty)
          ? FloatingActionButton.extended(
              backgroundColor: SplitNowColors.primary,
              foregroundColor: Colors.white,
              onPressed: () => openSplitNowExpenseSheet(context, store: widget.store),
              icon: const Icon(Icons.add_rounded),
              label: Text(s.addExpense, style: const TextStyle(fontWeight: FontWeight.w700)),
            )
          : null,
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        backgroundColor: SplitNowColors.surface,
        indicatorColor: SplitNowColors.primary.withValues(alpha: 0.24),
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.groups_outlined),
            selectedIcon: const Icon(Icons.groups_rounded, color: SplitNowColors.primaryLight),
            label: s.navGroups,
          ),
          NavigationDestination(
            icon: const Icon(Icons.people_outline_rounded),
            selectedIcon: const Icon(Icons.people_rounded, color: SplitNowColors.primaryLight),
            label: s.navFriends,
          ),
          NavigationDestination(
            icon: const Icon(Icons.receipt_long_outlined),
            selectedIcon: const Icon(Icons.receipt_long_rounded, color: SplitNowColors.primaryLight),
            label: s.navActivity,
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outline_rounded),
            selectedIcon: const Icon(Icons.person_rounded, color: SplitNowColors.primaryLight),
            label: s.navAccount,
          ),
        ],
      ),
    );
  }
}
