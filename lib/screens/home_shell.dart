import 'package:flutter/material.dart';

import '../i18n/strings.dart';
import '../services/splitnow_store.dart';
import '../theme/splitnow_theme.dart';
import 'account_tab.dart';
import 'activity_tab.dart';
import 'add_friend_sheet.dart';
import 'expense_sheet.dart';
import 'friends_tab.dart';
import 'groups_tab.dart';
import 'join_sheet.dart';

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
    final joined = await openSplitNowJoinSheet(context, store: widget.store);
    if (joined && mounted) {
      setState(() => _index = 0);
    }
  }

  int get _totalActivityCount => widget.store.groups
      .fold<int>(0, (sum, g) => sum + g.expenses.length + g.settlements.length);

  Widget? _buildFab(S s) {
    if (_index == 1) {
      return FloatingActionButton.extended(
        key: const Key('fab_add_friend'),
        backgroundColor: SplitNowColors.mint,
        foregroundColor: const Color(0xFF06231C),
        onPressed: () => openSplitNowAddFriendSheet(context, store: widget.store),
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: Text(s.addFriend, style: const TextStyle(fontWeight: FontWeight.w800)),
      );
    }
    if ((_index == 0 || _index == 2) && widget.store.groups.isNotEmpty) {
      return FloatingActionButton.extended(
        key: const Key('fab_add_expense'),
        backgroundColor: SplitNowColors.primary,
        foregroundColor: Colors.white,
        onPressed: () => openSplitNowExpenseSheet(context, store: widget.store),
        icon: const Icon(Icons.add_rounded),
        label: Text(s.addExpense, style: const TextStyle(fontWeight: FontWeight.w700)),
      );
    }
    return null;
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
            tooltip: s.refresh,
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
      floatingActionButton: _buildFab(s),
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
            icon: Badge(
              isLabelVisible: _totalActivityCount > 0,
              backgroundColor: SplitNowColors.amber,
              textColor: const Color(0xFF1F120A),
              label: Text(
                '$_totalActivityCount',
                style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900),
              ),
              child: const Icon(Icons.receipt_long_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: _totalActivityCount > 0,
              backgroundColor: SplitNowColors.amber,
              textColor: const Color(0xFF1F120A),
              label: Text(
                '$_totalActivityCount',
                style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900),
              ),
              child: const Icon(Icons.receipt_long_rounded, color: SplitNowColors.primaryLight),
            ),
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
