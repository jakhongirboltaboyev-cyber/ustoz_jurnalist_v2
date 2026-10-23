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

  bool recoveredFromBackup = false;
  Map<String, dynamic> _decode(String value) {
    final data = jsonDecode(value);
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Invalid snapshot');
    }
    if (data['schemaVersion'] != 1) {
      throw UnsupportedError('Unsupported snapshot version');
    }
    return data;
  }

  @override
  Future<Map<String, dynamic>?> read() async {
    recoveredFromBackup = false;
    if (await file.exists()) {
      try {
        return _decode(await file.readAsString());
      } on UnsupportedError {
        rethrow;
      } catch (_) {
        final previous = File('${file.path}.previous');
        if (!await previous.exists()) rethrow;
        final data = _decode(await previous.readAsString());
        recoveredFromBackup = true;
        return data;
      }
    }
    final previous = File('${file.path}.previous');
    if (await previous.exists()) {
      final data = _decode(await previous.readAsString());
      recoveredFromBackup = true;
      return data;
    }
    return null;
  }

  @override
  Future<void> write(Map<String, dynamic> data) async {
    await file.parent.create(recursive: true);
    final encoded = jsonEncode(data);
    _decode(encoded);
    final pending = File('${file.path}.pending');
    await pending.writeAsString(encoded, flush: true);
    if (await file.exists()) {
      var valid = true;
      try {
        _decode(await file.readAsString());
      } catch (_) {
        valid = false;
      }
      if (valid && !recoveredFromBackup) {
        await file.copy('${file.path}.previous');
      } else {
        // Keep the damaged original for recovery; never replace the healthy backup with it.
        await file.copy(
          '${file.path}.recovery-${DateTime.now().microsecondsSinceEpoch}',
        );
      }
    }
    await pending.rename(file.path);
    recoveredFromBackup = false;
  }
}

/// Boundary only: no fake server, no trusting client-supplied scores.
abstract interface class BackendGateway {
  Future<List<PublicProfile>> fetchVerifiedRanking();
  Future<void> submitAttemptForVerification(TestAttempt attempt);
  Future<RatingSummary> fetchVerifiedSummary(String userId);
}
