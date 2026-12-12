import 'admin_contract.dart';
import 'module_sync.dart';
import 'private_cleanup.dart';

import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:path_provider/path_provider.dart';

import '../../data/catalog.dart';
import '../../repositories/local_repository.dart';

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

String googleSignInFailureMessage(
  GoogleSignInException error, {
  required bool isIOS,
}) => switch (error.code) {
  GoogleSignInExceptionCode.canceled =>
    isIOS
        ? 'Google orqali kirish bekor qilindi. Qayta urinib ko‘rishingiz mumkin.'
        : 'Google orqali kirish yakunlanmadi. Agar hisobni tanlagan bo‘lsangiz, Android OAuth package ID va release SHA-1 sozlamalarini tekshiring.',
  GoogleSignInExceptionCode.interrupted =>
    'Google orqali kirish uzilib qoldi. Ilovani qayta ochib urinib ko‘ring.',
  GoogleSignInExceptionCode.clientConfigurationError =>
    isIOS
        ? 'Google orqali kirish sozlamalari mos emas. Yordamga murojaat qiling.'
        : 'Google Android OAuth sozlamasi mos emas. Package ID, release SHA-1 va Web client ID ni tekshiring.',
  GoogleSignInExceptionCode.providerConfigurationError =>
    isIOS
        ? 'Google orqali kirish hozir mavjud emas. Keyinroq qayta urinib ko‘ring.'
        : 'Google Play xizmatlari yoki Google OAuth consent sozlamasi tayyor emas.',
  GoogleSignInExceptionCode.uiUnavailable => 'Google kirish oynasini ochib bo‘lmadi. Ilovani qayta ochib urinib ko‘ring.',
  GoogleSignInExceptionCode.userMismatch =>
    'Tanlangan Google hisobi joriy akkauntga mos kelmadi.',
  GoogleSignInExceptionCode.unknownError => 'Google orqali kirishda noma’lum xato yuz berdi. Internet va OAuth sozlamalarini tekshiring.',
};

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
    SecurityContext? context;
    // Only this local development server certificate is added. Normal chain,
    // hostname and expiry checks remain enabled; release builds use OS roots.
    if (kDebugMode &&
        (endpoint.host == '127.0.0.1' || endpoint.host == 'localhost')) {
      context = SecurityContext(withTrustedRoots: true);
      final certificate = await rootBundle.load(
        'assets/dev/localhost-test-ca.txt',
      );
      context.setTrustedCertificatesBytes(certificate.buffer.asUint8List());
    }
    final client = HttpClient(context: context)
      ..connectionTimeout = const Duration(seconds: 10);
    try {
      final request = await client
          .openUrl(method, endpoint)
          .timeout(const Duration(seconds: 12));
      request.followRedirects = false;
      request.headers.contentType = ContentType.json;
      if (token != null) {
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      }
      if (data != null) request.write(jsonEncode(data));
      final response = await request.close().timeout(
        const Duration(seconds: 15),
      );
      final body = await utf8.decoder
          .bind(response)
          .join()
          .timeout(const Duration(seconds: 15));
      if (response.statusCode == 409) {
        throw AccountConflict(body.isNotEmpty ? body : null);
      }
      if (response.statusCode == 401) throw const AccountExpired();
      if (response.statusCode == 403) {
        throw AccountForbidden(body.isNotEmpty ? body : null);
      }
      if (response.statusCode == 400) {
        throw AccountBadRequest(body.isNotEmpty ? body : null);
      }
      if (response.statusCode >= 300) {
        throw HttpException(
          'Server so‘rovni bajarmadi: ${response.statusCode}',
        );
      }
      return body.isEmpty
          ? {
              'appleRevocationManual':
                  response.headers.value('x-apple-revocation') == 'manual',
            }
          : Map<String, dynamic>.from(jsonDecode(body) as Map);
    } finally {
      client.close(force: true);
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
  static const base = String.fromEnvironment(
    'USTOZ_API_URL',
    defaultValue: 'https://ustoz-jurnalist-v2.onrender.com',
  );
  static const clientId = String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');
  static const iosClientId = String.fromEnvironment('GOOGLE_IOS_CLIENT_ID');
  final secure = const FlutterSecureStorage();
  final DemoState guest;
  late DemoState active;
  late Directory root;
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

  bool _providerOpen = false, _writingCredential = false;

  bool initialized = false;
  bool _initializing = false;
  bool bound = false, busy = false, conflict = false;
  String message = 'Mehmon rejimi. Ma’lumotlar shu qurilmada.';
  Timer? timer;
  FileRepository? local, queue, metadata;
  String get providerLabel => 'Google';
  String get loginLabel => 'Google bilan kirish';
  String get setupMessage =>
      'Bu qurilmada hisobga kirish hali sozlanmagan. Lokal xizmatlar ishlaydi.';
  bool get configured =>
      base.isNotEmpty &&
      ((clientId.isNotEmpty && (!Platform.isIOS || iosClientId.isNotEmpty)) ||
          canLoginApple);
  bool get canLoginApple =>
      Platform.isIOS && const bool.fromEnvironment('APPLE_LOGIN_ENABLED');
  bool get canLoginPrimary =>
      configured &&
      clientId.isNotEmpty &&
      (!Platform.isIOS || iosClientId.isNotEmpty);
  bool get canLinkApple => canLoginApple;
  bool get canLinkGoogle => canLoginPrimary;
  bool get isAppleLinked => identities.any((i) => i['provider'] == 'apple');
  String sessionProvider = 'google';
  String? appleSubject;
  bool get canLinkTelegram => signedIn;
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
  Future<void>? _googleInit;
  AccountController(this.guest, {AccountApiFactory? apiFactory})
    : _apiFactory = apiFactory ?? ((base) => AccountApi(base)) {
    active = guest;
    storageUid = null;
  }
  AccountApi _api() => _apiFactory(base);
  Future<void> initialize() async {
    if (_initializing || initialized) return;
    _initializing = true;
    try {
      root = await getApplicationSupportDirectory();
      final saved = await secure.read(key: 'ustoz-session');
      if (saved != null) {
        final session = jsonDecode(saved) as Map<String, dynamic>;
        if (session['server'] != base) {
          throw const FormatException('Server binding mismatch');
        }
        final provider = session['provider'] as String? ?? 'google';
        final subject = session['appleSubject'] as String?;
        if (Platform.isIOS &&
            provider == 'apple' &&
            subject != null &&
            await SignInWithApple.getCredentialState(subject) !=
                CredentialState.authorized) {
          throw const AccountExpired();
        }
        await _acceptSession(
          {'user_id': session['uid'], 'session_token': session['token']},
          provider: provider,
          subject: subject,
          restoring: true,
        );
      }
    } on AccountExpired {
      await _removeStoredSession();
      message = 'Sessiya tugagan. Qayta kiring. Lokal qoralamalar saqlandi.';
    } on AccountForbidden {
      await _removeStoredSession();
      message = 'Hisobga kirish cheklangan. Lokal qoralamalar saqlandi.';
    } catch (_) {
      message = 'Saqlangan sessiyani tekshirib bo‘lmadi. Qayta kiring. Lokal qoralamalar saqlandi.';
    } finally {
      _initializing = false;
      if (!_disposed) {
        timer = Timer.periodic(const Duration(seconds: 30), (_) => sync());
        initialized = true;
        notifyListeners();
      }
    }
  }

  Future<void> _removeStoredSession() async {
    try {
      await secure.delete(key: 'ustoz-session');
    } catch (_) {
      debugPrint('Account secure storage could not remove an invalid session.');
    }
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
  Future<void> login() async {
    if (!configured) {
      message = 'Bu qurilmada hisobga kirish hali sozlanmagan. Mehmon rejimi ishlaydi.';
      notifyListeners();
      return;
    }
    if (busy ||
        !initialized ||
        signedIn ||
        _disposed ||
        _providerOpen ||
        _writingCredential) {
      return;
    }
    final attempt = Object();
    _loginAttempt = attempt;
    busy = true;
    notifyListeners();
    try {
      accountEndpoint(base, '/v1/me');
      await AccountApi(base).call('GET', '/health');
      _checkLogin(attempt);
      message = 'HTTPS serverga ulandi. Google akkauntni tanlang.';
      notifyListeners();
      _googleInit ??= GoogleSignIn.instance.initialize(
        serverClientId: clientId,
        clientId: Platform.isIOS ? iosClientId : null,
      );
      await _googleInit;
      _checkLogin(attempt);
      _providerOpen = true;
      final GoogleSignInAccount google;
      try {
        google = await GoogleSignIn.instance.authenticate();
      } finally {
        _providerOpen = false;
      }
      _checkLogin(attempt);
      final idToken = google.authentication.idToken;
      if (idToken == null) {
        throw const GoogleSignInException(
          code: GoogleSignInExceptionCode.clientConfigurationError,
          description: 'Google returned no ID token',
        );
      }
      final response = await AccountApi(base)
          .call('POST', '/v1/auth/google', data: {'id_token': idToken});
      await _acceptSession(
        response,
        provider: 'google',
        attempt: attempt,
        photo: google.photoUrl,
      );
    } on GoogleSignInException catch (error) {
      debugPrint('Google Sign-In failed: ${error.code.name}');
      if (_ownsLogin(attempt)) {
        message = googleSignInFailureMessage(error, isIOS: Platform.isIOS);
      }
    } on HandshakeException {
      if (_ownsLogin(attempt)) message = 'Server HTTPS sertifikati tasdiqlanmadi. Xavfsiz ulanish sozlamalarini tekshiring.';
    } on SocketException {
      if (_ownsLogin(attempt)) message = 'MacBook serveriga ulanilmadi. Lokal xizmatlar ishlashda davom etadi.';
    } catch (_) {
      if (_ownsLogin(attempt)) message = 'Kirish bajarilmadi. Internet, Google va server sozlamalarini tekshiring.';
    } finally {
      if (_ownsLogin(attempt)) {
        _loginAttempt = null;
        busy = false;
        notifyListeners();
      }
    }
  }

  Future<void> _acceptSession(
    Map<String, dynamic> response, {
    required String provider,
    String? subject,
    String? photo,
    bool restoring = false,
    Object? attempt,
  }) async {
    void checkPending() {
      if (_disposed) throw StateError('Account controller disposed');
      if (attempt != null) _checkLogin(attempt);
    }

    final candidateUid = response['user_id'];
    final candidateToken = response['session_token'];
    if (candidateUid is! String ||
        !RegExp(r'^[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}$')
            .hasMatch(candidateUid) ||
        candidateToken is! String ||
        candidateToken.isEmpty) {
      throw const FormatException('Invalid account session');
    }
    DemoState? candidateState;
    try {
      checkPending();
      final api = _api();
      final account = await api.call(
        'GET',
        '/v1/me/account',
        token: candidateToken,
      );
      checkPending();
      if (account['user_id'] != candidateUid || account['status'] != 'active') {
        throw const FormatException('Account session mismatch');
      }
      final identityResult = await api.call(
        'GET',
        '/v1/me/identities',
        token: candidateToken,
      );
      checkPending();
      final candidateIdentities = (identityResult['identities'] as List)
          .map((entry) => Map<String, dynamic>.from(entry as Map))
          .toList();
      if (!candidateIdentities.any((entry) => entry['provider'] == provider)) {
        throw const FormatException('Session provider is absent from account');
      }
      final candidateRoles = List<String>.from(account['roles'] as List);
      final dir = Directory('${root.path}/accounts/$candidateUid');
      await dir.create(recursive: true);
      checkPending();
      final candidateLocal = FileRepository(
        File('${dir.path}/ecosystem-v1.json'),
      );
      final candidateQueue = FileRepository(File('${dir.path}/outbox.json'));
      final candidateMeta = FileRepository(File('${dir.path}/sync-meta.json'));
      final prior = await candidateMeta.read();
      checkPending();
      final candidateBound = prior?['bound'] == true;
      final candidateNickname = account['nickname'] as String?;
      final candidateAvatar = (account['avatar'] as String?) ?? photo;
      if (candidateBound) {
        candidateState = await DemoState.restore(
          QueuedAccountRepository(candidateLocal, candidateQueue, _queued),
        );
        checkPending();
        if (candidateState.readOnly) {
          throw StateError('Account repository is not ready');
        }
        await captureExistingModules(
          candidateState,
          'account:$base:$candidateUid',
          localOnly: true,
        );
      }
      checkPending();
      await candidateMeta.write({
        'schemaVersion': 1,
        'revision': (prior?['revision'] as int?) ?? 0,
        'bound': candidateBound,
        'nickname': candidateNickname,
        'avatar': candidateAvatar,
      });
      checkPending();
      if (!restoring) {
        _writingCredential = true;
        try {
          await secure.write(
            key: 'ustoz-session',
            value: jsonEncode({
              'uid': candidateUid,
              'token': candidateToken,
              'server': base,
              'provider': provider,
              'appleSubject': subject,
            }),
          );
          checkPending();
        } catch (_) {
          await _removeStoredSession();
          rethrow;
        } finally {
          _writingCredential = false;
        }
      }
      uid = candidateUid;
      token = candidateToken;
      sessionProvider = provider;
      appleSubject = subject;
      roles = candidateRoles;
      identities = candidateIdentities;
      status = 'active';
      nickname = candidateNickname;
      avatar = candidateAvatar;
      local = candidateLocal;
      queue = candidateQueue;
      metadata = candidateMeta;
      bound = candidateBound;
      active = candidateState ?? guest;
      storageUid = candidateBound ? candidateUid : null;
      conflict = false;
      message = bound
          ? 'Akkaunt ochildi.'
          : 'Akkaunt ochildi. Lokal yoki server ma’lumotini tanlang.';
    } catch (_) {
      candidateState?.dispose();
      if (!restoring) {
        try {
          await _api().call('POST', '/v1/auth/logout', token: candidateToken);
        } catch (_) {
          debugPrint('Pending account session could not be revoked.');
        }
      }
      rethrow;
    }
  }

  Future<Map<String, dynamic>> _appleCredential({Object? attempt}) async {
    if (!canLoginApple) {
      throw UnsupportedError('Apple kirishi hali sozlanmagan');
    }
    final challenge = await _api().call('POST', '/v1/auth/apple/challenge');
    if (attempt != null) _checkLogin(attempt);
    final credential = await SignInWithApple.getAppleIDCredential(
      scopes: [
        AppleIDAuthorizationScopes.email,
        AppleIDAuthorizationScopes.fullName,
      ],
      nonce: challenge['nonce_hash'] as String,
      state: challenge['state'] as String,
    );
    if (credential.identityToken == null ||
        credential.state != challenge['state']) {
      throw const AccountExpired();
    }
    return {
      'challenge_id': challenge['challenge_id'],
      'state': credential.state,
      'id_token': credential.identityToken,
      'authorization_code': credential.authorizationCode,
    };
  }

  Future<void> loginApple() async {
    if (busy ||
        !initialized ||
        signedIn ||
        _disposed ||
        _providerOpen ||
        _writingCredential) {
      return;
    }
    final attempt = Object();
    _loginAttempt = attempt;
    busy = true;
    notifyListeners();
    try {
      _providerOpen = true;
      final Map<String, dynamic> payload;
      try {
        payload = await _appleCredential(attempt: attempt);
      } finally {
        _providerOpen = false;
      }
      _checkLogin(attempt);
      final response = await _api().call(
        'POST',
        '/v1/auth/apple',
        data: payload,
      );
      await _acceptSession(
        response,
        provider: 'apple',
        attempt: attempt,
        subject: response['apple_subject'] as String?,
      );
    } on SignInWithAppleAuthorizationException {
      if (_ownsLogin(attempt)) message = 'Apple kirishi bekor qilindi yoki Apple hisobi tayyor emas. Qoralamalar saqlandi.';
    } catch (_) {
      if (_ownsLogin(attempt)) message = 'Apple kirishini bajarib bo‘lmadi. Hisob, internet va server sozlamalarini tekshiring.';
    } finally {
      if (_ownsLogin(attempt)) {
        _loginAttempt = null;
        busy = false;
        notifyListeners();
      }
    }
  }

  Future<void> linkAppleInteractive() async {
    if (!signedIn) throw const AccountExpired();
    final payload = await _appleCredential();
    await _api().call(
      'POST',
      '/v1/auth/link/apple',
      token: token,
      data: payload,
    );
    await fetchAccountDetails();
  }

  Future<void> loginGoogleCredential(String credential) async =>
      throw UnsupportedError('Use native Google authentication');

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
      await _invalidateSession(
        requestedToken,
        requestedUid,
        'Sessiya tugagan. Qayta kiring. Lokal qoralamalar saqlandi.',
      );
    } on AccountForbidden {
      await _invalidateSession(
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

  Future<void> _invalidateSession(
    String? requestedToken,
    String? requestedUid,
    String reason,
  ) async {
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
    try {
      await secure.delete(key: 'ustoz-session');
    } catch (_) {
      message =
          '$reason Qurilmadagi eski sessiyani xavfsiz xotiradan o‘chirib bo‘lmadi.';
    }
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
    if (token == null) throw const AccountExpired();
    _googleInit ??= GoogleSignIn.instance.initialize(
      serverClientId: clientId,
      clientId: Platform.isIOS ? iosClientId : null,
    );
    await _googleInit;
    final google = await GoogleSignIn.instance.authenticate();
    final idToken = google.authentication.idToken;
    if (idToken == null) throw const AccountExpired();
    await linkGoogle(idToken);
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
    throw UnsupportedError(
      'Native muhitda avtomatik Telegram bog‘lash mavjud emas',
    );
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
  bool canOffer(String provider) => provider == 'google' && canLoginPrimary;
  Future<void> offerProvider(String id, String provider) async {
    if (!canOffer(provider)) throw UnsupportedError('Provider unavailable');
    _googleInit ??= GoogleSignIn.instance.initialize(
      serverClientId: clientId,
      clientId: Platform.isIOS ? iosClientId : null,
    );
    await _googleInit;
    final account = await GoogleSignIn.instance.authenticate();
    final credential = account.authentication.idToken;
    if (credential == null) throw const AccountExpired();
    await callPrivate(
      'POST',
      '/v1/auth/link/requests/$id/offer',
      authorized: false,
      data: {'id_token': credential},
    );
  }

  Future<LocalRepository> chatDraftRepository(String ownerId) async {
    if (!RegExp(r'^[a-f0-9-]{36}$').hasMatch(ownerId)) {
      throw const FormatException('Account scope');
    }
    return FileRepository(
      File('${root.path}/accounts/$ownerId/chat-draft.json'),
    );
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
    final file = File(
      '${local!.file.parent.path}/$name-${DateTime.now().microsecondsSinceEpoch}.json',
    );
    await file.writeAsString(jsonEncode(data), flush: true);
  }

  Future<void> sync() async {
    if (busy || !configured) return;
    final requestedToken = token, requestedUid = uid;
    busy = true;
    try {
      await _revokePending();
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
      await _invalidateSession(
        requestedToken,
        requestedUid,
        'Sessiya tugagan. Google orqali qayta kiring. Lokal nusxa saqlandi.',
      );
    } on AccountForbidden {
      await _invalidateSession(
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

  Future<void> _revokePending() async {
    final raw = await secure.read(key: 'ustoz-revocations');
    final pending = raw == null
        ? <Map<String, dynamic>>[]
        : List<Map<String, dynamic>>.from(
            (jsonDecode(raw) as List).map(
              (x) => Map<String, dynamic>.from(x as Map),
            ),
          );
    final remaining = <Map<String, dynamic>>[];
    for (final old in pending) {
      if (old['server'] != base) {
        remaining.add(old);
        continue;
      }
      try {
        await AccountApi(base)
            .call('POST', '/v1/auth/logout', token: old['token'] as String);
      } on AccountExpired {
        /* Already expired */
      } catch (_) {
        remaining.add(old);
      }
    }
    await secure.write(key: 'ustoz-revocations', value: jsonEncode(remaining));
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
    String? cleanupNotice;
    if (deleteAccount) {
      final deleted = await AccountApi(base)
          .call('DELETE', '/v1/me', token: token);
      if (deleted['appleRevocationManual'] == true) cleanupNotice = 'Hisob o‘chirildi. Apple ulanishini ham uzish uchun Sozlamalar → Apple hisobi → Sign in with Apple bo‘limidan Ustoz jurnalistni olib tashlang.';
      if (deletingUid != null) {
        try {
          await purgeAccountLocal(root.path, deletingUid, base);
        } catch (_) {
          cleanupNotice = 'Server hisobi o‘chirildi; qurilmadagi ayrim fayllarni tozalab bo‘lmadi.';
        }
      }
    } else if (token != null) {
      final raw = await secure.read(key: 'ustoz-revocations');
      final pending = raw == null
          ? <Map<String, dynamic>>[]
          : List<Map<String, dynamic>>.from(
              (jsonDecode(raw) as List).map(
                (x) => Map<String, dynamic>.from(x as Map),
              ),
            );
      pending.add({'token': token!, 'server': base});
      await secure.write(key: 'ustoz-revocations', value: jsonEncode(pending));
    }
    await secure.delete(key: 'ustoz-session');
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
    try {
      if (configured) {
        _googleInit ??= GoogleSignIn.instance.initialize(
          serverClientId: clientId,
          clientId: Platform.isIOS ? iosClientId : null,
        );
        await _googleInit;
        await GoogleSignIn.instance.signOut();
      }
    } catch (_) {
      /* Local session is already removed. */
    }
    message = deleteAccount
        ? (cleanupNotice ??
              'Hisob va shu hisobning qurilmadagi nusxalari o‘chirildi. Mehmon ma’lumotlari saqlandi.')
        : 'Mehmon rejimi. Server sessiyasini bekor qilish internetda yakunlanadi.';
    notifyListeners();
    unawaited(sync());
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
