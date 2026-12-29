import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:splitnow_flutter/i18n/strings.dart';
import 'package:splitnow_flutter/models/models.dart';
import 'package:splitnow_flutter/screens/activity_tab.dart';
import 'package:splitnow_flutter/screens/auth_screen.dart';
import 'package:splitnow_flutter/screens/expense_sheet.dart';
import 'package:splitnow_flutter/screens/group_detail_screen.dart';
import 'package:splitnow_flutter/screens/home_shell.dart';
import 'package:splitnow_flutter/services/splitnow_store.dart';
import 'package:splitnow_flutter/theme/splitnow_theme.dart';

GroupModel _sampleInrGroup() {
  return const GroupModel(
    id: 'g_goa',
    ownerId: 'u_tanuj',
    inviteCode: 'SN-GOA123',
    name: 'Goa Trip',
    theme: 'trip',
    currency: 'INR',
    memberUids: ['u_tanuj'],
    members: [
      GroupMember(id: 'm1', name: 'Tanuj', phone: '9876543210', uid: 'u_tanuj'),
      GroupMember(id: 'm2', name: 'Rahul', phone: '9876543211'),
      GroupMember(id: 'm3', name: 'Ishita', phone: '9876543212'),
    ],
    expenses: [
      ExpenseItem(
        id: 'e1',
        groupId: 'g_goa',
        title: 'Hotel Stay',
        amountPaise: 30000,
        category: 'stay',
        date: '2026-12-28',
        payers: [ExpensePayer(memberId: 'm1', amountPaise: 30000)],
        splitMode: 'equal',
        splits: [
          ExpenseSplit(memberId: 'm1', amountPaise: 10000, value: 1),
          ExpenseSplit(memberId: 'm2', amountPaise: 10000, value: 1),
          ExpenseSplit(memberId: 'm3', amountPaise: 10000, value: 1),
        ],
      ),
    ],
    settlements: [
      SettlementItem(
        id: 's1',
        groupId: 'g_goa',
        fromId: 'm3',
        toId: 'm1',
        amountPaise: 5000,
        date: '2026-12-29',
        note: 'UPI',
      ),
    ],
  );
}

GroupModel _sampleJpyGroup() {
  return const GroupModel(
    id: 'g_tokyo',
    ownerId: 'u_tanuj',
    inviteCode: 'SN-TYO123',
    name: 'Tokyo Trip',
    theme: 'trip',
    currency: 'JPY',
    memberUids: ['u_tanuj'],
    members: [
      GroupMember(id: 'm1', name: 'Tanuj', uid: 'u_tanuj'),
      GroupMember(id: 'm2', name: 'Rahul'),
      GroupMember(id: 'm3', name: 'Ishita'),
    ],
  );
}

