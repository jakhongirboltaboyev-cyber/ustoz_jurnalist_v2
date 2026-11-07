import '../../repositories/write_barrier.dart';

import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:web/web.dart' as web;

Future<void> purgeAccountLocal(String root, String uid, String origin) async {
  if (!RegExp(r'^[a-f0-9-]{36}$').hasMatch(uid)) {
    throw const FormatException('Account scope');
  }
  final key = 'account:$origin:$uid';
  final scope = sha256.convert(utf8.encode(key)).toString();
  final admission = sha256.convert(utf8.encode('admission:$key')).toString();
  final prefixes = [
    'ustoz.account.$uid.',
    'ustoz.notiqlik.$scope',
    'ustoz.journey.$scope',
    'ustoz.admission.$admission',
    'ustoz.admission.$admission-home-feed-v1',
  ];
  retireStorage(prefixes);
  final storage = web.window.localStorage;
  final keys = [for (var i = 0; i < storage.length; i++) storage.key(i)];
  for (final name in keys) {
    if (name != null && prefixes.any((p) => name.startsWith(p))) {
      storage.removeItem(name);
    }
  }
}
