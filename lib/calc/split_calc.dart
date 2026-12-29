import '../models/models.dart';

class CurrencyMeta {
  final String code;
  final String symbol;
  final int decimals;
  final String label;
  const CurrencyMeta(this.code, this.symbol, this.decimals, this.label);
}

const Map<String, CurrencyMeta> kCurrencies = {
  'INR': CurrencyMeta('INR', '₹', 2, 'INR (₹)'),
  'USD': CurrencyMeta('USD', '\$', 2, 'USD (\$)'),
  'EUR': CurrencyMeta('EUR', '€', 2, 'EUR (€)'),
  'GBP': CurrencyMeta('GBP', '£', 2, 'GBP (£)'),
  'AED': CurrencyMeta('AED', 'AED ', 2, 'AED'),
  'THB': CurrencyMeta('THB', '฿', 2, 'THB (฿)'),
  'SGD': CurrencyMeta('SGD', 'S\$', 2, 'SGD (S\$)'),
  'JPY': CurrencyMeta('JPY', '¥', 0, 'JPY (¥)'),
};

class CategoryMeta {
  final String id;
  final String icon;
  final String colorHex;
  final String en;
  final String hi;
  const CategoryMeta(this.id, this.icon, this.colorHex, this.en, this.hi);
}

const List<CategoryMeta> kCategories = [
  CategoryMeta('stay', '🏨', '#8B6CFF', 'Stay', 'होटल / ठहरना'),
  CategoryMeta('food', '🍽️', '#FF8A4C', 'Food', 'खाना-पीना'),
  CategoryMeta('travel', '🚗', '#38BDF8', 'Travel', 'यात्रा / पेट्रोल'),
  CategoryMeta('fun', '🎉', '#C084FC', 'Activities', 'मस्ती / एक्टिविटी'),
  CategoryMeta('shopping', '🛍️', '#F59E0B', 'Shopping', 'खरीदारी'),
  CategoryMeta('other', '🧾', '#2DD4A8', 'Other', 'अन्य'),
];

CategoryMeta categoryById(String id) {
  for (final c in kCategories) {
    if (c.id == id) return c;
  }
  return kCategories.last;
}

String normalizePhone(String raw) {
  var d = raw.replaceAll(RegExp(r'\D'), '');
  if (d.length > 10 && d.startsWith('91')) {
    d = d.substring(d.length - 10);
  }
  if (d.length > 10) {
    d = d.substring(d.length - 10);
  }
  return d;
}

String formatPhone(String raw) {
  final d = normalizePhone(raw);
  if (d.length == 10) return '+91 $d';
  return raw.trim();
}

int toPaise(String str) {
  final cleaned = str.replaceAll(RegExp(r'[\s,₹\$€£¥฿]'), '').trim();
  if (cleaned.isEmpty) return 0;
  final n = double.tryParse(cleaned);
  if (n == null || !n.isFinite || n < 0) return 0;
  return (n * 100).round();
}

String formatPlainAmount(int paise, [String currencyCode = 'INR']) {
  final meta = kCurrencies[currencyCode] ?? kCurrencies['INR']!;
  if (meta.decimals == 0) return (paise / 100).round().toString();
  return (paise / 100).toStringAsFixed(2);
}

String formatMoney(int paise, [String currencyCode = 'INR']) {
  final meta = kCurrencies[currencyCode] ?? kCurrencies['INR']!;
  final absPaise = paise.abs();
  final sign = paise < 0 ? '-' : '';
  if (meta.decimals == 0) {
    final whole = (absPaise / 100).round();
    return '$sign${meta.symbol}${_groupDigits(whole.toString(), currencyCode == 'INR')}';
  }
  final whole = absPaise ~/ 100;
  final frac = absPaise % 100;
  final wholeStr = _groupDigits(whole.toString(), currencyCode == 'INR');
  if (frac == 0) return '$sign${meta.symbol}$wholeStr';
  return '$sign${meta.symbol}$wholeStr.${frac.toString().padLeft(2, '0')}';
}

