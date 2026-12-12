import 'admin_contract.dart';
import 'module_sync.dart';
import 'private_cleanup.dart';

import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../telegram/bridge.dart';

import '../../data/catalog.dart';
import '../../repositories/local_repository_base.dart';
import '../../repositories/local_repository_web.dart';

String newMutationId() => List.generate(
  24,
  (_) => Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'),
).join();
Uri accountEndpoint(String base, String path) {
  final uri = Uri.parse(base);
  if (uri.scheme != 'https' ||
      uri.host.isEmpty ||
      uri.userInfo.isNotEmpty ||
      uri.hasQuery ||
      uri.hasFragment) {
    throw const FormatException('HTTPS server manzili kerak');
  }
  final relative = Uri.parse(path);
  if (!path.startsWith('/') || relative.hasAuthority || relative.hasFragment) {
    throw const FormatException('Invalid API path');
  }
  return uri.replace(
    path: relative.path,
    query: relative.hasQuery ? relative.query : null,
  );
}

class AccountApi {
  final String base;
  AccountApi(this.base);
  Future<Map<String, dynamic>> call(
    String method,
    String path, {
    String? token,
    Map<String, dynamic>? data,
  }) async {
    final endpoint = accountEndpoint(base, path);
    final response = http.Request(method, endpoint)..followRedirects = false;
    response.headers['Content-Type'] = 'application/json';
    if (token != null) response.headers['Authorization'] = 'Bearer $token';
    if (data != null) response.body = jsonEncode(data);
    final client = http.Client();
    try {
      final streamed = await client
          .send(response)
          .timeout(const Duration(seconds: 15));
      final body = await streamed.stream.bytesToString().timeout(
        const Duration(seconds: 15),
      );
      if (streamed.statusCode == 409) {
        throw AccountConflict(body.isNotEmpty ? body : null);
      }
      if (streamed.statusCode == 401) throw const AccountExpired();
      if (streamed.statusCode == 403) {
        throw AccountForbidden(body.isNotEmpty ? body : null);
      }
      if (streamed.statusCode == 400) {
        throw AccountBadRequest(body.isNotEmpty ? body : null);
      }
      if (streamed.statusCode >= 300) {
        throw StateError('Server request failed: ${streamed.statusCode}');
      }
      return body.isEmpty
          ? {}
          : Map<String, dynamic>.from(jsonDecode(body) as Map);
    } finally {
      client.close();
    }
  }
}

class AccountConflict implements Exception {
  final String? message;
  const AccountConflict([this.message]);
  @override
  String toString() => message ?? 'AccountConflict';
}

class AccountExpired implements Exception {
  const AccountExpired();
}

class AccountForbidden implements Exception {
  final String? message;
  const AccountForbidden([this.message]);
  @override
  String toString() => message ?? 'AccountForbidden';
}

class AccountBadRequest implements Exception {
  final String? message;
  const AccountBadRequest([this.message]);
  @override
  String toString() => message ?? 'AccountBadRequest';
}

class QueuedAccountRepository implements LocalRepository {
  final FileRepository local, queue;
  final VoidCallback onQueued;
  QueuedAccountRepository(this.local, this.queue, this.onQueued);
  @override
  Future<Map<String, dynamic>?> read() => local.read();
  @override
  Future<void> write(Map<String, dynamic> data) async {
    await local.write(data);
    // Durable outbox: one latest snapshot, no accumulating duplicate results.
    await queue.write({
      'schemaVersion': 1,
      'mutation': newMutationId(),
      'snapshot': cloudSnapshot(data),
    });
    onQueued();
  }
}

typedef AccountApiFactory = AccountApi Function(String base);

class AccountController extends ChangeNotifier {
  static final base = const String.fromEnvironment('USTOZ_API_URL').isNotEmpty
      ? const String.fromEnvironment('USTOZ_API_URL')
      : Uri.base.origin;
  static const clientId = String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');
  static const iosClientId = String.fromEnvironment('GOOGLE_IOS_CLIENT_ID');
  final DemoState guest;
  late DemoState active;
  String? uid, token, nickname, avatar;
  List<Map<String, dynamic>> identities = [];
  List<String> roles = [];
  String status = 'active';
  bool _disposed = false;
  Object? _loginAttempt;
  int loginCancellationCount = 0;
  bool get loginInProgress => _loginAttempt != null;

  bool _ownsLogin(Object attempt) =>
      !_disposed && identical(_loginAttempt, attempt);

