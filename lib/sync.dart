// Hane hesabı ve eşitleme (Supabase). Ek paket kullanmaz; REST API'ye doğrudan bağlanır.
// Her kayıt sunucuda (hane, kimlik) satırıdır; en son değişiklik geçerlidir.
import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'config.dart';
import 'data.dart';
import 'net.dart';

class SyncError implements Exception {
  final String msg;
  const SyncError(this.msg);
  @override
  String toString() => msg;
}

class Member {
  final String userId, name, role;
  const Member(this.userId, this.name, this.role);
}

class Sync extends ChangeNotifier {
  final Store st;
  Sync(this.st);

  // sunucu
  String url = haneSupabaseUrl, key = haneSupabaseKey;
  bool get configured => url.startsWith('https://') && key.length > 20;

  // oturum
  String? accessToken, refreshToken, userId, email, displayName;
  int expiresAt = 0; // saniye
  bool get signedIn => refreshToken != null;

  // hane
  String? householdId, householdName, inviteCode;
  List<Member> members = [];
  bool get inHousehold => householdId != null;

  // eşitleme durumu
  final Map<String, int> dirty = {};
  String lastPull = '1970-01-01T00:00:00Z';
  String status = 'off'; // off | idle | busy | error | offline
  String? error;
  DateTime? lastSync;
  Timer? _t, _poll;
  bool _busy = false, _again = false;

  static const _kv = 'hane-hesap';

  void init() {
    try {
      final t = Kv.get(_kv);
      if (t != null) {
        final j = jsonDecode(t) as Map;
        if ((j['url'] ?? '').toString().isNotEmpty) url = j['url'];
        if ((j['key'] ?? '').toString().isNotEmpty) key = j['key'];
        accessToken = j['at'];
        refreshToken = j['rt'];
        expiresAt = (j['exp'] as num?)?.toInt() ?? 0;
        userId = j['uid'];
        email = j['email'];
        displayName = j['name'];
        householdId = j['hid'];
        householdName = j['hname'];
        inviteCode = j['code'];
        lastPull = j['lastPull'] ?? lastPull;
        (j['dirty'] as Map? ?? {}).forEach((k, v) => dirty[k.toString()] = (v as num).toInt());
      }
    } catch (_) {}
    st.onLocalChange = _onLocal;
    if (signedIn && inHousehold) {
      status = 'idle';
      _startPolling();
      syncNow();
    }
  }

  void _save() {
    Kv.set(
        _kv,
        jsonEncode({
          'url': url == haneSupabaseUrl ? '' : url,
          'key': key == haneSupabaseKey ? '' : key,
          'at': accessToken,
          'rt': refreshToken,
          'exp': expiresAt,
          'uid': userId,
          'email': email,
          'name': displayName,
          'hid': householdId,
          'hname': householdName,
          'code': inviteCode,
          'lastPull': lastPull,
          'dirty': dirty,
        }));
  }

  void setServer(String u, String k) {
    url = u.trim().replaceAll(RegExp(r'/+$'), '');
    key = k.trim();
    _save();
    notifyListeners();
  }

  // ---------- HTTP ----------
  Map<String, String> _h({bool auth = true, Map<String, String> extra = const {}}) => {
        'apikey': key,
        'Content-Type': 'application/json',
        if (auth && accessToken != null) 'Authorization': 'Bearer $accessToken',
        ...extra,
      };

  String _err(HttpRes r) {
    try {
      final j = r.json;
      if (j is Map) {
        final m = (j['msg'] ?? j['message'] ?? j['error_description'] ?? j['error'] ?? '').toString();
        if (m.contains('Invalid login credentials')) return 'E-posta ya da şifre yanlış.';
        if (m.contains('Email not confirmed')) return 'E-posta adresin henüz onaylanmamış. Gelen kutundaki onay bağlantısına tıkla.';
        if (m.contains('User already registered')) return 'Bu e-postayla zaten bir hesap var; giriş yapmayı dene.';
        if (m.contains('Password should be')) return 'Şifre en az 6 karakter olmalı.';
        if (m.contains('Davet kodu bulunamadı')) return 'Davet kodu bulunamadı.';
        if (m.isNotEmpty) return m;
      }
    } catch (_) {}
    return 'Sunucu hatası (${r.status}).';
  }

  Future<HttpRes> _req(String method, String path, {Object? body, Map<String, String> extra = const {}, bool retried = false}) async {
    await _ensureToken();
    final r = await httpReq(method, '$url$path', headers: _h(extra: extra), body: body == null ? null : jsonEncode(body));
    if (r.status == 401 && !retried && refreshToken != null) {
      expiresAt = 0;
      return _req(method, path, body: body, extra: extra, retried: true);
    }
    return r;
  }

  int get _now => DateTime.now().millisecondsSinceEpoch ~/ 1000;

