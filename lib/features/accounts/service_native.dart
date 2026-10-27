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
  return uri.replace(path: path);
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
      if (response.statusCode == 409) throw const AccountConflict();
      if (response.statusCode == 401) throw const AccountExpired();
      if (response.statusCode >= 300) {
        throw const HttpException('Server so‘rovni bajarmadi');
      }
      return body.isEmpty
          ? {}
          : Map<String, dynamic>.from(jsonDecode(body) as Map);
    } finally {
      client.close(force: true);
    }
  }
}

class AccountConflict implements Exception {
  const AccountConflict();
}

class AccountExpired implements Exception {
  const AccountExpired();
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
      'snapshot': data,
    });
    onQueued();
  }
}

class AccountController extends ChangeNotifier {
  static const base = String.fromEnvironment('USTOZ_API_URL');
  static const clientId = String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');
  static const iosClientId = String.fromEnvironment('GOOGLE_IOS_CLIENT_ID');
  final secure = const FlutterSecureStorage();
  final DemoState guest;
  late DemoState active;
  late Directory root;
  String? uid, token, nickname, avatar;
  bool bound = false, busy = false, conflict = false;
  String message = 'Mehmon rejimi. Ma’lumotlar shu qurilmada.';
  Timer? timer;
  FileRepository? local, queue, metadata;
  String get providerLabel => 'Google';
  String get loginLabel => 'Google bilan kirish';
  String get setupMessage =>
      'Google OAuth va HTTPS server hali sozlanmagan. Lokal xizmatlar ishlaydi.';
  bool get configured => base.isNotEmpty && clientId.isNotEmpty;
  bool get signedIn => uid != null && token != null;
  bool get accountActive => bound && signedIn;
  Future<void>? _googleInit;
  AccountController(this.guest) {
    active = guest;
  }
  Future<void> initialize() async {
    try {
      root = await getApplicationSupportDirectory();
      final saved = await secure.read(key: 'ustoz-session');
      if (saved != null) {
        final s = jsonDecode(saved);
        if (s['server'] != base) {
          throw const FormatException('Server binding mismatch');
        }
        uid = s['uid'];
        token = s['token'];
        if (uid != null && RegExp(r'^[a-f0-9-]{36}$').hasMatch(uid!)) {
          await _repositories();
          final m = await metadata!.read();
          bound = m?['bound'] == true;
          nickname = m?['nickname'];
          avatar = m?['avatar'];
          if (bound) {
            active = await DemoState.restore(
              QueuedAccountRepository(local!, queue!, _queued),
            );
          }
        } else {
          uid = null;
          token = null;
        }
      }
    } catch (_) {
      message =
          'Himoyalangan akkaunt xotirasi ochilmadi. Lokal rejim saqlandi.';
      uid = null;
      token = null;
      bound = false;
    }
    timer = Timer.periodic(const Duration(seconds: 30), (_) => sync());
    notifyListeners();
  }

  void _queued() {
    message = 'O‘zgarishlar telefonda saqlandi. Sinxronlash kutilmoqda.';
    notifyListeners();
  }

  Future<void> _repositories() async {
    if (uid == null || !RegExp(r'^[a-f0-9-]{36}$').hasMatch(uid!)) {
      throw const FormatException('Akkaunt identifikatori yaroqsiz');
    }
    final dir = Directory('${root.path}/accounts/$uid');
    await dir.create(recursive: true);
    local = FileRepository(File('${dir.path}/ecosystem-v1.json'));
    queue = FileRepository(File('${dir.path}/outbox.json'));
    metadata = FileRepository(File('${dir.path}/sync-meta.json'));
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
      message = 'Google OAuth va HTTPS server hali sozlanmagan. Mehmon rejimi ishlaydi.';
      notifyListeners();
      return;
    }
    if (busy) return;
    busy = true;
    notifyListeners();
    try {
      accountEndpoint(base, '/v1/me');
      await AccountApi(base).call('GET', '/health');
      message = 'HTTPS serverga ulandi. Google akkauntni tanlang.';
      notifyListeners();
      _googleInit ??= GoogleSignIn.instance.initialize(
        serverClientId: clientId,
        clientId: Platform.isIOS ? iosClientId : null,
      );
      await _googleInit;
      final google = await GoogleSignIn.instance.authenticate();
      final idToken = google.authentication.idToken;
      if (idToken == null) throw const AccountExpired();
      final response = await AccountApi(base)
          .call('POST', '/v1/auth/google', data: {'id_token': idToken});
      uid = response['user_id'];
      token = response['session_token'];
      await secure.write(
        key: 'ustoz-session',
        value: jsonEncode({'uid': uid, 'token': token, 'server': base}),
      );
      await _repositories();
      final me = await AccountApi(base).call('GET', '/v1/me', token: token);
      nickname = me['nickname'];
      avatar = google.photoUrl;
      final prior = await metadata!.read();
      bound = prior?['bound'] == true;
      if (bound) {
        active = await DemoState.restore(
          QueuedAccountRepository(local!, queue!, _queued),
        );
      }
      await _meta((prior?['revision'] as int?) ?? 0);
      message = bound
          ? 'Akkaunt ochildi.'
          : 'Akkaunt ochildi. Ma’lumotlarni bog‘lash usulini tanlang.';
    } on GoogleSignInException catch (error) {
      message = switch (error.code) {
        GoogleSignInExceptionCode.canceled => 'Google akkaunt tanlanmadi. Android qurilmaga Google hisobini qo‘shing va qayta urinib ko‘ring.',
        GoogleSignInExceptionCode.clientConfigurationError =>
          'Google Android OAuth package va SHA sozlamalarini tekshirish kerak.',
        GoogleSignInExceptionCode.providerConfigurationError =>
          'Google Play xizmatlari yoki Google hisob sozlamalari tayyor emas.',
        _ => 'Google orqali kirish bajarilmadi. Qurilmadagi Google hisobini tekshiring.',
      };
    } on HandshakeException {
      message = 'Server HTTPS sertifikati tasdiqlanmadi. Xavfsiz ulanish sozlamalarini tekshiring.';
    } on SocketException {
      message = 'MacBook serveriga ulanilmadi. Lokal xizmatlar ishlashda davom etadi.';
    } catch (_) {
      message = 'Kirish bajarilmadi. Internet, Google va server sozlamalarini tekshiring.';
    }
    busy = false;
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
    final snapshot = active.toJson();
    await _backup('local', snapshot);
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
    conflict = false;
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
    busy = true;
    try {
      await _revokePending();
      if (!accountActive || conflict) return;
      await active.flush();
      final outbox = await queue!.read();
      if (outbox?['snapshot'] == null) {
        final server = await remote();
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
        token: token,
        data: {
          'base_revision': meta?['revision'] ?? 0,
          'mutation_id': outbox!['mutation'],
          'snapshot': outbox['snapshot'],
        },
      );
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
      message =
          'Sessiya tugagan. Google orqali qayta kiring. Lokal nusxa saqlandi.';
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
    if (busy) return;
    await active.flush();
    if (deleteAccount) {
      await AccountApi(base).call('DELETE', '/v1/me', token: token);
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
    active = guest;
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
        ? 'Server akkaunti o‘chirildi. Lokal zaxiralar saqlandi.'
        : 'Mehmon rejimi. Server sessiyasini bekor qilish internetda yakunlanadi.';
    notifyListeners();
    unawaited(sync());
  }

  @override
  void dispose() {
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
