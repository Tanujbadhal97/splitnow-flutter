import 'dart:io';

import '../lib/calc/split_calc.dart';
import '../lib/models/models.dart';

int passed = 0;
int failed = 0;

void test(String name, void Function() body) {
  try {
    body();
    passed++;
    stdout.writeln('PASS: $name');
  } catch (e) {
    failed++;
    stdout.writeln('FAIL: $name -> $e');
  }
}

void expect(Object? actual, Object? expected, [String msg = '']) {
  if (actual != expected) {
    throw StateError('Expected $expected, got $actual ${msg.isEmpty ? '' : '($msg)'}');
  }
}

void main() {
  test('toPaise handles integers, decimals, commas, currency symbols, and invalid input safely', () {
    expect(toPaise('100'), 10000);
    expect(toPaise('12.34'), 1234);
    expect(toPaise('1,250.50'), 125050);
    expect(toPaise('₹500'), 50000);
    expect(toPaise('0.01'), 1);
    expect(toPaise('-5'), 0);
    expect(toPaise('abc'), 0);
  });

  test('allocateByWeights distributes leftover paisa to earliest members on tie', () {
    final alloc = allocateByWeights(100, const [
      WeightItem(memberId: 'a', weight: 1),
      WeightItem(memberId: 'b', weight: 1),
      WeightItem(memberId: 'c', weight: 1),
    ]);
    expect(alloc[0].amountPaise, 34);
    expect(alloc[1].amountPaise, 33);
    expect(alloc[2].amountPaise, 33);
    expect(alloc.fold<int>(0, (s, x) => s + x.amountPaise), 100);
  });

  test('allocateByWeights uses largest fractional remainder before tie-break', () {
    final alloc = allocateByWeights(100, const [
      WeightItem(memberId: 'a', weight: 1),
      WeightItem(memberId: 'b', weight: 2),
      WeightItem(memberId: 'c', weight: 2),
    ]);
    expect(alloc.fold<int>(0, (s, x) => s + x.amountPaise), 100);
    expect(alloc[0].amountPaise, 20);
    expect(alloc[1].amountPaise, 40);
    expect(alloc[2].amountPaise, 40);
  });

  test('computeSplitsForMode validates equal, exact, percent, and shares', () {
    final eq = computeSplitsForMode('equal', 1000, ['a', 'b', 'c']);
    expect(eq.valid, true);
    expect(eq.splits.fold<int>(0, (s, x) => s + x.amountPaise), 1000);

    final exBad = computeSplitsForMode('exact', 1000, ['a', 'b'],
        customValues: {'a': '4', 'b': '5'});
    expect(exBad.valid, false);
    expect(exBad.diffPaise, 100);

    final exOk = computeSplitsForMode('exact', 1000, ['a', 'b'],
        customValues: {'a': '4', 'b': '6'});
    expect(exOk.valid, true);

    final pctOk = computeSplitsForMode('percent', 1000, ['a', 'b'],
        customValues: {'a': '25', 'b': '75'});
    expect(pctOk.valid, true);
    expect(pctOk.splits[0].amountPaise, 250);
    expect(pctOk.splits[1].amountPaise, 750);

    final shOk = computeSplitsForMode('shares', 900, ['a', 'b'],
        customValues: {'a': '1', 'b': '2'});
    expect(shOk.valid, true);
    expect(shOk.splits[0].amountPaise, 300);
    expect(shOk.splits[1].amountPaise, 600);
  });

  test('computeGroupStats preserves zero-sum net invariant with settlements', () {
    const g = GroupModel(
      id: 'g1',
      ownerId: 'u1',
      inviteCode: 'SN-ABCDEF',
      name: 'Goa',
      memberUids: const ['u1'],
      members: const [
        GroupMember(id: 'a', name: 'A'),
        GroupMember(id: 'b', name: 'B'),
        GroupMember(id: 'c', name: 'C'),
      ],
      expenses: const [
        ExpenseItem(
          id: 'e1',
          groupId: 'g1',
          title: 'Hotel',
          amountPaise: 30000,
          category: 'stay',
          date: '2026-12-29',
          payers: [ExpensePayer(memberId: 'a', amountPaise: 30000)],
          splitMode: 'equal',
          splits: [
            ExpenseSplit(memberId: 'a', amountPaise: 10000, value: 1),
            ExpenseSplit(memberId: 'b', amountPaise: 10000, value: 1),
            ExpenseSplit(memberId: 'c', amountPaise: 10000, value: 1),
          ],
        ),
      ],
      settlements: const [
        SettlementItem(
          id: 's1',
          groupId: 'g1',
          fromId: 'b',
          toId: 'a',
          amountPaise: 5000,
          date: '2026-12-29',
        ),
      ],
    );
    final st = computeGroupStats(g);
    final sumNet = st.byMember.values.fold<int>(0, (s, x) => s + x.netPaise);
    expect(sumNet, 0);
    expect(st.byMember['a']!.netPaise, 15000);
    expect(st.byMember['b']!.netPaise, -5000);
    expect(st.byMember['c']!.netPaise, -10000);
    expect(st.totalPendingPaise, 15000);
  });

  test('formatMoney formats INR grouping and zero-decimal JPY', () {
    expect(formatMoney(12345600, 'INR'), '₹1,23,456');
    expect(formatMoney(1250, 'USD'), '\$12.50');
    expect(formatMoney(50000, 'JPY'), '¥500');
  });

  test('buildUpiPayUrl and isValidUpiId validate UPI details', () {
    expect(isValidUpiId('tanuj@okaxis'), true);
    expect(isValidUpiId('bad-upi'), false);
    final url = buildUpiPayUrl(
      upiId: 'tanuj@okaxis',
      payeeName: 'Tanuj',
      amountPaise: 25050,
    );
    expect(url.startsWith('upi://pay?'), true);
    expect(url.contains('am=250.50'), true);
    expect(buildUpiPayUrl(upiId: 'tanuj@okaxis', payeeName: 'Tanuj', amountPaise: 100, currency: 'USD'), '');
  });

  test('summarizeExpenseChanges detects diffs and escapeCsvCell blocks formula injection', () {
    const prev = ExpenseItem(
      id: 'e1',
      groupId: 'g1',
      title: 'Lunch',
      amountPaise: 1000,
      category: 'food',
      date: '2026-12-29',
      payers: [ExpensePayer(memberId: 'a', amountPaise: 1000)],
      splitMode: 'equal',
      splits: [ExpenseSplit(memberId: 'a', amountPaise: 1000, value: 1)],
    );
    const next = ExpenseItem(
      id: 'e1',
      groupId: 'g1',
      title: 'Dinner',
      amountPaise: 2000,
      category: 'food',
      date: '2026-12-29',
      payers: [ExpensePayer(memberId: 'a', amountPaise: 2000)],
      splitMode: 'equal',
      splits: [ExpenseSplit(memberId: 'a', amountPaise: 2000, value: 1)],
    );
    final diffs = summarizeExpenseChanges(prev, next);
    expect(diffs.length, 4);
    expect(escapeCsvCell('=SUM(A1:A2)'), '"\'=SUM(A1:A2)"');
  });

  test('detectDuplicateMembers catches matching phone and prefix name pairs', () {
    const g = GroupModel(
      id: 'g1',
      ownerId: 'u1',
      inviteCode: 'SN-ABCDEF',
      name: 'Trip',
      memberUids: ['u1'],
      members: [
        GroupMember(id: 'm1', name: 'Tanuj Badhal', phone: '7726801528', uid: 'u1'),
        GroupMember(id: 'm2', name: 'Tanuj', phone: '', uid: ''),
        GroupMember(id: 'm3', name: 'Vijay', phone: '9999988888', uid: ''),
      ],
    );
    final dups = detectDuplicateMembers(g);
    expect(dups.length, 1);
    expect(dups.first.source.id, 'm2');
    expect(dups.first.target.id, 'm1');
  });

  test('JPY equal split allocates whole yen summing exactly to total', () {
    final res = computeSplitsForMode('equal', 10000, ['a', 'b', 'c'], currency: 'JPY');
    expect(res.valid, true);
    expect(res.splits.length, 3);
    expect(res.splits[0].amountPaise, 3400);
    expect(res.splits[1].amountPaise, 3300);
    expect(res.splits[2].amountPaise, 3300);
    expect(res.splits.fold<int>(0, (s, x) => s + x.amountPaise), 10000);
    expect(formatMoney(res.splits[0].amountPaise, 'JPY'), '¥34');
    expect(formatMoney(res.splits[1].amountPaise, 'JPY'), '¥33');
  });

  test('formatSplitEachSummary shows single amount when equal and range when differing', () {
    final eq = computeSplitsForMode('equal', 9000, ['a', 'b', 'c'], currency: 'INR');
    expect(formatSplitEachSummary(eq.splits, 'INR'), '₹30 each');
    expect(formatSplitEachSummary(eq.splits, 'INR', hi: true), '₹30 हर किसी का');

    final inrDiff = computeSplitsForMode('equal', 10000, ['a', 'b', 'c'], currency: 'INR');
    expect(formatSplitEachSummary(inrDiff.splits, 'INR'), '₹33.33–₹33.34 each');

    final jpyDiff = computeSplitsForMode('equal', 10000, ['a', 'b', 'c'], currency: 'JPY');
    expect(formatSplitEachSummary(jpyDiff.splits, 'JPY'), '¥33–¥34 each');
    expect(formatSplitEachSummary(jpyDiff.splits, 'JPY', hi: true), '¥33–¥34 हर किसी का');
  });

  test('extractInviteCode extracts valid SplitNow code from URLs and raw strings', () {
    expect(extractInviteCode('https://splitnow.cloud.run/?join=sn-abc123'), 'SN-ABC123');
    expect(extractInviteCode('Join SN-ZZ9988AA now'), 'SN-ZZ9988AA');
    expect(extractInviteCode('not a code'), '');
  });

  test('friendlyErrorMessage hides raw technical text for network, timeout, and permission errors', () {
    final netEn = friendlyErrorMessage(StateError('SocketException: Failed host lookup'));
    expect(netEn.contains('SocketException'), false);
    expect(netEn.contains('internet'), true);

    final netHi = friendlyErrorMessage('Network is unreachable', hi: true);
    expect(netHi.contains('इंटरनेट'), true);

    final toEn = friendlyErrorMessage('TimeoutException after 15s');
    expect(toEn.contains('timed out'), true);

    final permEn = friendlyErrorMessage('PERMISSION_DENIED: Missing or insufficient permissions');
    expect(permEn.contains('Permission denied'), true);
  });

  stdout.writeln('--- TOTAL: $passed passed, $failed failed ---');
  if (failed > 0) throw StateError('$failed test(s) failed');
}
