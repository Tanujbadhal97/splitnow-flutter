import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../calc/split_calc.dart';
import '../models/models.dart';
import 'api_client.dart';

class SplitNowConfig {
  static const String apiBaseUrl = 'https://splitnow.cloud.run';
  static const String firebaseProjectId = 'dappled-tine-ctpdm';
  static const String firestoreDbId = 'splitnow-db';
  static const String firebaseApiKey = 'AIzaSyB3ewV_nNkVuaWhezfcmRz0xgHn5QxofV4';
  static const String syntheticSuffix = '@users.splitnow.cloud.run';

  static String get firestoreRoot =>
      'https://firestore.googleapis.com/v1/projects/$firebaseProjectId/databases/$firestoreDbId/documents';
}

class SplitNowStore extends ChangeNotifier {
  final ApiClient _http = ApiClient();
  final Random _rng = Random.secure();

  bool booting = true;
  bool busy = false;
  bool syncing = false;
  String lang = 'en';
  String errorMessage = '';

  String _uid = '';
  String _email = '';
  String _displayName = '';
  String _idToken = '';
  String _refreshToken = '';
  DateTime _tokenExpiresAt = DateTime.fromMillisecondsSinceEpoch(0);

  UserProfile? userProfile;
  List<GroupModel> groups = [];
  Timer? _pollTimer;

  bool get isSignedIn => _uid.isNotEmpty && _idToken.isNotEmpty;
  String get uid => _uid;
  String get authDisplayEmail => _email;

  String get formattedAccountHandle {
    final lower = _email.toLowerCase();
    final phoneMatch =
        RegExp(r'^p(\d{10})@users\.splitnow\.cloud\.run$').firstMatch(lower);
    if (phoneMatch != null) return formatPhone(phoneMatch.group(1)!);
    if (lower.endsWith(SplitNowConfig.syntheticSuffix)) {
      return '@${lower.split('@').first}';
    }
    return _email;
  }

  File get _sessionFile => File('${Directory.systemTemp.path}/splitnow_session.json');

  Future<void> init() async {
    try {
      if (await _sessionFile.exists()) {
        final raw = jsonDecode(await _sessionFile.readAsString());
        if (raw is Map<String, dynamic>) {
          lang = (raw['lang'] == 'hi') ? 'hi' : 'en';
          final rt = (raw['refreshToken'] ?? '').toString();
          if (rt.isNotEmpty) {
            _refreshToken = rt;
            _uid = (raw['uid'] ?? '').toString();
            _email = (raw['email'] ?? '').toString();
            _displayName = (raw['displayName'] ?? '').toString();
            final ok = await _refreshIdToken();
            if (ok) {
              await loadAllData();
              _startPolling();
            } else {
              await _clearSession();
            }
          }
        }
      }
    } catch (_) {
      // Proceed cleanly to sign-in screen
    } finally {
      booting = false;
      notifyListeners();
    }
  }

  Future<void> _saveSession() async {
    try {
      await _sessionFile.writeAsString(jsonEncode({
        'uid': _uid,
        'email': _email,
        'displayName': _displayName,
        'refreshToken': _refreshToken,
        'lang': lang,
      }));
    } catch (_) {}
  }

  Future<void> _clearSession() async {
    _pollTimer?.cancel();
    _pollTimer = null;
    _uid = '';
    _email = '';
    _displayName = '';
    _idToken = '';
    _refreshToken = '';
    _tokenExpiresAt = DateTime.fromMillisecondsSinceEpoch(0);
    userProfile = null;
    groups = [];
    try {
      if (await _sessionFile.exists()) await _sessionFile.delete();
    } catch (_) {}
  }

