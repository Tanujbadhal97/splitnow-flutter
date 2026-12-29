class UserProfile {
  final String uid;
  final String displayName;
  final String photoUrl;
  final String email;
  final String phone;
  final String upiId;
  final String lang;

  const UserProfile({
    required this.uid,
    required this.displayName,
    this.photoUrl = '',
    this.email = '',
    this.phone = '',
    this.upiId = '',
    this.lang = 'en',
  });

  UserProfile copyWith({
    String? displayName,
    String? photoUrl,
    String? email,
    String? phone,
    String? upiId,
    String? lang,
  }) {
    return UserProfile(
      uid: uid,
      displayName: displayName ?? this.displayName,
      photoUrl: photoUrl ?? this.photoUrl,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      upiId: upiId ?? this.upiId,
      lang: lang ?? this.lang,
    );
  }
}

class GroupMember {
  final String id;
  final String name;
  final String phone;
  final String email;
  final String upiId;
  final String color;
  final String uid;

  const GroupMember({
    required this.id,
    required this.name,
    this.phone = '',
    this.email = '',
    this.upiId = '',
    this.color = '#7C5CFF',
    this.uid = '',
  });

  factory GroupMember.fromMap(Map<String, dynamic> map) => GroupMember(
        id: (map['id'] ?? '').toString(),
        name: (map['name'] ?? '').toString(),
        phone: (map['phone'] ?? '').toString(),
        email: (map['email'] ?? '').toString(),
        upiId: (map['upiId'] ?? '').toString(),
        color: (map['color'] ?? '#7C5CFF').toString(),
        uid: (map['uid'] ?? '').toString(),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'phone': phone,
        if (email.isNotEmpty) 'email': email,
        if (upiId.isNotEmpty) 'upiId': upiId,
        'color': color,
        'uid': uid,
      };
}

class ExpensePayer {
  final String memberId;
  final int amountPaise;

  const ExpensePayer({required this.memberId, required this.amountPaise});

  factory ExpensePayer.fromMap(Map<String, dynamic> map) => ExpensePayer(
        memberId: (map['memberId'] ?? '').toString(),
        amountPaise: (map['amountPaise'] as num?)?.round() ?? 0,
      );

  Map<String, dynamic> toMap() => {
        'memberId': memberId,
        'amountPaise': amountPaise,
      };
}

class ExpenseSplit {
  final String memberId;
  final int amountPaise;
  final double value;

  const ExpenseSplit({
    required this.memberId,
    required this.amountPaise,
    required this.value,
  });

  factory ExpenseSplit.fromMap(Map<String, dynamic> map) => ExpenseSplit(
        memberId: (map['memberId'] ?? '').toString(),
        amountPaise: (map['amountPaise'] as num?)?.round() ?? 0,
        value: (map['value'] as num?)?.toDouble() ?? 0,
      );

  Map<String, dynamic> toMap() => {
        'memberId': memberId,
        'amountPaise': amountPaise,
        'value': value,
      };
}

class ExpenseItem {
  final String id;
  final String groupId;
  final String title;
  final int amountPaise;
  final String category;
  final String date;
  final String note;
  final List<ExpensePayer> payers;
  final String splitMode;
  final List<ExpenseSplit> splits;
  final int version;
  final String clientRequestId;
  final String receiptDataUrl;
  final String createdByUid;
  final String updatedByUid;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const ExpenseItem({
    required this.id,
    required this.groupId,
    required this.title,
    required this.amountPaise,
    required this.category,
    required this.date,
    this.note = '',
    required this.payers,
    required this.splitMode,
    required this.splits,
    this.version = 1,
    this.clientRequestId = '',
    this.receiptDataUrl = '',
    this.createdByUid = '',
    this.updatedByUid = '',
    this.createdAt,
    this.updatedAt,
  });

  factory ExpenseItem.fromMap(String id, Map<String, dynamic> map) => ExpenseItem(
        id: id,
        groupId: (map['groupId'] ?? '').toString(),
        title: (map['title'] ?? '').toString(),
        amountPaise: (map['amountPaise'] as num?)?.round() ?? 0,
        category: (map['category'] ?? 'other').toString(),
        date: (map['date'] ?? '').toString(),
        note: (map['note'] ?? '').toString(),
        payers: ((map['payers'] as List?) ?? const [])
            .whereType<Map>()
            .map((p) => ExpensePayer.fromMap(p.cast<String, dynamic>()))
            .toList(),
        splitMode: (map['splitMode'] ?? 'equal').toString(),
        splits: ((map['splits'] as List?) ?? const [])
            .whereType<Map>()
            .map((s) => ExpenseSplit.fromMap(s.cast<String, dynamic>()))
            .toList(),
        version: (map['version'] as num?)?.round() ?? 1,
        clientRequestId: (map['clientRequestId'] ?? '').toString(),
        receiptDataUrl: (map['receiptDataUrl'] ?? '').toString(),
        createdByUid: (map['createdByUid'] ?? '').toString(),
        updatedByUid: (map['updatedByUid'] ?? '').toString(),
        createdAt: _parseDate(map['createdAt']),
        updatedAt: _parseDate(map['updatedAt']),
      );
}

