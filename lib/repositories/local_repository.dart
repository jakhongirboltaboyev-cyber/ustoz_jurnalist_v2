import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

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

/// No network. App-private JSON snapshot, previous snapshot retained for recovery.
class FileRepository implements LocalRepository {
  final File file;
  FileRepository(this.file);
  static Future<FileRepository> open() async {
    final dir = await getApplicationSupportDirectory();
    await dir.create(recursive: true);
    return FileRepository(File('${dir.path}/ecosystem-v1.json'));
  }

  @override
  Future<Map<String, dynamic>?> read() async {
    if (!await file.exists()) {
      return null;
    }
    final data = jsonDecode(await file.readAsString());
    if (data is! Map<String, dynamic> || data['schemaVersion'] != 1) {
      throw const FormatException('Unsupported or damaged local snapshot');
    }
    return data;
  }

  @override
  Future<void> write(Map<String, dynamic> data) async {
    await file.parent.create(recursive: true);
    final pending = File('${file.path}.pending');
    await pending.writeAsString(jsonEncode(data), flush: true);
    if (await file.exists()) {
      await file.copy('${file.path}.previous');
    }
    await pending.rename(file.path);
  }
}

/// Boundary only: no fake server, no trusting client-supplied scores.
abstract interface class BackendGateway {
  Future<List<PublicProfile>> fetchVerifiedRanking();
  Future<void> submitAttemptForVerification(TestAttempt attempt);
  Future<RatingSummary> fetchVerifiedSummary(String userId);
}