  void _startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (isSignedIn && !syncing && !busy) {
        loadAllData(silent: true);
      }
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _http.close();
    super.dispose();
  }

  void toggleLanguage() {
    lang = lang == 'en' ? 'hi' : 'en';
    _saveSession();
    notifyListeners();
    if (isSignedIn) {
      updateUserPrivate({'lang': lang});
    }
  }

  Future<String> _validToken() async {
    if (_idToken.isEmpty ||
        DateTime.now().isAfter(_tokenExpiresAt.subtract(const Duration(minutes: 2)))) {
      await _refreshIdToken();
    }
    return _idToken;
  }

  Future<bool> _refreshIdToken() async {
    if (_refreshToken.isEmpty) return false;
    final resp = await _http.request(
      'POST',
      'https://securetoken.googleapis.com/v1/token?key=${SplitNowConfig.firebaseApiKey}',
      jsonBody: {'grant_type': 'refresh_token', 'refresh_token': _refreshToken},
    );
    if (!resp.ok) return false;
    _idToken = (resp.body['id_token'] ?? '').toString();
    _refreshToken = (resp.body['refresh_token'] ?? _refreshToken).toString();
    _uid = (resp.body['user_id'] ?? _uid).toString();
    final expiresSec = int.tryParse((resp.body['expires_in'] ?? '3600').toString()) ?? 3600;
    _tokenExpiresAt = DateTime.now().add(Duration(seconds: expiresSec));
    await _saveSession();
    return _idToken.isNotEmpty;
  }

  // ---- Auth ----
  Future<String?> signUpWithPhone({
    required String fullName,
    required String rawPhone,
    required String password,
  }) async {
    final name = fullName.trim();
    final phone = normalizePhone(rawPhone);
    if (name.isEmpty) return lang == 'hi' ? 'अपना पूरा नाम लिखें।' : 'Enter your full name.';
    if (phone.length != 10) {
      return lang == 'hi'
          ? 'सही 10 अंकों का मोबाइल नंबर लिखें।'
          : 'Enter a valid 10-digit mobile number.';
    }
    if (password.length < 6) {
      return lang == 'hi'
          ? 'पासवर्ड कम से कम 6 अक्षर का होना चाहिए।'
          : 'Password must be at least 6 characters.';
    }

    busy = true;
    errorMessage = '';
    notifyListeners();
    String? tempIdToken;
    try {
      final check = await _http.request(
        'POST',
        '${SplitNowConfig.apiBaseUrl}/api/auth/check-available',
        jsonBody: {'phone': phone},
      );
      if (!check.ok || check.body['authEmail'] == null) {
        return (check.body['error'] ?? 'Could not verify number.').toString();
      }
      final authEmail = check.body['authEmail'].toString();

      final signUp = await _http.request(
        'POST',
        'https://identitytoolkit.googleapis.com/v1/accounts:signUp?key=${SplitNowConfig.firebaseApiKey}',
        jsonBody: {'email': authEmail, 'password': password, 'returnSecureToken': true},
      );
      if (!signUp.ok) {
        final msg = (signUp.body['error']?['message'] ?? '').toString();
        if (msg == 'OPERATION_NOT_ALLOWED' || msg == 'PASSWORD_LOGIN_DISABLED') {
          return 'Mobile login is disabled in Firebase Console.';
        }
        if (msg == 'EMAIL_EXISTS') return 'This mobile number is already registered.';
        return msg.isEmpty ? 'Sign-up failed.' : msg;
      }

      tempIdToken = (signUp.body['idToken'] ?? '').toString();
      final refreshToken = (signUp.body['refreshToken'] ?? '').toString();
      final localId = (signUp.body['localId'] ?? '').toString();

      await _http.request(
        'POST',
        'https://identitytoolkit.googleapis.com/v1/accounts:update?key=${SplitNowConfig.firebaseApiKey}',
        jsonBody: {'idToken': tempIdToken, 'displayName': name, 'returnSecureToken': false},
      );

      final claim = await _http.request(
        'POST',
        '${SplitNowConfig.apiBaseUrl}/api/auth/claim-handle',
        headers: {'Authorization': 'Bearer $tempIdToken'},
        jsonBody: {'phone': phone, 'displayName': name},
      );
      if (!claim.ok) {
        await _http.request(
          'POST',
          'https://identitytoolkit.googleapis.com/v1/accounts:delete?key=${SplitNowConfig.firebaseApiKey}',
          jsonBody: {'idToken': tempIdToken},
        );
        return (claim.body['error'] ?? 'Could not reserve mobile number.').toString();
      }

      _uid = localId;
      _email = authEmail;
      _displayName = name;
      _idToken = tempIdToken;
      _refreshToken = refreshToken;
      _tokenExpiresAt = DateTime.now().add(const Duration(seconds: 3500));
      await _saveSession();
      await _ensureUserProfiles(initPhone: phone, initName: name);
      await loadAllData();
      _startPolling();
      return null;
    } catch (e) {
      if (tempIdToken != null && tempIdToken.isNotEmpty) {
        try {
          await _http.request(
            'POST',
            'https://identitytoolkit.googleapis.com/v1/accounts:delete?key=${SplitNowConfig.firebaseApiKey}',
            jsonBody: {'idToken': tempIdToken},
          );
        } catch (_) {}
      }
      return 'Network error: $e';
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<String?> signInWithIdentifier({
    required String identifier,
    required String password,
  }) async {
    final cleanId = identifier.trim();
    if (cleanId.isEmpty || password.isEmpty) {
      return lang == 'hi'
          ? 'मोबाइल नंबर और पासवर्ड डालें।'
          : 'Enter your mobile number and password.';
    }
    busy = true;
    errorMessage = '';
    notifyListeners();
    try {
      final resolved = await _http.request(
        'POST',
        '${SplitNowConfig.apiBaseUrl}/api/auth/resolve-login',
        jsonBody: {'identifier': cleanId},
      );
      if (!resolved.ok || resolved.body['authEmail'] == null) {
        return resolved.statusCode == 429
            ? (resolved.body['error'] ?? 'Too many attempts.').toString()
            : (lang == 'hi'
                ? 'मोबाइल नंबर या पासवर्ड गलत है।'
                : 'Invalid mobile number or password.');
      }
      final authEmail = resolved.body['authEmail'].toString();
      final res = await _http.request(
        'POST',
        'https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=${SplitNowConfig.firebaseApiKey}',
        jsonBody: {'email': authEmail, 'password': password, 'returnSecureToken': true},
      );
      if (!res.ok) {
        return lang == 'hi'
            ? 'मोबाइल नंबर या पासवर्ड गलत है।'
            : 'Invalid mobile number or password.';
      }
      _uid = (res.body['localId'] ?? '').toString();
      _email = (res.body['email'] ?? authEmail).toString();
      _displayName = (res.body['displayName'] ?? '').toString();
      _idToken = (res.body['idToken'] ?? '').toString();
      _refreshToken = (res.body['refreshToken'] ?? '').toString();
      _tokenExpiresAt = DateTime.now().add(const Duration(seconds: 3500));
      await _saveSession();
      await _ensureUserProfiles(initName: _displayName);
      await loadAllData();
      _startPolling();
      return null;
    } catch (e) {
      return 'Network error: $e';
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    await _clearSession();
    notifyListeners();
  }

  // ---- Firestore REST helpers ----
  Future<Map<String, dynamic>?> _fsGetDoc(String path) async {
    final token = await _validToken();
    final resp = await _http.request(
      'GET',
      '${SplitNowConfig.firestoreRoot}/$path',
      headers: {'Authorization': 'Bearer $token'},
    );
    if (resp.statusCode == 404 || !resp.ok) return null;
    return _fromFsDoc(resp.body);
  }

  Future<bool> _fsPatchDoc(
    String path,
    Map<String, dynamic> data, {
    List<String>? mask,
  }) async {
    final token = await _validToken();
    final query = mask != null && mask.isNotEmpty
        ? '?${mask.map((f) => 'updateMask.fieldPaths=${Uri.encodeQueryComponent(f)}').join('&')}'
        : '';
    final resp = await _http.request(
      'PATCH',
      '${SplitNowConfig.firestoreRoot}/$path$query',
      headers: {'Authorization': 'Bearer $token'},
      jsonBody: {'fields': _toFsFields(data)},
    );
    return resp.ok;
  }

  Future<bool> _fsDeleteDoc(String path) async {
    final token = await _validToken();
    final resp = await _http.request(
      'DELETE',
      '${SplitNowConfig.firestoreRoot}/$path',
      headers: {'Authorization': 'Bearer $token'},
    );
    return resp.ok;
  }

  Future<List<Map<String, dynamic>>> _fsListCollection(String path) async {
    final token = await _validToken();
    final resp = await _http.request(
      'GET',
      '${SplitNowConfig.firestoreRoot}/$path?pageSize=200',
      headers: {'Authorization': 'Bearer $token'},
    );
    if (!resp.ok) return [];
    final docs = (resp.body['documents'] as List?) ?? const [];
    return docs.whereType<Map<String, dynamic>>().map(_fromFsDoc).toList();
  }

  Future<List<Map<String, dynamic>>> _runGroupsQuery() async {
    final token = await _validToken();
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 12);
    try {
      final req = await client.postUrl(Uri.parse('${SplitNowConfig.firestoreRoot}:runQuery'));
      req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      req.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
      req.add(utf8.encode(jsonEncode({
        'structuredQuery': {
          'from': [
            {'collectionId': 'groups'}
          ],
          'where': {
            'fieldFilter': {
              'field': {'fieldPath': 'memberUids'},
              'op': 'ARRAY_CONTAINS',
              'value': {'stringValue': _uid},
            }
          }
        }
      })));
      final resp = await req.close().timeout(const Duration(seconds: 15));
      final text = await utf8.decoder.bind(resp).join();
      if (resp.statusCode < 200 || resp.statusCode >= 300) return [];
      final decoded = jsonDecode(text);
      if (decoded is! List) return [];
      final out = <Map<String, dynamic>>[];
      for (final row in decoded) {
        if (row is Map<String, dynamic> && row['document'] is Map<String, dynamic>) {
          out.add(_fromFsDoc(row['document'] as Map<String, dynamic>));
        }
      }
      return out;
    } catch (_) {
      return [];
    } finally {
      client.close();
    }
  }

  Future<void> _ensureUserProfiles({String initPhone = '', String initName = ''}) async {
    final now = DateTime.now().toUtc();
    final existingUser = await _fsGetDoc('users/$_uid');
    final name = (initName.isNotEmpty
            ? initName
            : (_displayName.isNotEmpty
                ? _displayName
                : (existingUser?['displayName']?.toString() ?? 'User')))
        .trim();
    final safeName = name.isEmpty ? 'User' : (name.length > 80 ? name.substring(0, 80) : name);
    _displayName = safeName;

    if (existingUser == null) {
      await _fsPatchDoc('users/$_uid', {
        'uid': _uid,
        'displayName': safeName,
        'photoURL': '',
        'createdAt': now,
        'updatedAt': now,
      });
    }

    final existingPriv = await _fsGetDoc('users_private/$_uid');
    if (existingPriv == null) {
      final isSynth = _email.toLowerCase().endsWith(SplitNowConfig.syntheticSuffix);
      final cleanPhone = normalizePhone(initPhone);
      await _fsPatchDoc('users_private/$_uid', {
        'uid': _uid,
        'email': isSynth ? '' : _email,
        'phone': cleanPhone.length == 10 ? cleanPhone : '',
        'lang': lang,
        'updatedAt': now,
      });
      userProfile = UserProfile(
        uid: _uid,
        displayName: safeName,
        email: isSynth ? '' : _email,
        phone: cleanPhone.length == 10 ? cleanPhone : '',
        lang: lang,
      );
    } else {
      final savedLang = (existingPriv['lang'] ?? 'en').toString();
      if (savedLang == 'en' || savedLang == 'hi') lang = savedLang;
      userProfile = UserProfile(
        uid: _uid,
        displayName: safeName,
        email: (existingPriv['email'] ?? '').toString(),
        phone: (existingPriv['phone'] ?? '').toString(),
        upiId: (existingPriv['upiId'] ?? '').toString(),
        lang: lang,
      );
    }
    await _saveSession();
  }

  Future<void> loadAllData({bool silent = false}) async {
    if (!isSignedIn) return;
    if (!silent) {
      syncing = true;
      notifyListeners();
    }
    try {
      final priv = await _fsGetDoc('users_private/$_uid');
      if (priv != null) {
        final savedLang = (priv['lang'] ?? lang).toString();
        if (savedLang == 'en' || savedLang == 'hi') lang = savedLang;
        userProfile = UserProfile(
          uid: _uid,
          displayName: _displayName.isEmpty ? 'User' : _displayName,
          email: (priv['email'] ?? '').toString(),
          phone: (priv['phone'] ?? '').toString(),
          upiId: (priv['upiId'] ?? '').toString(),
          lang: lang,
        );
      }

      // Suppress unused helper warning via keeping code clean
      final groupDocs = await _runGroupsQuery();
      final built = <GroupModel>[];
      for (final gMap in groupDocs) {
        final gid = (gMap['__id'] ?? '').toString();
        if (gid.isEmpty) continue;
        final base = GroupModel.fromMap(gid, gMap);
        final results = await Future.wait([
          _fsListCollection('groups/$gid/expenses'),
          _fsListCollection('groups/$gid/settlements'),
        ]);
        final exps = results[0]
            .map((e) => ExpenseItem.fromMap((e['__id'] ?? '').toString(), e))
            .toList()
          ..sort((a, b) => b.date.compareTo(a.date));
        final sets = results[1]
            .map((s) => SettlementItem.fromMap((s['__id'] ?? '').toString(), s))
            .toList()
          ..sort((a, b) => b.date.compareTo(a.date));
        built.add(base.copyWith(expenses: exps, settlements: sets));
      }
      built.sort((a, b) =>
          (b.updatedAt ?? DateTime(2000)).compareTo(a.updatedAt ?? DateTime(2000)));
      groups = built;
      // Keep _fsQueryGroupsByMember referenced? No, removed if unused later.
      errorMessage = '';
    } catch (e) {
      errorMessage = e.toString();
    } finally {
      syncing = false;
      notifyListeners();
    }
  }

  Future<bool> updateUserPrivate(Map<String, dynamic> patch) async {
    final fields = <String, dynamic>{...patch, 'updatedAt': DateTime.now().toUtc()};
    final ok = await _fsPatchDoc('users_private/$_uid', fields, mask: fields.keys.toList());
    if (ok && userProfile != null) {
      userProfile = userProfile!.copyWith(
        phone: patch.containsKey('phone') ? patch['phone'].toString() : null,
        upiId: patch.containsKey('upiId') ? patch['upiId'].toString() : null,
        lang: patch.containsKey('lang') ? patch['lang'].toString() : null,
      );
      notifyListeners();
      if (patch.containsKey('phone') || patch.containsKey('upiId')) {
        final token = await _validToken();
        await _http.request(
          'POST',
          '${SplitNowConfig.apiBaseUrl}/api/sync-profile',
          headers: {'Authorization': 'Bearer $token'},
          jsonBody: {
            if (patch.containsKey('phone')) 'phone': patch['phone'],
            if (patch.containsKey('upiId')) 'upiId': patch['upiId'],
          },
        );
        await loadAllData(silent: true);
      }
    }
    return ok;
  }

  String _randomId([int len = 18]) {
    const chars = 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    return List.generate(len, (_) => chars[_rng.nextInt(chars.length)]).join();
  }

  String _randomInviteCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    return 'SN-${List.generate(6, (_) => chars[_rng.nextInt(chars.length)]).join()}';
  }

  Future<String?> createGroup({
    required String name,
    required String theme,
    required String currency,
    required List<GroupMember> extraFriends,
  }) async {
    final cleanName = name.trim();
    if (cleanName.isEmpty) return 'Enter a group name.';
    final now = DateTime.now().toUtc();
    final expires = now.add(const Duration(days: 7));
    final gid = _randomId(20);
    final code = _randomInviteCode();
    final ownerMember = GroupMember(
      id: 'm_${_randomId(10)}',
      name: _displayName.isEmpty ? 'You' : _displayName,
      phone: normalizePhone(userProfile?.phone ?? ''),
      email: (userProfile?.email ?? ''),
      upiId: (userProfile?.upiId ?? ''),
      color: '#7C5CFF',
      uid: _uid,
    );
    final allMembers = [ownerMember, ...extraFriends];

    final groupOk = await _fsPatchDoc('groups/$gid', {
      'ownerId': _uid,
      'inviteCode': code,
      'inviteExpiresAt': expires,
      'inviteRevoked': false,
      'name': cleanName.length > 80 ? cleanName.substring(0, 80) : cleanName,
      'theme': theme,
      'currency': currency,
      'memberUids': [_uid],
      'members': allMembers.map((m) => m.toMap()).toList(),
      'createdAt': now,
      'updatedAt': now,
    });
    if (!groupOk) return 'Could not create group.';

    await _fsPatchDoc('invites/$code', {
      'inviteCode': code,
      'groupId': gid,
      'groupName': cleanName.length > 80 ? cleanName.substring(0, 80) : cleanName,
      'theme': theme,
      'currency': currency,
      'ownerId': _uid,
      'memberCount': allMembers.length,
      'revoked': false,
      'expiresAt': expires,
      'createdAt': now,
    });
    await loadAllData();
    return null;
  }

  Future<String?> addMemberToGroup(GroupModel group, GroupMember friend) async {
    final nextMembers = [...group.members.map((m) => m.toMap()), friend.toMap()];
    final ok = await _fsPatchDoc(
      'groups/${group.id}',
      {'members': nextMembers, 'updatedAt': DateTime.now().toUtc()},
      mask: ['members', 'updatedAt'],
    );
    if (!ok) return 'Could not add friend.';
    await loadAllData(silent: true);
    return null;
  }

  Future<String?> joinGroupByCode(String rawCode) async {
    final token = await _validToken();
    final resp = await _http.request(
      'POST',
      '${SplitNowConfig.apiBaseUrl}/api/join-group',
      headers: {'Authorization': 'Bearer $token'},
      jsonBody: {
        'inviteCode': rawCode.trim().toUpperCase(),
        'displayName': _displayName,
        'phone': userProfile?.phone ?? '',
      },
    );
    if (!resp.ok) {
      return (resp.body['error'] ?? 'Could not join group.').toString();
    }
    await loadAllData();
    return null;
  }

  Future<String?> rotateInvite(String groupId, {required String action}) async {
    final token = await _validToken();
    final resp = await _http.request(
      'POST',
      '${SplitNowConfig.apiBaseUrl}/api/rotate-invite',
      headers: {'Authorization': 'Bearer $token'},
      jsonBody: {'groupId': groupId, 'action': action, 'ttlDays': 7},
    );
    if (!resp.ok) return (resp.body['error'] ?? 'Action failed.').toString();
    await loadAllData(silent: true);
    return null;
  }

  Future<String?> deleteGroup(String groupId) async {
    final token = await _validToken();
    final resp = await _http.request(
      'POST',
      '${SplitNowConfig.apiBaseUrl}/api/delete-group',
      headers: {'Authorization': 'Bearer $token'},
      jsonBody: {'groupId': groupId},
    );
    if (!resp.ok) return (resp.body['error'] ?? 'Could not delete group.').toString();
    await loadAllData();
    return null;
  }

  Future<String?> mergeMember({
    required String groupId,
    required String sourceId,
    required String targetId,
  }) async {
    final token = await _validToken();
    final resp = await _http.request(
      'POST',
      '${SplitNowConfig.apiBaseUrl}/api/merge-member',
      headers: {'Authorization': 'Bearer $token'},
      jsonBody: {'groupId': groupId, 'sourceId': sourceId, 'targetId': targetId},
    );
    if (!resp.ok) return (resp.body['error'] ?? 'Could not merge member.').toString();
    await loadAllData(silent: true);
    return null;
  }

  Future<String?> removeMember({
    required String groupId,
    required String memberId,
  }) async {
    final token = await _validToken();
    final resp = await _http.request(
      'POST',
      '${SplitNowConfig.apiBaseUrl}/api/remove-member',
      headers: {'Authorization': 'Bearer $token'},
      jsonBody: {'groupId': groupId, 'memberId': memberId},
    );
    if (!resp.ok) return (resp.body['error'] ?? 'Could not remove member.').toString();
    await loadAllData(silent: true);
    return null;
  }

  Future<String?> saveExpense({
    required GroupModel group,
    ExpenseItem? existing,
    required String title,
    required int amountPaise,
    required String category,
    required String date,
    required String note,
    required String payerId,
    required String splitMode,
    required List<ExpenseSplit> splits,
  }) async {
    final now = DateTime.now().toUtc();
    final eid = existing?.id ?? _randomId(20);
    final nextVersion = existing == null ? 1 : (existing.version + 1);
    final cleanTitle = title.trim();
    final safeTitle = cleanTitle.length > 80 ? cleanTitle.substring(0, 80) : cleanTitle;
    final safeNote = note.trim().length > 200 ? note.trim().substring(0, 200) : note.trim();

    final expPayload = {
      'groupId': group.id,
      'title': safeTitle,
      'amountPaise': amountPaise,
      'category': category,
      'date': date,
      'note': safeNote,
      'payers': [
        {'memberId': payerId, 'amountPaise': amountPaise}
      ],
      'splitMode': splitMode,
      'splits': splits.map((s) => s.toMap()).toList(),
      'version': nextVersion,
      if (existing == null) 'clientRequestId': 'req_${_randomId(16)}',
      'createdByUid': existing?.createdByUid ?? _uid,
      'updatedByUid': _uid,
      'createdAt': existing?.createdAt ?? now,
      'updatedAt': now,
    };

    final histId = _randomId(18);
    final summary = existing == null
        ? 'Added $safeTitle (${formatMoney(amountPaise, group.currency)})'
        : 'Edited $safeTitle (${formatMoney(amountPaise, group.currency)})';
    final histPayload = {
      'groupId': group.id,
      'expenseId': eid,
      'action': existing == null ? 'created' : 'edited',
      'actorUid': _uid,
      'actorName': _displayName.isEmpty ? 'Member' : _displayName,
      'version': nextVersion,
      'summary': summary.length > 400 ? summary.substring(0, 400) : summary,
      'createdAt': {'__serverTime': true},
    };

    final ok = await _fsCommitWrites([
      {
        'update': {
          'name':
              'projects/${SplitNowConfig.firebaseProjectId}/databases/${SplitNowConfig.firestoreDbId}/documents/groups/${group.id}/expenses/$eid',
          'fields': _toFsFields(expPayload),
        },
        if (existing == null) 'currentDocument': {'exists': false},
      },
      {
        'update': {
          'name':
              'projects/${SplitNowConfig.firebaseProjectId}/databases/${SplitNowConfig.firestoreDbId}/documents/groups/${group.id}/expenses/$eid/history/$histId',
          'fields': _toFsFields(histPayload.whereKeyNotServerTime()),
        },
        'currentDocument': {'exists': false},
        'updateTransforms': [
          {'fieldPath': 'createdAt', 'setToServerValue': 'REQUEST_TIME'},
        ],
      },
    ]);
    if (!ok) return 'Could not save expense.';
    await loadAllData(silent: true);
    return null;
  }

  Future<String?> deleteExpense(GroupModel group, ExpenseItem exp) async {
    final histId = _randomId(18);
    final summary = 'Deleted ${exp.title} (${formatMoney(exp.amountPaise, group.currency)})';
    final ok = await _fsCommitWrites([
      {
        'delete':
            'projects/${SplitNowConfig.firebaseProjectId}/databases/${SplitNowConfig.firestoreDbId}/documents/groups/${group.id}/expenses/${exp.id}',
      },
      {
        'update': {
          'name':
              'projects/${SplitNowConfig.firebaseProjectId}/databases/${SplitNowConfig.firestoreDbId}/documents/groups/${group.id}/expenses/${exp.id}/history/$histId',
          'fields': _toFsFields({
            'groupId': group.id,
            'expenseId': exp.id,
            'action': 'deleted',
            'actorUid': _uid,
            'actorName': _displayName.isEmpty ? 'Member' : _displayName,
            'version': exp.version + 1,
            'summary': summary.length > 400 ? summary.substring(0, 400) : summary,
          }),
        },
        'currentDocument': {'exists': false},
        'updateTransforms': [
          {'fieldPath': 'createdAt', 'setToServerValue': 'REQUEST_TIME'},
        ],
      },
    ]);
    if (!ok) return 'Could not delete expense.';
    await loadAllData(silent: true);
    return null;
  }

  Future<List<ExpenseHistoryEntry>> fetchExpenseHistory(String groupId, String expenseId) async {
    final rows = await _fsListCollection('groups/$groupId/expenses/$expenseId/history');
    return rows
        .map((r) => ExpenseHistoryEntry.fromMap((r['__id'] ?? '').toString(), r))
        .toList()
      ..sort((a, b) => b.version.compareTo(a.version));
  }

  Future<String?> recordSettlement({
    required GroupModel group,
    required String fromId,
    required String toId,
    required int amountPaise,
    required String date,
    String note = '',
  }) async {
    final sid = _randomId(20);
    final ok = await _fsPatchDoc('groups/${group.id}/settlements/$sid', {
      'groupId': group.id,
      'fromId': fromId,
      'toId': toId,
      'amountPaise': amountPaise,
      'date': date,
      if (note.trim().isNotEmpty) 'note': note.trim(),
      'createdByUid': _uid,
      'createdAt': DateTime.now().toUtc(),
    });
    if (!ok) return 'Could not record settlement.';
    await loadAllData(silent: true);
    return null;
  }

  Future<String?> undoSettlement(GroupModel group, String settlementId) async {
    final ok = await _fsDeleteDoc('groups/${group.id}/settlements/$settlementId');
    if (!ok) return 'Could not undo settlement.';
    await loadAllData(silent: true);
    return null;
  }

  Future<String?> deleteMyAccount() async {
    final token = await _validToken();
    final resp = await _http.request(
      'POST',
      '${SplitNowConfig.apiBaseUrl}/api/delete-account',
      headers: {'Authorization': 'Bearer $token'},
      jsonBody: {'confirm': 'DELETE'},
    );
    if (!resp.ok) {
      return (resp.body['error'] ?? 'Could not delete account.').toString();
    }
    await _http.request(
      'POST',
      'https://identitytoolkit.googleapis.com/v1/accounts:delete?key=${SplitNowConfig.firebaseApiKey}',
      jsonBody: {'idToken': token},
    );
    await _clearSession();
    notifyListeners();
    return null;
  }

  Future<bool> _fsCommitWrites(List<Map<String, dynamic>> writes) async {
    final token = await _validToken();
    final resp = await _http.request(
      'POST',
      '${SplitNowConfig.firestoreRoot}:commit',
      headers: {'Authorization': 'Bearer $token'},
      jsonBody: {'writes': writes},
    );
    return resp.ok;
  }

  // ---- Firestore JSON value encoding/decoding ----
  Map<String, dynamic> _toFsFields(Map<String, dynamic> obj) {
    final out = <String, dynamic>{};
    obj.forEach((k, v) {
      out[k] = _toFsVal(v);
    });
    return out;
  }

  Map<String, dynamic> _toFsVal(dynamic v) {
    if (v == null) return {'nullValue': null};
    if (v is bool) return {'booleanValue': v};
    if (v is int) return {'integerValue': v.toString()};
    if (v is double) return {'doubleValue': v};
    if (v is DateTime) return {'timestampValue': v.toUtc().toIso8601String()};
    if (v is List) {
      return {
        'arrayValue': {'values': v.map(_toFsVal).toList()}
      };
    }
    if (v is Map) {
      return {
        'mapValue': {'fields': _toFsFields(v.cast<String, dynamic>())}
      };
    }
    return {'stringValue': v.toString()};
  }

  Map<String, dynamic> _fromFsDoc(Map<String, dynamic> doc) {
    final name = (doc['name'] ?? '').toString();
    final id = name.split('/').last;
    final out = <String, dynamic>{'__id': id};
    final fields = doc['fields'];
    if (fields is Map) {
      fields.forEach((k, v) {
        if (v is Map) out[k.toString()] = _fromFsVal(v.cast<String, dynamic>());
      });
    }
    return out;
  }

  dynamic _fromFsVal(Map<String, dynamic> v) {
    if (v.containsKey('stringValue')) return v['stringValue'];
    if (v.containsKey('integerValue')) return int.tryParse(v['integerValue'].toString()) ?? 0;
    if (v.containsKey('doubleValue')) return (v['doubleValue'] as num?)?.toDouble() ?? 0.0;
    if (v.containsKey('booleanValue')) return v['booleanValue'] == true;
    if (v.containsKey('timestampValue')) return v['timestampValue'];
    if (v.containsKey('nullValue')) return null;
    if (v.containsKey('arrayValue')) {
      final arr = v['arrayValue'];
      final vals = (arr is Map ? arr['values'] : null) as List? ?? const [];
      return vals
          .whereType<Map>()
          .map((e) => _fromFsVal(e.cast<String, dynamic>()))
          .toList();
    }
    if (v.containsKey('mapValue')) {
      final mp = v['mapValue'];
      final fields = (mp is Map ? mp['fields'] : null) as Map? ?? const {};
      final res = <String, dynamic>{};
      fields.forEach((k, val) {
        if (val is Map) res[k.toString()] = _fromFsVal(val.cast<String, dynamic>());
      });
      return res;
    }
    return null;
  }
}

extension _CleanServerTime on Map<String, dynamic> {
  Map<String, dynamic> whereKeyNotServerTime() {
    final copy = Map<String, dynamic>.from(this);
    copy.removeWhere((_, v) => v is Map && v['__serverTime'] == true);
    return copy;
  }
}