  void _checkLogin(Object attempt) {
    if (!_ownsLogin(attempt)) throw StateError('Login attempt ended');
  }

  void cancelLogin({bool notify = true}) {
    if (!loginInProgress) return;
    _loginAttempt = null;
    loginCancellationCount++;
    busy = false;
    message = 'Kirish bekor qilindi. Lokal ma’lumotlar saqlandi.';
    if (notify && !_disposed) notifyListeners();
  }

  bool initialized = false;
  bool bound = false, busy = false, conflict = false;
  String message = 'Mehmon rejimi. Ma’lumotlar shu qurilmada.';
  Timer? timer;
  FileRepository? local, queue, metadata;
  String sessionProvider = 'telegram';
  String get providerLabel =>
      sessionProvider == 'google' ? 'Google' : 'Telegram';
  String get loginLabel => 'Telegram bilan kirish';
  String get setupMessage =>
      'Ilovani @ustozjurnalistbot orqali oching. HTTPS server sozlangan bo‘lishi kerak.';
  bool get configured =>
      base.startsWith('https://') &&
      (telegramInitData.isNotEmpty || clientId.isNotEmpty);
  bool get canLoginPrimary =>
      base.startsWith('https://') && telegramInitData.isNotEmpty;
  bool get canLoginApple => false;
  bool get canLinkApple => false;
  bool get isAppleLinked => identities.any((i) => i['provider'] == 'apple');
  Future<void> loginApple() async => throw UnsupportedError('Native iOS only');
  Future<void> linkAppleInteractive() async =>
      throw UnsupportedError('Native iOS only');
  bool get canLinkGoogle => configured && signedIn;
  bool get canLinkTelegram =>
      base.startsWith('https://') && telegramInitData.isNotEmpty;
  bool get signedIn => uid != null && token != null;
  bool get accountActive => bound && signedIn;
  String? storageUid;
  bool get hasLocalAccount => storageUid != null;
  bool get isSuperAdmin => roles.contains('superadmin');
  bool get isAdmin => isSuperAdmin || roles.contains('admin');
  bool get isEditor => isAdmin || roles.contains('editor');
  bool get isGoogleLinked => identities.any((i) => i['provider'] == 'google');
  bool get isTelegramLinked =>
      identities.any((i) => i['provider'] == 'telegram');
  final AccountApiFactory _apiFactory;
  AccountController(this.guest, {AccountApiFactory? apiFactory})
    : _apiFactory = apiFactory ?? ((base) => AccountApi(base)) {
    active = guest;
    storageUid = null;
  }
  AccountApi _api() => _apiFactory(base);
  Future<void> initialize() async {
    initializeTelegram();
    // Sessions are memory-only; fresh signed Telegram launch data is exchanged
    // again on each launch. Guest data is never automatically uploaded.
    if (hasLocalAccount) {
      await captureExistingModules(
        active,
        'account:$base:$storageUid',
        localOnly: true,
      );
    }
    timer = Timer.periodic(const Duration(seconds: 30), (_) => sync());
    initialized = true;
    notifyListeners();
  }

  void _queued() {
    if (busy) return; // Do not publish a half-completed account transition.
    message = 'O‘zgarishlar telefonda saqlandi. Sinxronlash kutilmoqda.';
    notifyListeners();
  }

  Future<void> _meta(int revision) async => metadata!.write({
    'schemaVersion': 1,
    'revision': revision,
    'bound': bound,
    'nickname': nickname,
    'avatar': avatar,
  });
  Future<void> login() => _login(
    provider: 'telegram',
    enabled: canLoginPrimary,
    data: {'init_data': telegramInitData},
  );

  Future<void> loginGoogleCredential(String credential) => _login(
    provider: 'google',
    enabled: base.startsWith('https://') && clientId.isNotEmpty,
    data: {'id_token': credential},
  );

