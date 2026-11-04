import 'dart:convert';

import '../../repositories/local_repository_base.dart';

/// Only reads the original quiz namespace, including its old `version` envelope.
/// Main course storage and the legacy file are never rewritten by this adapter.
class LegacyFeedReader implements LocalRepository {
  final Future<String?> Function() readRaw;
  LegacyFeedReader(this.readRaw);
  @override
  Future<Map<String, dynamic>?> read() async {
    final raw = await readRaw();
    if (raw == null) return null;
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Legacy snapshot');
    }
    return decoded;
  }

  @override
  Future<void> write(Map<String, dynamic> data) =>
      Future.error(UnsupportedError('Legacy feed is read-only'));
}