String _groupDigits(String digits, bool indian) {
  if (digits.length <= 3) return digits;
  if (!indian) {
    final buf = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final left = digits.length - i;
      buf.write(digits[i]);
      if (left > 1 && (left - 1) % 3 == 0) buf.write(',');
    }
    return buf.toString();
  }
  final last3 = digits.substring(digits.length - 3);
  var rest = digits.substring(0, digits.length - 3);
  final parts = <String>[];
  while (rest.length > 2) {
    parts.insert(0, rest.substring(rest.length - 2));
    rest = rest.substring(0, rest.length - 2);
  }
  if (rest.isNotEmpty) parts.insert(0, rest);
  return '${parts.join(',')},$last3';
}

class WeightItem {
  final String memberId;
  final double weight;
  const WeightItem({required this.memberId, required this.weight});
}

int minorStepForCurrency(String currencyCode) {
  final meta = kCurrencies[currencyCode] ?? kCurrencies['INR']!;
  return meta.decimals == 0 ? 100 : 1;
}

/// Deterministic integer minor-unit weighted allocation using the largest-remainder method.
/// Exact ties are broken by list order (earliest selected member gets +step).
/// For zero-decimal currencies like JPY, [step] = 100 so ¥100 ÷ 3 = ¥34 + ¥33 + ¥33.
List<ExpenseSplit> allocateByWeights(
  int totalPaise,
  List<WeightItem> items, {
  int step = 1,
}) {
  final safeStep = step <= 0 ? 1 : step;
  final safeTotal = totalPaise < 0 ? 0 : totalPaise;
  final totalW = items.fold<double>(0, (s, x) => s + (x.weight > 0 ? x.weight : 0));
  if (totalW <= 0 || safeTotal <= 0) {
    return items
        .map((x) => ExpenseSplit(memberId: x.memberId, amountPaise: 0, value: x.weight))
        .toList();
  }

  final totalUnits = (safeTotal / safeStep).round();
  final raw = <_AllocRow>[];
  for (var i = 0; i < items.length; i++) {
    final w = items[i].weight > 0 ? items[i].weight : 0.0;
    final exact = w > 0 ? (totalUnits * w) / totalW : 0.0;
    final floor = exact.floor();
    raw.add(_AllocRow(items[i].memberId, w, i, floor, exact - floor));
  }

  var left = totalUnits - raw.fold<int>(0, (s, x) => s + x.floor);
  final sorted = List<_AllocRow>.from(raw)
    ..sort((a, b) {
      final cmp = b.rem.compareTo(a.rem);
      return cmp != 0 ? cmp : a.idx.compareTo(b.idx);
    });
  for (final row in sorted) {
    if (left > 0 && row.weight > 0) {
      row.floor += 1;
      left -= 1;
    }
  }

  return raw
      .map((x) => ExpenseSplit(
            memberId: x.memberId,
            amountPaise: x.floor * safeStep,
            value: x.weight,
          ))
      .toList();
}

class _AllocRow {
  final String memberId;
  final double weight;
  final int idx;
  int floor;
  final double rem;
  _AllocRow(this.memberId, this.weight, this.idx, this.floor, this.rem);
}

class SplitResult {
  final bool valid;
  final String reason;
  final int diffPaise;
  final List<ExpenseSplit> splits;
  const SplitResult({
    required this.valid,
    this.reason = '',
    this.diffPaise = 0,
    required this.splits,
  });
}

