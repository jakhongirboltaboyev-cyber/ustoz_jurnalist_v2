import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;

import '../accounts/service.dart';

const prDemo = bool.fromEnvironment('USTOZ_PR_DEMO');
const prServer = String.fromEnvironment('USTOZ_PR_SERVER');

class PrApi {
  final String base;
  final String? Function() token;
  final bool demo;
  final http.Client client;
  String? _demoToken;
  PrApi({
    required this.base,
    required this.token,
    this.demo = false,
    http.Client? client,
  }) : client = client ?? http.Client() {
    final u = Uri.parse(base);
    if (u.userInfo.isNotEmpty ||
        u.hasQuery ||
        u.hasFragment ||
        u.path.replaceAll('/', '').isNotEmpty) {
      throw const FormatException('PR server origin kerak.');
    }
    final local =
        u.scheme == 'http' &&
        ['127.0.0.1', 'localhost', '10.0.2.2'].contains(u.host);
    if (u.scheme != 'https' && !(kDebugMode && demo && local)) {
      throw const FormatException('HTTPS PR server kerak.');
    }
    if (demo && !kDebugMode) {
      throw StateError('Sun’iy kirish faqat debug buildda.');
    }
  }
  factory PrApi.account(AccountController c) {
    final base = prServer.isEmpty ? AccountController.base : prServer;
    if (Uri.parse(base).origin != Uri.parse(AccountController.base).origin) {
      throw StateError('Akkaunt tokeni boshqa serverga yuborilmaydi.');
    }
    return PrApi(base: base, token: () => c.token);
  }
  Future<Map<String, dynamic>> _request(
    String path,
    Map<String, dynamic> data, {
    String? bearer,
  }) async {
    if (!demo) {
      return AccountApi(base).call('POST', path, token: bearer, data: data);
    }
    final r = await client
        .post(
          Uri.parse('$base$path'),
          headers: {
            'Content-Type': 'application/json',
            if (bearer != null) 'Authorization': 'Bearer $bearer',
          },
          body: jsonEncode(data),
        )
        .timeout(const Duration(seconds: 30));
    if (r.statusCode >= 300) {
      throw StateError(
        r.statusCode == 401
            ? 'Akkaunt sessiyasi tugagan.'
            : 'PR so‘rovi bajarilmadi (${r.statusCode}). Matningiz saqlanib turibdi.',
      );
    }
    return Map<String, dynamic>.from(jsonDecode(r.body) as Map);
  }

  Future<void> connect() async {
    if (demo && _demoToken == null) {
      final r = await _request('/v1/auth/google', {
        'id_token': 'synthetic-pr-integration',
      });
      _demoToken = r['session_token'] as String;
    }
    await call('status');
  }

  Future<Map<String, dynamic>> call(
    String operation, [
    Map<String, dynamic> data = const {},
  ]) {
    final bearer = demo ? _demoToken : token();
    if (bearer == null) {
      throw StateError(
        'Mavjud Ustoz jurnalist akkauntiga kiring. Ikkinchi ro‘yxatdan o‘tish kerak emas.',
      );
    }
    return _request('/v1/pr-center/action', {
      'operation': operation,
      'data': data,
    }, bearer: bearer);
  }

  Future<Map<String, dynamic>> upload(
    Uint8List bytes,
    String filename, {
    bool document = false,
  }) async {
    final info = await call('files.begin', {
      'kind': document ? 'document' : 'media',
      'filename': filename,
      'size': bytes.length,
      'sha256': sha256.convert(bytes).toString(),
    });
    final step = info['chunk_size'] as int;
    for (var offset = 0; offset < bytes.length; offset += step) {
      final end = (offset + step).clamp(0, bytes.length);
      await call('files.chunk', {
        'id': info['upload_id'],
        'offset': offset,
        'content': base64Encode(bytes.sublist(offset, end)),
      });
    }
    return call('files.finish', {'id': info['upload_id']});
  }

  void close() => client.close();
}
