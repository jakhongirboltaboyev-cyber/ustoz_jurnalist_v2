import 'dart:convert';

import '../domain/ecosystem.dart';

abstract interface class LocalRepository {
  Future<Map<String, dynamic>?> read();
  Future<void> write(Map<String, dynamic> data);
}

class MemoryRepository implements LocalRepository {
  String? _data;
  @override
  Future<Map<String, dynamic>?> read() async =>
      _data == null ? null : jsonDecode(_data!) as Map<String, dynamic>;
  @override
  Future<void> write(Map<String, dynamic> data) async {
    _data = jsonEncode(data);
  }
}

/// Boundary only: no fake server, no trusting client-supplied scores.
abstract interface class BackendGateway {
  Future<List<PublicProfile>> fetchVerifiedRanking();
  Future<void> submitAttemptForVerification(TestAttempt attempt);
  Future<RatingSummary> fetchVerifiedSummary(String userId);
}