SplitResult computeSplitsForMode(
  String mode,
  int totalPaise,
  List<String> selectedIds, {
  Map<String, String> customValues = const {},
  String currency = 'INR',
}) {
  final safeTotal = totalPaise < 0 ? 0 : totalPaise;
  final step = minorStepForCurrency(currency);
  if (selectedIds.isEmpty) {
    return const SplitResult(valid: false, reason: 'no_participants', splits: []);
  }
  if (mode == 'equal') {
    final alloc = allocateByWeights(
      safeTotal,
      selectedIds.map((id) => WeightItem(memberId: id, weight: 1)).toList(),
      step: step,
    );
    return SplitResult(
      valid: safeTotal > 0,
      reason: safeTotal > 0 ? '' : 'zero_total',
      splits: alloc.where((a) => a.amountPaise > 0).toList(),
    );
  }
  if (mode == 'exact') {
    var sum = 0;
    final splits = <ExpenseSplit>[];
    for (final id in selectedIds) {
      final amt = toPaise(customValues[id] ?? '0');
      sum += amt;
      if (amt > 0) {
        splits.add(ExpenseSplit(memberId: id, amountPaise: amt, value: amt / 100));
      }
    }
    final ok = safeTotal > 0 && sum == safeTotal;
    return SplitResult(
      valid: ok,
      reason: ok ? '' : 'exact_mismatch',
      diffPaise: safeTotal - sum,
      splits: splits,
    );
  }
  if (mode == 'percent') {
    final items = selectedIds.map((id) {
      final p = double.tryParse((customValues[id] ?? '0').trim()) ?? 0;
      return WeightItem(memberId: id, weight: p < 0 ? 0 : p);
    }).toList();
    final sumPct = (items.fold<double>(0, (s, x) => s + x.weight) * 100).round() / 100;
    final ok = safeTotal > 0 && (sumPct - 100).abs() <= 0.01;
    final alloc = ok
        ? allocateByWeights(safeTotal, items, step: step)
        : items
            .map((it) => ExpenseSplit(
                  memberId: it.memberId,
                  amountPaise: ((safeTotal * it.weight) / 100 / step).round() * step,
                  value: it.weight,
                ))
            .toList();
    return SplitResult(
      valid: ok,
      reason: ok ? '' : 'percent_mismatch',
      splits: alloc.where((a) => a.amountPaise > 0).toList(),
    );
  }
  // shares
  final items = selectedIds.map((id) {
    final w = double.tryParse((customValues[id] ?? '1').trim()) ?? 0;
    return WeightItem(memberId: id, weight: w < 0 ? 0 : w);
  }).toList();
  final totalShares = items.fold<double>(0, (s, x) => s + x.weight);
  final ok = safeTotal > 0 && totalShares > 0;
  final alloc = allocateByWeights(safeTotal, items, step: step);
  return SplitResult(
    valid: ok,
    reason: ok ? '' : 'shares_zero',
    splits: alloc.where((a) => a.amountPaise > 0).toList(),
  );
}

String formatSplitEachSummary(List<ExpenseSplit> splits, String currency, {bool hi = false}) {
  if (splits.isEmpty) return '';
  var minAmt = splits.first.amountPaise;
  var maxAmt = splits.first.amountPaise;
  for (final s in splits) {
    if (s.amountPaise < minAmt) minAmt = s.amountPaise;
    if (s.amountPaise > maxAmt) maxAmt = s.amountPaise;
  }
  if (minAmt == maxAmt) {
    return hi
        ? '${formatMoney(minAmt, currency)} हर किसी का'
        : '${formatMoney(minAmt, currency)} each';
  }
  return hi
      ? '${formatMoney(minAmt, currency)}–${formatMoney(maxAmt, currency)} हर किसी का'
      : '${formatMoney(minAmt, currency)}–${formatMoney(maxAmt, currency)} each';
}

String extractInviteCode(String raw) {
  final upper = raw.trim().toUpperCase();
  final m = RegExp(r'SN-[A-Z0-9]{6,12}').firstMatch(upper);
  return m != null ? m.group(0)! : '';
}

String friendlyErrorMessage(Object error, {bool hi = false}) {
  final s = error.toString().toLowerCase();
  if (s.contains('socketexception') ||
      s.contains('failed host lookup') ||
      s.contains('network is unreachable') ||
      s.contains('connection refused') ||
      s.contains('connection reset') ||
      s.contains('no address associated')) {
    return hi
        ? 'इंटरनेट कनेक्शन नहीं है। कृपया इंटरनेट चालू करके दोबारा कोशिश करें।'
        : 'No internet connection. Please check your connection and try again.';
  }
  if (s.contains('timeout') || s.contains('timed out')) {
    return hi
        ? 'सर्वर से जवाब आने में ज़्यादा समय लगा। कृपया दोबारा कोशिश करें।'
        : 'Request timed out. Please try again.';
  }
  if (s.contains('handshakeexception') || s.contains('certificate')) {
    return hi
        ? 'सुरक्षित कनेक्शन नहीं बन पाया। कृपया अपना नेटवर्क जांचें।'
        : 'Could not establish a secure connection. Please check your network.';
  }
  if (s.contains('permission_denied') || s.contains('missing or insufficient permissions')) {
    return hi
        ? 'इस काम की अनुमति नहीं है। कृपया लॉग इन जांचें या दोबारा कोशिश करें।'
        : 'Permission denied. Please sign in again or check your group access.';
  }
  if (s.contains('failed_precondition') || s.contains('already exists') || s.contains('aborted')) {
    return hi
        ? 'किसी और ने अभी यह डेटा अपडेट किया है। कृपया दोबारा कोशिश करें।'
        : 'This item was just updated by someone else. Please try again.';
  }
  return hi
      ? 'कुछ गलत हो गया। कृपया दोबारा कोशिश करें।'
      : 'Something went wrong. Please try again.';
}

