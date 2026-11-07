import 'write_barrier.dart';

import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'local_repository_base.dart';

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
    requireWritableStorage(file.path);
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
    if (storageRetired(file.path)) {
      if (await pending.exists()) await pending.delete();
      throw StateError('Account storage was deleted');
    }
    await pending.rename(file.path);
    recoveredFromBackup = false;
  }
}