  void _session(Map j) {
    accessToken = j['access_token'];
    refreshToken = j['refresh_token'] ?? refreshToken;
    expiresAt = (j['expires_at'] as num?)?.toInt() ?? (_now + ((j['expires_in'] as num?)?.toInt() ?? 3600));
    final u = j['user'];
    if (u is Map) {
      userId = u['id'];
      email = u['email'] ?? email;
    }
    _save();
  }

  Future<void> _ensureToken() async {
    if (refreshToken == null || _now < expiresAt - 60) return;
    final r = await httpReq('POST', '$url/auth/v1/token?grant_type=refresh_token', headers: _h(auth: false), body: jsonEncode({'refresh_token': refreshToken}));
    if (r.ok) {
      _session(r.json as Map);
    } else if (r.status == 400 || r.status == 401) {
      _signedOutLocally('Oturumun sona erdi; tekrar giriş yap.');
      throw const SyncError('Oturumun sona erdi; tekrar giriş yap.');
    } else {
      throw SyncError(_err(r));
    }
  }

  // ---------- hesap ----------
  /// Kayıt; e-posta onayı gerekiyorsa false döner.
  Future<bool> signUp(String mail, String pass, String name) async {
    if (!configured) throw const SyncError('Sunucu ayarları eksik.');
    final r = await httpReq('POST', '$url/auth/v1/signup',
        headers: _h(auth: false),
        body: jsonEncode({
          'email': mail.trim(),
          'password': pass,
          'data': {'name': name.trim()}
        }));
    if (!r.ok) throw SyncError(_err(r));
    final j = r.json as Map;
    email = mail.trim();
    displayName = name.trim();
    if (j['access_token'] != null) {
      _session(j);
      notifyListeners();
      return true;
    }
    _save();
    notifyListeners();
    return false;
  }

  Future<void> signIn(String mail, String pass) async {
    if (!configured) throw const SyncError('Sunucu ayarları eksik.');
    final r =
        await httpReq('POST', '$url/auth/v1/token?grant_type=password', headers: _h(auth: false), body: jsonEncode({'email': mail.trim(), 'password': pass}));
    if (!r.ok) throw SyncError(_err(r));
    final j = r.json as Map;
    _session(j);
    final meta = (j['user'] as Map?)?['user_metadata'];
    if (meta is Map && (meta['name'] ?? '').toString().isNotEmpty) displayName = meta['name'];
    await _loadHousehold();
    notifyListeners();
  }

  Future<void> resetPassword(String mail) async {
    final r = await httpReq('POST', '$url/auth/v1/recover', headers: _h(auth: false), body: jsonEncode({'email': mail.trim()}));
    if (!r.ok) throw SyncError(_err(r));
  }

  void _signedOutLocally(String? msg) {
    accessToken = refreshToken = userId = householdId = householdName = inviteCode = null;
    members = [];
    dirty.clear();
    lastPull = '1970-01-01T00:00:00Z';
    status = 'off';
    error = msg;
    _poll?.cancel();
    _save();
    notifyListeners();
  }

  Future<void> signOut() async {
    try {
      await httpReq('POST', '$url/auth/v1/logout', headers: _h());
    } catch (_) {}
    _signedOutLocally(null);
  }

  // ---------- hane ----------
  Future<void> _loadHousehold() async {
    final r = await _req('GET', '/rest/v1/members?select=household_id,role,display_name,households(name,invite_code)&user_id=eq.$userId');
    if (!r.ok) throw SyncError(_err(r));
    final l = r.json as List;
    if (l.isEmpty) {
      householdId = householdName = inviteCode = null;
    } else {
      final m = l.first as Map;
      householdId = m['household_id'];
      householdName = (m['households'] as Map?)?['name'];
      inviteCode = (m['households'] as Map?)?['invite_code'];
      displayName ??= m['display_name'];
    }
    _save();
    if (inHousehold) await loadMembers();
  }

  Future<void> loadMembers() async {
    if (!inHousehold) return;
    final r = await _req('GET', '/rest/v1/members?select=user_id,display_name,role&household_id=eq.$householdId&order=joined_at.asc');
    if (r.ok) {
      members = [for (final m in r.json as List) Member(m['user_id'], (m['display_name'] ?? 'Üye').toString(), (m['role'] ?? 'uye').toString())];
      notifyListeners();
    }
  }

  /// Hane kurar; bu cihazdaki kayıtlar haneye yüklenir.
  Future<void> createHousehold(String name) async {
    final r = await _req('POST', '/rest/v1/rpc/create_household', body: {'p_name': name, 'p_display': displayName ?? email});
    if (!r.ok) throw SyncError(_err(r));
    _joined(r.json as Map, uploadLocal: true);
  }

  /// Davet koduyla katılır. [keepLocal]: bu cihazdaki kayıtlar da haneye eklensin mi.
  Future<void> joinHousehold(String code, {required bool keepLocal}) async {
    final r = await _req('POST', '/rest/v1/rpc/join_household', body: {'p_code': code, 'p_display': displayName ?? email});
    if (!r.ok) throw SyncError(_err(r));
    if (!keepLocal) st.replaceAll({});
    _joined(r.json as Map, uploadLocal: keepLocal);
  }