  Future<void> _login({
    required String provider,
    required bool enabled,
    required Map<String, dynamic> data,
  }) async {
    if (busy || !initialized || signedIn || _disposed) return;
    if (!enabled) {
      message = 'Hisobga kirish hozir mavjud emas. Mehmon rejimi ishlaydi.';
      notifyListeners();
      return;
    }
    final attempt = Object();
    _loginAttempt = attempt;
    busy = true;
    notifyListeners();
    String? candidateToken;
    DemoState? candidateState;
    try {
      final api = _api();
      final response = await api.call('POST', '/v1/auth/$provider', data: data);
      candidateToken = response['session_token'] as String?;
      final candidateUid = response['user_id'];
      if (candidateToken == null ||
          candidateToken.isEmpty ||
          candidateUid is! String ||
          !RegExp(r'^[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}$')
              .hasMatch(candidateUid)) {
        throw const FormatException('Invalid account session');
      }
      _checkLogin(attempt);
      final account = await api.call(
        'GET',
        '/v1/me/account',
        token: candidateToken,
      );
      _checkLogin(attempt);
      if (account['user_id'] != candidateUid || account['status'] != 'active') {
        throw const FormatException('Account session mismatch');
      }
      final identityResult = await api.call(
        'GET',
        '/v1/me/identities',
        token: candidateToken,
      );
      _checkLogin(attempt);
      final candidateIdentities = (identityResult['identities'] as List)
          .map((entry) => Map<String, dynamic>.from(entry as Map))
          .toList();
      if (!candidateIdentities.any((entry) => entry['provider'] == provider)) {
        throw const FormatException('Session provider is absent from account');
      }
      final candidateRoles = List<String>.from(account['roles'] as List);
      final candidateNickname = account['nickname'] as String?;
      final candidateAvatar = account['avatar'] as String?;
      final prefix = 'ustoz.account.$candidateUid';
      final candidateLocal = FileRepository('$prefix.snapshot');
      final candidateQueue = FileRepository('$prefix.outbox');
      final candidateMeta = FileRepository('$prefix.meta');
      final prior = await candidateMeta.read();
      _checkLogin(attempt);
      final candidateBound = prior?['bound'] == true;
      if (candidateBound) {
        candidateState = await DemoState.restore(
          QueuedAccountRepository(candidateLocal, candidateQueue, _queued),
        );
        _checkLogin(attempt);
        if (candidateState.readOnly) {
          throw StateError('Account repository is not ready');
        }
        await captureExistingModules(
          candidateState,
          'account:$base:$candidateUid',
          localOnly: true,
        );
      }
      _checkLogin(attempt);
      await candidateMeta.write({
        'schemaVersion': 1,
        'revision': (prior?['revision'] as int?) ?? 0,
        'bound': candidateBound,
        'nickname': candidateNickname,
        'avatar': candidateAvatar,
      });
      _checkLogin(attempt);
      uid = candidateUid;
      token = candidateToken;
      sessionProvider = provider;
      nickname = candidateNickname;
      avatar = candidateAvatar;
      identities = candidateIdentities;
      roles = candidateRoles;
      status = 'active';
      local = candidateLocal;
      queue = candidateQueue;
      metadata = candidateMeta;
      bound = candidateBound;
      storageUid = candidateBound ? candidateUid : null;
      active = candidateState ?? guest;
      conflict = false;
      message = bound
          ? 'Akkaunt ochildi.'
          : 'Akkaunt ochildi. Ma’lumotlarni bog‘lash usulini tanlang.';
    } catch (_) {
      candidateState?.dispose();
      if (candidateToken != null && candidateToken.isNotEmpty) {
        try {
          await _api().call('POST', '/v1/auth/logout', token: candidateToken);
        } catch (_) {
          debugPrint('Pending account session could not be revoked.');
        }
      }
      if (_ownsLogin(attempt)) message = 'Kirish bajarilmadi. Hisob, internet va serverni tekshiring. Lokal nusxa saqlandi.';
    } finally {
      if (_ownsLogin(attempt)) {
        _loginAttempt = null;
        busy = false;
        notifyListeners();
      }
    }
  }

  Future<void> revokeOtherSessions() async {
    await AccountApi(base)
        .call('POST', '/v1/me/sessions/revoke-others', token: token);
    message = 'Boshqa qurilmalardagi sessiyalar bekor qilindi.';
    notifyListeners();
  }

  Future<void> setNickname(String value) async {
    final result = await AccountApi(
      base,
    ).call('PUT', '/v1/me/nickname', token: token, data: {'nickname': value});
    nickname = result['nickname'];
    final m = await metadata!.read();
    await _meta(m?['revision'] ?? 0);
    notifyListeners();
  }