class MemberStat {
  final GroupMember member;
  int paidPaise = 0;
  int sharePaise = 0;
  int netPaise = 0;
  MemberStat(this.member);
}

class TransferItem {
  final String fromId;
  final String toId;
  final int amountPaise;
  const TransferItem({
    required this.fromId,
    required this.toId,
    required this.amountPaise,
  });
}

class GroupStats {
  final int totalSpendPaise;
  final int avgPaise;
  final Map<String, MemberStat> byMember;
  final List<TransferItem> transfers;
  final int totalPendingPaise;
  final Map<String, int> catTotals;

  const GroupStats({
    required this.totalSpendPaise,
    required this.avgPaise,
    required this.byMember,
    required this.transfers,
    required this.totalPendingPaise,
    required this.catTotals,
  });
}

List<TransferItem> buildSettlementTransfers(
  List<GroupMember> members,
  Map<String, MemberStat> byMember,
) {
  final debtors = <_BalanceNode>[];
  final creditors = <_BalanceNode>[];
  for (final m in members) {
    final net = byMember[m.id]?.netPaise ?? 0;
    if (net < 0) debtors.add(_BalanceNode(m.id, -net));
    if (net > 0) creditors.add(_BalanceNode(m.id, net));
  }
  debtors.sort((a, b) {
    final cmp = b.amount.compareTo(a.amount);
    return cmp != 0 ? cmp : a.id.compareTo(b.id);
  });
  creditors.sort((a, b) {
    final cmp = b.amount.compareTo(a.amount);
    return cmp != 0 ? cmp : a.id.compareTo(b.id);
  });

  final transfers = <TransferItem>[];
  var di = 0;
  var ci = 0;
  while (di < debtors.length && ci < creditors.length) {
    final d = debtors[di];
    final c = creditors[ci];
    final amt = d.amount < c.amount ? d.amount : c.amount;
    if (amt > 0) {
      transfers.add(TransferItem(fromId: d.id, toId: c.id, amountPaise: amt));
    }
    d.amount -= amt;
    c.amount -= amt;
    if (d.amount == 0) di++;
    if (c.amount == 0) ci++;
  }
  return transfers;
}

class _BalanceNode {
  final String id;
  int amount;
  _BalanceNode(this.id, this.amount);
}

GroupStats computeGroupStats(GroupModel group) {
  final byMember = <String, MemberStat>{
    for (final m in group.members) m.id: MemberStat(m),
  };
  final catTotals = <String, int>{for (final c in kCategories) c.id: 0};
  var totalSpendPaise = 0;

  for (final exp in group.expenses) {
    totalSpendPaise += exp.amountPaise;
    catTotals[exp.category] = (catTotals[exp.category] ?? 0) + exp.amountPaise;
    for (final p in exp.payers) {
      final st = byMember[p.memberId];
      if (st != null) {
        st.paidPaise += p.amountPaise;
        st.netPaise += p.amountPaise;
      }
    }
    for (final s in exp.splits) {
      final st = byMember[s.memberId];
      if (st != null) {
        st.sharePaise += s.amountPaise;
        st.netPaise -= s.amountPaise;
      }
    }
  }

  for (final stItem in group.settlements) {
    final fromSt = byMember[stItem.fromId];
    final toSt = byMember[stItem.toId];
    if (fromSt != null) fromSt.netPaise += stItem.amountPaise;
    if (toSt != null) toSt.netPaise -= stItem.amountPaise;
  }

  final transfers = buildSettlementTransfers(group.members, byMember);
  final totalPendingPaise = transfers.fold<int>(0, (s, x) => s + x.amountPaise);
  return GroupStats(
    totalSpendPaise: totalSpendPaise,
    avgPaise: group.members.isEmpty ? 0 : (totalSpendPaise / group.members.length).round(),
    byMember: byMember,
    transfers: transfers,
    totalPendingPaise: totalPendingPaise,
    catTotals: catTotals,
  );
}