  void _joined(Map j, {required bool uploadLocal}) {
    householdId = j['id'];
    householdName = j['name'];
    inviteCode = j['invite_code'];
    lastPull = '1970-01-01T00:00:00Z';
    dirty.clear();
    if (uploadLocal) {
      final now = DateTime.now().millisecondsSinceEpoch;
      for (final id in st.items.keys) {
        dirty[id] = now;
      }
    }
    status = 'idle';
    _save();
    notifyListeners();
    _startPolling();
    loadMembers();
    syncNow();
  }

  Future<String> newInviteCode() async {
    final r = await _req('POST', '/rest/v1/rpc/new_invite_code', body: {'p_household': householdId});
    if (!r.ok) throw SyncError(_err(r));
    inviteCode = (r.json ?? '').toString();
    _save();
    notifyListeners();
    return inviteCode!;
  }

  /// Haneden ayrılır; bu cihazdaki kayıtlar yerinde kalır.
  Future<void> leaveHousehold() async {
    final r = await _req('DELETE', '/rest/v1/members?household_id=eq.$householdId&user_id=eq.$userId');
    if (!r.ok) throw SyncError(_err(r));
    householdId = householdName = inviteCode = null;
    members = [];
    dirty.clear();
    status = 'off';
    _poll?.cancel();
    _save();
    notifyListeners();
  }

  // ---------- eşitleme ----------
  void _onLocal(String id) {
    if (!signedIn || !inHousehold) return;
    dirty[id] = DateTime.now().millisecondsSinceEpoch;
    _save();
    _t?.cancel();
    _t = Timer(const Duration(milliseconds: 1500), syncNow);
  }

  void _startPolling() {
    _poll?.cancel();
    _poll = Timer.periodic(const Duration(seconds: 45), (_) => syncNow());
  }

  /// Önce bekleyen değişiklikleri gönderir, sonra sunucudaki yenileri alır.
  Future<void> syncNow() async {
    if (!signedIn || !inHousehold || !configured) return;
    if (_busy) {
      _again = true;
      return;
    }
    _busy = true;
    status = 'busy';
    notifyListeners();
    try {
      await _push();
      await _pull();
      status = 'idle';
      error = null;
      lastSync = DateTime.now();
    } on SyncError catch (e) {
      status = signedIn ? 'error' : 'off';
      error = e.msg;
    } catch (e) {
      status = 'offline';
      error = 'Bağlantı kurulamadı; değişiklikler bu cihazda saklanıyor ve bağlantı gelince gönderilecek.';
    } finally {
      _busy = false;
      _save();
      notifyListeners();
    }
    if (_again) {
      _again = false;
      unawaited(syncNow());
    }
  }

  Future<void> _push() async {
    while (dirty.isNotEmpty) {
      final batch = dirty.keys.take(200).toList();
      final stamps = {for (final id in batch) id: dirty[id]};
      final rows = [
        for (final id in batch)
          {
            'household_id': householdId,
            'id': id,
            'data': st.items[id] ?? {},
            'deleted': !st.items.containsKey(id),
          }
      ];
      final r = await _req('POST', '/rest/v1/items?on_conflict=household_id,id', body: rows, extra: {'Prefer': 'resolution=merge-duplicates,return=minimal'});
      if (!r.ok) throw SyncError(_err(r));
      // gönderim sırasında yeniden değişenleri koru
      for (final id in batch) {
        if (dirty[id] == stamps[id]) dirty.remove(id);
      }
    }
  }

  Future<void> _pull() async {
    for (var page = 0; page < 50; page++) {
      final since = Uri.encodeQueryComponent(lastPull);
      final r = await _req(
          'GET', '/rest/v1/items?select=id,data,deleted,updated_at&household_id=eq.$householdId&updated_at=gt.$since&order=updated_at.asc&limit=500');
      if (!r.ok) throw SyncError(_err(r));
      final l = r.json as List;
      final changes = <String, Item?>{};
      for (final row in l) {
        final id = row['id'].toString();
        lastPull = row['updated_at'].toString();
        if (dirty.containsKey(id)) continue; // bu cihazdaki daha yeni değişiklik gönderilecek
        if (row['deleted'] == true) {
          if (st.items.containsKey(id)) changes[id] = null;
        } else if (row['data'] is Map) {
          changes[id] = (row['data'] as Map).cast<String, dynamic>();
        }
      }
      st.applyRemote(changes);
      if (l.length < 500) break;
    }
  }

  String get statusText => switch (status) {
        'busy' => 'Eşitleniyor…',
        'idle' => lastSync == null ? 'Eşitlendi' : 'Eşitlendi ${lastSync!.hour.toString().padLeft(2, '0')}:${lastSync!.minute.toString().padLeft(2, '0')}',
        'error' => error ?? 'Eşitleme hatası',
        'offline' => 'Çevrimdışı · ${dirty.length} değişiklik bekliyor',
        _ => 'Bu cihazda',
      };
}