void main() {
  testWidgets('AuthScreen switches tabs, toggles Hindi, and validates empty inputs', (tester) async {
    final store = SplitNowStore();
    await tester.pumpWidget(
      MaterialApp(
        theme: buildSplitNowTheme(),
        home: ListenableBuilder(
          listenable: store,
          builder: (_, __) => AuthScreen(store: store),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sign in'), findsWidgets);
    expect(find.text('Create account'), findsOneWidget);

    // Switch to Create account tab
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();
    expect(find.text('Full name'), findsOneWidget);

    // Submit empty signup form -> shows validation banner
    final createBtn = find.widgetWithText(ElevatedButton, 'Create account');
    await tester.ensureVisible(createBtn);
    await tester.tap(createBtn);
    await tester.pumpAndSettle();
    expect(find.text(const S('en').errNeedName), findsOneWidget);

    // Toggle language to Hindi
    await tester.ensureVisible(find.text('हिंदी'));
    await tester.tap(find.text('हिंदी'));
    await tester.pumpAndSettle();
    expect(find.text(const S('hi').tabSignIn), findsOneWidget);
    expect(find.text(const S('hi').tabCreateAccount), findsWidgets);

    store.dispose();
  });

  testWidgets('Expense sheet validates title/amount and shows accurate INR and JPY split ranges', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final store = SplitNowStore();
    final inrGroup = _sampleInrGroup();
    store.debugSeedForTest(uid: 'u_tanuj', seedGroups: [inrGroup, _sampleJpyGroup()]);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildSplitNowTheme(),
        home: Scaffold(
          body: Builder(
            builder: (context) => Column(
              children: [
                ElevatedButton(
                  onPressed: () => openSplitNowExpenseSheet(
                    context,
                    store: store,
                    initialGroup: inrGroup,
                  ),
                  child: const Text('Open INR'),
                ),
                ElevatedButton(
                  onPressed: () => openSplitNowExpenseSheet(
                    context,
                    store: store,
                    initialGroup: _sampleJpyGroup(),
                  ),
                  child: const Text('Open JPY'),
                ),
                ElevatedButton(
                  onPressed: () => openSplitNowExpenseSheet(
                    context,
                    store: store,
                    initialGroup: inrGroup,
                    existing: inrGroup.expenses.first,
                  ),
                  child: const Text('Edit Existing'),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    // Open INR add expense sheet
    await tester.tap(find.text('Open INR'));
    await tester.pumpAndSettle();

    final sheetScroll = find.descendant(
      of: find.byType(ListView).first,
      matching: find.byType(Scrollable),
    ).first;

    // Tap Save with empty title -> inline error
    final saveBtn = find.widgetWithText(ElevatedButton, 'Save');
    await tester.scrollUntilVisible(saveBtn, 250, scrollable: sheetScroll);
    await tester.tap(saveBtn);
    await tester.pumpAndSettle();
    expect(find.text(const S('en').msgNeedTitle), findsOneWidget);

    // Scroll back to top, enter title, leave amount empty -> inline error
    final titleField = find.widgetWithText(TextField, 'Title');
    await tester.scrollUntilVisible(titleField, -250, scrollable: sheetScroll);
    await tester.enterText(titleField, 'Cab ride');
    await tester.scrollUntilVisible(saveBtn, 250, scrollable: sheetScroll);
    await tester.tap(saveBtn);
    await tester.pumpAndSettle();
    expect(find.text(const S('en').msgNeedAmount), findsOneWidget);

    // Scroll back to top, enter ₹100 across 3 equal members -> range ₹33.33–₹33.34 each
    final amtField = find.widgetWithText(TextField, 'Amount (₹)');
    await tester.scrollUntilVisible(amtField, -250, scrollable: sheetScroll);
    await tester.enterText(amtField, '100');
    await tester.pumpAndSettle();
    expect(find.text('₹33.33–₹33.34 each'), findsOneWidget);

    // Close sheet cleanly (scroll top first so close icon is hittable)
    await tester.scrollUntilVisible(find.byTooltip('Cancel'), -250, scrollable: sheetScroll);
    await tester.tap(find.byTooltip('Cancel'));
    await tester.pumpAndSettle();

    // Open JPY sheet and verify ¥33–¥34 each
    await tester.tap(find.text('Open JPY'));
    await tester.pumpAndSettle();
    final jpyAmtField = find.widgetWithText(TextField, 'Amount (¥)');
    await tester.enterText(jpyAmtField, '100');
    await tester.pumpAndSettle();
    expect(find.text('¥33–¥34 each'), findsOneWidget);

    // Close and open existing expense -> Delete shows confirmation dialog
    await tester.tap(find.byTooltip('Cancel'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit Existing'));
    await tester.pumpAndSettle();

    final editScroll = find.descendant(
      of: find.byType(ListView).first,
      matching: find.byType(Scrollable),
    ).first;
    final delBtn = find.widgetWithText(OutlinedButton, 'Delete');
    await tester.scrollUntilVisible(delBtn, 250, scrollable: editScroll);
    await tester.tap(delBtn);
    await tester.pumpAndSettle();
    expect(find.text(const S('en').confirmDeleteExpenseTitle), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    store.dispose();
  });

  testWidgets('GroupDetailScreen shows Outstanding, Settle validation, and revoke/remove/merge confirmations', (tester) async {
    final store = SplitNowStore();
    final g = _sampleInrGroup();
    store.debugSeedForTest(
      uid: 'u_tanuj',
      displayName: 'Tanuj',
      seedGroups: [
        GroupModel(
          id: g.id,
          ownerId: g.ownerId,
          inviteCode: g.inviteCode,
          name: g.name,
          theme: g.theme,
          currency: g.currency,
          memberUids: g.memberUids,
          members: [
            ...g.members,
            const GroupMember(id: 'm4', name: 'Unused Guest'),
          ],
          expenses: g.expenses,
          settlements: g.settlements,
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: buildSplitNowTheme(),
        home: GroupDetailScreen(store: store, groupId: g.id),
      ),
    );
    await tester.pumpAndSettle();

    final detailScroll = find.descendant(
      of: find.byType(ListView).first,
      matching: find.byType(Scrollable),
    ).first;

    expect(find.text('Outstanding'), findsOneWidget);
    expect(find.text('Who owes whom'), findsOneWidget);

    // Revoke confirmation dialog (top)
    final revokeBtn = find.widgetWithText(OutlinedButton, 'Revoke');
    await tester.scrollUntilVisible(revokeBtn, 150, scrollable: detailScroll);
    await tester.tap(revokeBtn);
    await tester.pumpAndSettle();
    expect(find.text(const S('en').confirmRevokeTitle), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    // Settle dialog validates 0 amount (middle-top)
    final settleBtn = find.widgetWithText(ElevatedButton, 'Settle').first;
    await tester.scrollUntilVisible(settleBtn, 200, scrollable: detailScroll);
    await tester.tap(settleBtn);
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Amount'), '0');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Save'));
    await tester.pumpAndSettle();
    expect(find.text(const S('en').msgEnterValidAmount), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    // Merge into… picker -> confirmation dialog (Rahul)
    final mergeBtn = find.widgetWithText(OutlinedButton, 'Merge into…').first;
    await tester.scrollUntilVisible(mergeBtn, 200, scrollable: detailScroll);
    await tester.tap(mergeBtn);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ishita').last);
    await tester.pumpAndSettle();
    expect(find.text(const S('en').confirmMergeTitle), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    // Remove confirmation dialog on unused member (bottom)
    final removeBtn = find.widgetWithText(OutlinedButton, 'Remove');
    await tester.scrollUntilVisible(removeBtn, 200, scrollable: detailScroll);
    await tester.tap(removeBtn);
    await tester.pumpAndSettle();
    expect(find.text(const S('en').confirmRemoveMemberTitle), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    store.dispose();
  });

  testWidgets('ActivityTab renders 2 tabs, dropdown filters, search, clear, and undo confirm', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final store = SplitNowStore();
    store.debugSeedForTest(uid: 'u_tanuj', seedGroups: [_sampleInrGroup(), _sampleJpyGroup()]);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildSplitNowTheme(),
        home: Scaffold(body: ActivityTab(store: store)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('All activity'), findsOneWidget);
    expect(find.text('Settlements'), findsOneWidget);
    expect(find.byKey(const Key('activity_group_dropdown')), findsOneWidget);
    expect(find.byKey(const Key('activity_category_dropdown')), findsOneWidget);
    expect(find.text('Hotel Stay'), findsOneWidget);
    expect(find.text('Ishita → Tanuj'), findsOneWidget);

    // Switch to Settlements tab -> Category dropdown hidden, only settlement shown
    await tester.tap(find.text('Settlements'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('activity_category_dropdown')), findsNothing);
    expect(find.text('Hotel Stay'), findsNothing);
    expect(find.text('Ishita → Tanuj'), findsOneWidget);

    // Clear resets back to All activity
    await tester.tap(find.text('Clear'));
    await tester.pumpAndSettle();
    expect(find.text('Hotel Stay'), findsOneWidget);

    // Search filters down to settlement only
    await tester.enterText(find.byType(TextField).first, 'Ishita');
    await tester.pumpAndSettle();
    expect(find.text('Hotel Stay'), findsNothing);
    expect(find.text('Ishita → Tanuj'), findsOneWidget);

    // Tapping settlement opens Undo confirmation dialog
    await tester.tap(find.text('Ishita → Tanuj'));
    await tester.pumpAndSettle();
    expect(find.text('Undo?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    store.dispose();
  });

  testWidgets('HomeShell shows context-aware FABs, settled toggle, activity badge, and Camera/Gallery QR sheet', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final store = SplitNowStore();
    store.debugSeedForTest(
      uid: 'u_tanuj',
      displayName: 'Tanuj',
      seedGroups: [_sampleInrGroup(), _sampleJpyGroup()],
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: buildSplitNowTheme(),
        home: HomeShell(store: store),
      ),
    );
    await tester.pumpAndSettle();

    // Groups tab: web-parity Overall outstanding + active group + collapsed settled group
    expect(find.text('Overall, outstanding'), findsOneWidget);
    expect(find.text('Goa Trip'), findsOneWidget);
    expect(find.text('Tokyo Trip'), findsNothing);
    expect(find.text('Show 1 settled-up group'), findsOneWidget);
    expect(find.byKey(const Key('fab_add_expense')), findsOneWidget);
    // Activity badge shows 2 (1 expense + 1 settlement)
    expect(find.text('2'), findsOneWidget);

    // Tap Show 1 settled-up group -> reveals Tokyo Trip
    await tester.tap(find.text('Show 1 settled-up group'));
    await tester.pumpAndSettle();
    expect(find.text('Tokyo Trip'), findsOneWidget);

    // Friends tab -> shows Add friend FAB (NOT Add expense)
    await tester.tap(find.text('Friends'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('fab_add_friend')), findsOneWidget);
    expect(find.byKey(const Key('fab_add_expense')), findsNothing);

    // Activity tab -> shows Add expense FAB
    await tester.tap(find.text('Activity'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('fab_add_expense')), findsOneWidget);

    // Account tab -> no FAB
    await tester.tap(find.text('Account'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('fab_add_expense')), findsNothing);
    expect(find.byKey(const Key('fab_add_friend')), findsNothing);

    // Top-right QR scanner button -> opens Join sheet with both Camera and Gallery options
    await tester.tap(find.byTooltip('Scan QR code'));
    await tester.pumpAndSettle();
    expect(find.text('Camera'), findsOneWidget);
    expect(find.text('Gallery'), findsOneWidget);
    await tester.tap(find.byTooltip('Cancel'));
    await tester.pumpAndSettle();

    store.dispose();
  });
}