bool isValidUpiId(String val) {
  final s = val.trim();
  if (s.isEmpty) return true;
  return s.length <= 120 &&
      RegExp(r'^[a-zA-Z0-9._\-]{2,80}@[a-zA-Z0-9.\-]{2,40}$').hasMatch(s);
}

String buildUpiPayUrl({
  required String upiId,
  required String payeeName,
  required int amountPaise,
  String currency = 'INR',
  String note = 'SplitNow settlement',
}) {
  final cleanUpi = upiId.trim();
  if (cleanUpi.isEmpty ||
      !RegExp(r'^[\w.\-]{2,256}@[\w.\-]{2,64}$').hasMatch(cleanUpi)) {
    return '';
  }
  if (currency != 'INR' || amountPaise <= 0) return '';
  final am = (amountPaise / 100).toStringAsFixed(2);
  final pn = payeeName.isEmpty ? 'SplitNow' : payeeName;
  final trimmedPn = pn.length > 60 ? pn.substring(0, 60) : pn;
  final trimmedNote = note.length > 80 ? note.substring(0, 80) : note;
  final params = {
    'pa': cleanUpi,
    'pn': trimmedPn,
    'am': am,
    'cu': 'INR',
    'tn': trimmedNote,
  };
  final query = params.entries
      .map((e) => '${Uri.encodeQueryComponent(e.key)}=${Uri.encodeQueryComponent(e.value)}')
      .join('&');
  return 'upi://pay?$query';
}

List<Map<String, dynamic>> summarizeExpenseChanges(
  ExpenseItem prev,
  ExpenseItem next,
) {
  final changes = <Map<String, dynamic>>[];
  if (prev.title != next.title) {
    changes.add({'field': 'title', 'from': prev.title, 'to': next.title});
  }
  if (prev.amountPaise != next.amountPaise) {
    changes.add({'field': 'amountPaise', 'from': prev.amountPaise, 'to': next.amountPaise});
  }
  if (prev.category != next.category) {
    changes.add({'field': 'category', 'from': prev.category, 'to': next.category});
  }
  if (prev.date != next.date) {
    changes.add({'field': 'date', 'from': prev.date, 'to': next.date});
  }
  if (prev.note != next.note) {
    changes.add({'field': 'note', 'from': prev.note, 'to': next.note});
  }
  if (prev.splitMode != next.splitMode) {
    changes.add({'field': 'splitMode', 'from': prev.splitMode, 'to': next.splitMode});
  }
  String payerSig(List<ExpensePayer> arr) =>
      (arr.map((p) => '${p.memberId}:${p.amountPaise}').toList()..sort()).join(',');
  if (payerSig(prev.payers) != payerSig(next.payers)) {
    changes.add({'field': 'payers'});
  }
  String splitSig(List<ExpenseSplit> arr) =>
      (arr.map((s) => '${s.memberId}:${s.amountPaise}').toList()..sort()).join(',');
  if (splitSig(prev.splits) != splitSig(next.splits)) {
    changes.add({'field': 'splits'});
  }
  return changes;
}

String escapeCsvCell(dynamic val) {
  var s = (val ?? '').toString();
  if (s.isNotEmpty && '=+-@\t\r'.contains(s[0])) {
    s = "'$s";
  }
  return '"${s.replaceAll('"', '""')}"';
}

List<DuplicatePair> detectDuplicateMembers(GroupModel group) {
  final pairs = <DuplicatePair>[];
  final unclaimed = group.members.where((m) => m.uid.isEmpty).toList();
  final claimed = group.members.where((m) => m.uid.isNotEmpty).toList();

  for (final u in unclaimed) {
    final uPhone = normalizePhone(u.phone);
    final uName = u.name.trim().toLowerCase();
    for (final c in claimed) {
      final cPhone = normalizePhone(c.phone);
      final cName = c.name.trim().toLowerCase();
      if (uPhone.length == 10 && uPhone == cPhone) {
        pairs.add(DuplicatePair(source: u, target: c, reason: 'phone'));
        break;
      }
      if (uName.length >= 3 &&
          cName.length >= 3 &&
          (cName == uName || cName.startsWith('$uName ') || uName.startsWith('$cName '))) {
        pairs.add(DuplicatePair(source: u, target: c, reason: 'name'));
        break;
      }
    }
  }
  return pairs;
}
