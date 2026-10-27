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
    final response = http.Request(method, endpoint);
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
      if (streamed.statusCode == 409) throw const AccountConflict();
      if (streamed.statusCode == 401) throw const AccountExpired();
      if (streamed.statusCode >= 300) throw StateError('Server request failed');
      return body.isEmpty
          ? {}
          : Map<String, dynamic>.from(jsonDecode(body) as Map);
    } finally {
      client.close();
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
  static final base = const String.fromEnvironment('USTOZ_API_URL').isNotEmpty
      ? const String.fromEnvironment('USTOZ_API_URL')
      : Uri.base.origin;
  static const clientId = String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');
  static const iosClientId = String.fromEnvironment('GOOGLE_IOS_CLIENT_ID');
  final DemoState guest;
  late DemoState active;
  String? uid, token, nickname, avatar;
  bool bound = false, busy = false, conflict = false;
  String message = 'Mehmon rejimi. Ma’lumotlar shu qurilmada.';
  Timer? timer;
  FileRepository? local, queue, metadata;
  String get providerLabel => 'Telegram';
  String get loginLabel => 'Telegram bilan kirish';
  String get setupMessage =>
      'Ilovani @ustozjurnalistbot orqali oching. HTTPS server sozlangan bo‘lishi kerak.';
  bool get configured =>
      base.startsWith('https://') && telegramInitData.isNotEmpty;
  bool get signedIn => uid != null && token != null;
  bool get accountActive => bound && signedIn;
  AccountController(this.guest) {
    active = guest;
  }
  Future<void> initialize() async {
    initializeTelegram();
    // Sessions are memory-only; fresh signed Telegram launch data is exchanged
    // again on each launch. Guest data is never automatically uploaded.
    timer = Timer.periodic(const Duration(seconds: 30), (_) => sync());
  }

  void _queued() {
    message = 'O‘zgarishlar telefonda saqlandi. Sinxronlash kutilmoqda.';
    notifyListeners();
  }

  Future<void> _repositories() async {
    if (uid == null || !RegExp(r'^[a-f0-9-]{36}$').hasMatch(uid!)) {
      throw const FormatException('Akkaunt identifikatori yaroqsiz');
    }
    final prefix = 'ustoz.account.$uid';
    local = FileRepository('$prefix.snapshot');
    queue = FileRepository('$prefix.outbox');
    metadata = FileRepository('$prefix.meta');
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
      message =
          'Telegram va HTTPS server hali sozlanmagan. Mehmon rejimi ishlaydi.';
      notifyListeners();
      return;
    }
    if (busy) return;
    busy = true;
    notifyListeners();
    try {
      final response = await AccountApi(base).call(
        'POST',
        '/v1/auth/telegram',
        data: {'init_data': telegramInitData},
      );
      uid = response['user_id'];
      token = response['session_token'];
      await _repositories();
      final me = await AccountApi(base).call('GET', '/v1/me', token: token);
      nickname = me['nickname'];
      avatar = me['avatar'];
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
    } catch (_) {
      uid = null;
      token = null;
      bound = false;
      active = guest;
      message = 'Telegram kirishi bajarilmadi. Botni yopib, qayta oching yoki keyinroq urinib ko‘ring. Lokal nusxa saqlandi.';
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
    // Backups use a schema envelope, and are scoped to verified server UID.
    await FileRepository('ustoz.account.$uid.backup.$name').write({
      'schemaVersion': 1,
      'savedAt': DateTime.now().toUtc().toIso8601String(),
      'data': data,
    });
  }

  Future<void> sync() async {
    if (busy || !configured) return;
    busy = true;
    try {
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
          'Sessiya tugagan. Botni qayta ochib kiring. Lokal nusxa saqlandi.';
    } catch (_) {
      message =
          'Serverga ulanilmadi. Lokal xizmatlar ishlaydi; navbat saqlandi.';
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> logout({bool deleteAccount = false}) async {
    if (busy) return;
    await active.flush();
    if (token != null) {
      // Require confirmation of server revocation before claiming logout.
      await AccountApi(base).call(
        deleteAccount ? 'DELETE' : 'POST',
        deleteAccount ? '/v1/me' : '/v1/auth/logout',
        token: token,
      );
    }
    uid = null;
    token = null;
    bound = false;
    conflict = false;
    nickname = null;
    avatar = null;
    active = guest;
    message =
        'Akkaunt yopildi. Mehmon ma’lumotlari va lokal nusxalar saqlandi.';
    notifyListeners();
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