class ExpenseHistoryEntry {
  final String id;
  final String action;
  final String actorName;
  final int version;
  final String summary;
  final DateTime? createdAt;

  const ExpenseHistoryEntry({
    required this.id,
    required this.action,
    required this.actorName,
    required this.version,
    required this.summary,
    this.createdAt,
  });

  factory ExpenseHistoryEntry.fromMap(String id, Map<String, dynamic> map) =>
      ExpenseHistoryEntry(
        id: id,
        action: (map['action'] ?? 'edited').toString(),
        actorName: (map['actorName'] ?? 'Member').toString(),
        version: (map['version'] as num?)?.round() ?? 1,
        summary: (map['summary'] ?? '').toString(),
        createdAt: _parseDate(map['createdAt']),
      );
}

class SettlementItem {
  final String id;
  final String groupId;
  final String fromId;
  final String toId;
  final int amountPaise;
  final String date;
  final String note;
  final String createdByUid;
  final DateTime? createdAt;

  const SettlementItem({
    required this.id,
    required this.groupId,
    required this.fromId,
    required this.toId,
    required this.amountPaise,
    required this.date,
    this.note = '',
    this.createdByUid = '',
    this.createdAt,
  });

  factory SettlementItem.fromMap(String id, Map<String, dynamic> map) =>
      SettlementItem(
        id: id,
        groupId: (map['groupId'] ?? '').toString(),
        fromId: (map['fromId'] ?? '').toString(),
        toId: (map['toId'] ?? '').toString(),
        amountPaise: (map['amountPaise'] as num?)?.round() ?? 0,
        date: (map['date'] ?? '').toString(),
        note: (map['note'] ?? '').toString(),
        createdByUid: (map['createdByUid'] ?? '').toString(),
        createdAt: _parseDate(map['createdAt']),
      );
}

class GroupModel {
  final String id;
  final String ownerId;
  final String inviteCode;
  final DateTime? inviteExpiresAt;
  final bool inviteRevoked;
  final String name;
  final String theme;
  final String currency;
  final List<String> memberUids;
  final List<GroupMember> members;
  final List<Map<String, dynamic>> rawMembers;
  final List<ExpenseItem> expenses;
  final List<SettlementItem> settlements;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const GroupModel({
    required this.id,
    required this.ownerId,
    required this.inviteCode,
    this.inviteExpiresAt,
    this.inviteRevoked = false,
    required this.name,
    this.theme = 'trip',
    this.currency = 'INR',
    required this.memberUids,
    required this.members,
    this.rawMembers = const [],
    this.expenses = const [],
    this.settlements = const [],
    this.createdAt,
    this.updatedAt,
  });

  GroupMember memberById(String id) {
    for (final m in members) {
      if (m.id == id) return m;
    }
    return GroupMember(id: id, name: 'Member', color: '#9AA3BC');
  }

  GroupModel copyWith({
    String? inviteCode,
    DateTime? inviteExpiresAt,
    bool? inviteRevoked,
    List<ExpenseItem>? expenses,
    List<SettlementItem>? settlements,
    List<GroupMember>? members,
    List<Map<String, dynamic>>? rawMembers,
    List<String>? memberUids,
  }) =>
      GroupModel(
        id: id,
        ownerId: ownerId,
        inviteCode: inviteCode ?? this.inviteCode,
        inviteExpiresAt: inviteExpiresAt ?? this.inviteExpiresAt,
        inviteRevoked: inviteRevoked ?? this.inviteRevoked,
        name: name,
        theme: theme,
        currency: currency,
        memberUids: memberUids ?? this.memberUids,
        members: members ?? this.members,
        rawMembers: rawMembers ?? this.rawMembers,
        expenses: expenses ?? this.expenses,
        settlements: settlements ?? this.settlements,
        createdAt: createdAt,
        updatedAt: updatedAt,
      );

  factory GroupModel.fromMap(String id, Map<String, dynamic> map) {
    final raws = ((map['members'] as List?) ?? const [])
        .whereType<Map>()
        .map((m) => Map<String, dynamic>.from(m.cast<String, dynamic>()))
        .toList();
    return GroupModel(
      id: id,
      ownerId: (map['ownerId'] ?? '').toString(),
      inviteCode: (map['inviteCode'] ?? '').toString(),
      inviteExpiresAt: _parseDate(map['inviteExpiresAt']),
      inviteRevoked: map['inviteRevoked'] == true,
      name: (map['name'] ?? '').toString(),
      theme: (map['theme'] ?? 'trip').toString(),
      currency: (map['currency'] ?? 'INR').toString(),
      memberUids: ((map['memberUids'] as List?) ?? const [])
          .map((e) => e.toString())
          .toList(),
      members: raws.map(GroupMember.fromMap).toList(),
      rawMembers: raws,
      createdAt: _parseDate(map['createdAt']),
      updatedAt: _parseDate(map['updatedAt']),
    );
  }
}

class DuplicatePair {
  final GroupMember source;
  final GroupMember target;
  final String reason;
  const DuplicatePair({
    required this.source,
    required this.target,
    required this.reason,
  });
}

DateTime? _parseDate(dynamic v) {
  if (v is DateTime) return v;
  if (v is String && v.isNotEmpty) return DateTime.tryParse(v);
  return null;
}
