import '../../repositories/write_barrier.dart';

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

Future<void> purgeAccountLocal(String root, String uid, String origin) async {
  if (!RegExp(r'^[a-f0-9-]{36}$').hasMatch(uid)) {
    throw const FormatException('Account scope');
  }
  final key = 'account:$origin:$uid';
  final scope = sha256.convert(utf8.encode(key)).toString();
  final admission = sha256.convert(utf8.encode('admission:$key')).toString();
  final retired = <String>[
    'accounts/$uid',
    'notiqlik/$scope',
    'journey/$scope',
    'admission/$admission',
    'admission/$admission-home-feed-v1',
  ];
  retireStorage(retired.map((p) => '$root/$p'));
  for (final rel in [
    'accounts/$uid',
    'notiqlik/$scope',
    'journey/$scope',
    'admission/$admission',
    'admission/$admission-home-feed-v1',
  ]) {
    final dir = Directory('$root/$rel');
    if (await dir.exists()) await dir.delete(recursive: true);
  }
}