  Future<void> fetchAccountDetails() async {
    final requestedToken = token, requestedUid = uid;
    if (requestedToken == null) return;
    try {
      final accountRes = await _api().call(
        'GET',
        '/v1/me/account',
        token: requestedToken,
      );
      final idRes = await _api().call(
        'GET',
        '/v1/me/identities',
        token: requestedToken,
      );
      if (_disposed || token != requestedToken || uid != requestedUid) return;
      status = (accountRes['status'] as String?) ?? 'active';
      roles = List<String>.from(accountRes['roles'] as List? ?? []);
      nickname = (accountRes['nickname'] as String?) ?? nickname;
      avatar = (accountRes['avatar'] as String?) ?? avatar;
      identities = (idRes['identities'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      notifyListeners();
    } on AccountExpired {
      _invalidateSession(
        requestedToken,
        requestedUid,
        'Sessiya tugagan. Qayta kiring. Lokal qoralamalar saqlandi.',
      );
    } on AccountForbidden {
      _invalidateSession(
        requestedToken,
        requestedUid,
        'Hisobga kirish cheklangan. Lokal qoralamalar saqlandi.',
      );
    } catch (_) {
      if (_disposed || token != requestedToken || uid != requestedUid) return;
      roles = [];
      notifyListeners();
    }
  }

  void _invalidateSession(
    String? requestedToken,
    String? requestedUid,
    String reason,
  ) {
    if (_disposed || token != requestedToken || uid != requestedUid) return;
    token = null;
    roles = [];
    identities = [];
    nickname = null;
    avatar = null;
    active = guest;
    storageUid = null;
    bound = false;
    conflict = false;
    message = reason;
    notifyListeners();
  }

  Future<void> linkGoogle(String idToken) async {
    if (token == null) throw const AccountExpired();
    await AccountApi(base).call(
      'POST',
      '/v1/auth/link/google',
      token: token,
      data: {'id_token': idToken},
    );
    await fetchAccountDetails();
    message = 'Google hisobi muvaffaqiyatli bog‘landi.';
    notifyListeners();
  }

  Future<void> linkGoogleInteractive() async {
    throw UnsupportedError(
      'Veb muhitda Google Sign-In hozircha qo‘llab-quvvatlanmaydi',
    );
  }

  Future<void> linkTelegram(String initData) async {
    if (token == null) throw const AccountExpired();
    await AccountApi(base).call(
      'POST',
      '/v1/auth/link/telegram',
      token: token,
      data: {'init_data': initData},
    );
    await fetchAccountDetails();
    message = 'Telegram hisobi muvaffaqiyatli bog‘landi.';
    notifyListeners();
  }

  Future<void> linkTelegramCurrent() async {
    if (telegramInitData.isEmpty) {
      throw const FormatException('Telegram initData topilmadi');
    }
    await linkTelegram(telegramInitData);
  }

  Future<void> unlinkIdentity(String provider) async {
    if (token == null) throw const AccountExpired();
    if (identities.length <= 1) {
      throw const AccountBadRequest('Oxirgi kirish usulini uzib bo‘lmaydi');
    }
    await AccountApi(base)
        .call('DELETE', '/v1/auth/link/$provider', token: token);
    await fetchAccountDetails();
    message = '$provider hisobi uzildi.';
    notifyListeners();
  }

  Future<Map<String, dynamic>> fetchAdminUsers({
    int limit = 50,
    int offset = 0,
    String? search,
  }) async {
    final path = AdminContract.users(
      limit: limit,
      offset: offset,
      search: search,
    );
    return AccountApi(base).call('GET', path, token: token);
  }

  Future<Map<String, dynamic>> setAdminUserStatus(
    String targetUid,
    String status,
  ) async {
    return AccountApi(base).call(
      'POST',
      '/v1/admin/users/$targetUid/status',
      token: token,
      data: {'status': status},
    );
  }

  Future<Map<String, dynamic>> grantAdminRole(
    String targetUid,
    String role,
  ) async {
    return AccountApi(base).call(
      'POST',
      '/v1/admin/roles',
      token: token,
      data: AdminContract.grant(targetUid, role),
    );
  }

  Future<Map<String, dynamic>> revokeAdminRole(
    String targetUid,
    String role,
  ) async {
    return AccountApi(base)
        .call('DELETE', '/v1/admin/roles/$targetUid/$role', token: token);
  }

  Future<Map<String, dynamic>> fetchAdminAudit({
    int limit = 50,
    int offset = 0,
  }) async {
    return AccountApi(
      base,
    ).call('GET', '/v1/admin/audit?limit=$limit&offset=$offset', token: token);
  }

  Future<Map<String, dynamic>> fetchAdminStats() async {
    return AccountApi(base).call('GET', '/v1/admin/stats', token: token);
  }

  Future<Map<String, dynamic>> fetchAdminContent({
    int limit = 50,
    int offset = 0,
  }) async {
    return AccountApi(base).call(
      'GET',
      '/v1/admin/content?limit=$limit&offset=$offset',
      token: token,
    );
  }

  Future<Map<String, dynamic>> fetchAdminContentDetail(String key) =>
      AccountApi(base).call('GET', AdminContract.content(key), token: token);

  Future<Map<String, dynamic>> updateAdminContent(
    String contentKey, {
    String? status,
    Map<String, dynamic>? payload,
  }) async {
    final data = <String, dynamic>{};
    if (status != null) data['status'] = status;
    if (payload != null) data['payload'] = payload;
    return _api().call(
      'PUT',
      AdminContract.content(contentKey),
      token: token,
      data: data,
    );
  }

  Future<Map<String, dynamic>> callPrivate(
    String method,
    String path, {
    Map<String, dynamic>? data,
    bool authorized = true,
  }) => _api().call(method, path, token: authorized ? token : null, data: data);
  bool canOffer(String provider) => provider == 'telegram' && configured;
  Future<void> offerProvider(String id, String provider) async {
    if (!canOffer(provider)) throw UnsupportedError('Provider unavailable');
    await callPrivate(
      'POST',
      '/v1/auth/link/requests/$id/offer',
      authorized: false,
      data: {'init_data': telegramInitData},
    );
  }

  Future<LocalRepository> chatDraftRepository(String ownerId) async {
    if (!RegExp(r'^[a-f0-9-]{36}$').hasMatch(ownerId)) {
      throw const FormatException('Account scope');
    }
    return FileRepository('ustoz.account.$ownerId.chat-draft');
  }

  Future<Map<String, dynamic>> remote() =>
      AccountApi(base).call('GET', '/v1/sync', token: token);
  Future<void> bindLocal({required bool replaceRemote}) async {
    await active.flush();
    final server = await remote();
    if (server['snapshot'] != null && !replaceRemote) {
      throw const AccountConflict();
    }
    // Preserve both variants before an explicit overwrite.
    await _backup('server', server);
    await _backup('local', active.toJson());
    active.moduleSyncConsent = true;
    await captureExistingModules(
      active,
      accountActive ? 'account:$base:$uid' : 'guest-local',
    );
    final snapshot = active.toJson();
    bound = true;
    await local!.write(snapshot);
    await _meta(server['revision']);
    await queue!.write({
      'schemaVersion': 1,
      'mutation': newMutationId(),
      'snapshot': snapshot,
    });
    active = await DemoState.restore(
      QueuedAccountRepository(local!, queue!, _queued),
    );
    storageUid = bound ? uid : null;
    conflict = false;
    notifyListeners();
    await sync();
  }

  Future<void> enableModuleSync() async {
    if (!signedIn || !bound) {
      throw const AccountBadRequest(
        'Avval lokal ma’lumotlarni akkauntga bog‘lang.',
      );
    }
    await _backup('before-module-sync', active.toJson());
    active.moduleSyncConsent = true;
    await captureExistingModules(active, 'account:$base:$uid');
    notifyListeners();
    await sync();
  }

  Future<void> restoreRemote() async {
    final server = await remote();
    if (server['snapshot'] == null) {
      throw const FormatException('Serverda nusxa yo‘q');
    }
    await active.flush();
    await _backup('local', active.toJson());
    await _backup('server', server);
    final snapshot = Map<String, dynamic>.from(server['snapshot']);
    // Validate with the existing model before switching. Guest is never overwritten.
    final memory = MemoryRepository();
    await memory.write(snapshot);
    final probe = await DemoState.restore(memory);
    if (probe.recoveryNotice != null || probe.readOnly) {
      throw const FormatException('Server nusxasi mos emas');
    }
    bound = true;
    await local!.write(snapshot);
    await _meta(server['revision']);
    await queue!.write({'schemaVersion': 1, 'snapshot': null});
    active = await DemoState.restore(
      QueuedAccountRepository(local!, queue!, _queued),
    );
    storageUid = bound ? uid : null;
    conflict = false;
    message = 'Server nusxasi tiklandi. Oldingi nusxa saqlandi.';
    notifyListeners();
  }

  Future<void> _backup(String name, Map<String, dynamic> data) async {
    // Backups use a schema envelope, and are scoped to verified server UID.
    await FileRepository('ustoz.account.$uid.backup.$name').write({
      'schemaVersion': 1,
      'savedAt': DateTime.now().toUtc().toIso8601String(),
      'data': data,
    });
  }

  Future<void> sync() async {
    if (busy || !configured) return;
    final requestedToken = token, requestedUid = uid;
    busy = true;
    try {
      if (!accountActive || conflict) return;
      await active.flush();
      final outbox = await queue!.read();
      if (outbox?['snapshot'] == null) {
        final server = await remote();
        if (_disposed || token != requestedToken || uid != requestedUid) return;
        final meta = await metadata!.read();
        if ((server['revision'] as int) > ((meta?['revision'] as int?) ?? 0)) {
          conflict = true;
          message = 'Serverda yangiroq nusxa bor. Tiklash uchun tanlov talab qilinadi.';
        }
        return;
      }
      final meta = await metadata!.read();
      final result = await AccountApi(base).call(
        'PUT',
        '/v1/sync',
        token: requestedToken,
        data: {
          'base_revision': meta?['revision'] ?? 0,
          'mutation_id': outbox!['mutation'],
          'snapshot': outbox['snapshot'],
        },
      );
      if (_disposed || token != requestedToken || uid != requestedUid) return;
      await _meta(result['revision']);
      final latest = await queue!.read();
      if (latest?['mutation'] == outbox['mutation']) {
        await queue!.write({'schemaVersion': 1, 'snapshot': null});
      }
      message = 'Akkaunt bilan sinxronlandi.';
    } on AccountConflict {
      conflict = true;
      message =
          'Telefonda va serverda turli nusxalar bor. Tanlov talab qilinadi.';
    } on AccountExpired {
      _invalidateSession(
        requestedToken,
        requestedUid,
        'Sessiya tugagan. Qayta kiring. Lokal nusxa saqlandi.',
      );
    } on AccountForbidden {
      _invalidateSession(
        requestedToken,
        requestedUid,
        'Hisobga kirish cheklangan. Lokal nusxa saqlandi.',
      );
    } catch (_) {
      message =
          'Serverga ulanilmadi. Lokal xizmatlar ishlaydi; navbat saqlandi.';
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> logout({bool deleteAccount = false}) async {
    if (loginInProgress && !deleteAccount) {
      cancelLogin();
      return;
    }
    if (busy) {
      throw const AccountBadRequest(
        'Sinxronlash tugashini kuting va qayta urining.',
      );
    }
    await active.flush();
    final deletingUid = uid;
    final outgoingToken = token;
    String? cleanupNotice;
    if (deleteAccount) {
      if (outgoingToken == null) throw const AccountExpired();
      await _api().call('DELETE', '/v1/me', token: outgoingToken);
    }
    if (deleteAccount && deletingUid != null) {
      try {
        await purgeAccountLocal('', deletingUid, base);
      } catch (_) {
        cleanupNotice = 'Server hisobi o‘chirildi; brauzerdagi ayrim nusxalarni tozalab bo‘lmadi.';
      }
    }
    uid = null;
    token = null;
    bound = false;
    conflict = false;
    nickname = null;
    avatar = null;
    identities = [];
    roles = [];
    status = 'active';
    active = guest;
    storageUid = null;
    message =
        cleanupNotice ??
        (deleteAccount
            ? 'Hisob va unga tegishli brauzer nusxalari o‘chirildi. Mehmon ma’lumotlari saqlandi.'
            : 'Akkaunt yopildi. Lokal nusxalar saqlandi.');
    notifyListeners();
    if (!deleteAccount && outgoingToken != null) {
      try {
        await _api().call('POST', '/v1/auth/logout', token: outgoingToken);
      } on AccountExpired {
        // Older servers return 401 for an already expired or revoked session.
      } catch (_) {
        if (!_disposed && token == null && !busy) {
          message = 'Lokal akkaunt yopildi. Server sessiyasi bekor qilingani tasdiqlanmadi.';
          notifyListeners();
        }
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    timer?.cancel();
    super.dispose();
  }
}

class AccountScope extends InheritedNotifier<AccountController> {
  const AccountScope({
    super.key,
    required AccountController controller,
    required super.child,
  }) : super(notifier: controller);
  static AccountController? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AccountScope>()?.notifier;
}
