import 'write_barrier.dart';

import 'dart:convert';

import 'package:web/web.dart' as web;

import 'local_repository_base.dart';

/// Browser storage is origin-specific and can be cleared by Telegram/the user.
/// Never store bearer tokens here. Quota and privacy errors propagate to the UI.
class FileRepository implements LocalRepository {
  final String key;
  FileRepository(this.key);
  bool recoveredFromBackup = false;
  static Future<FileRepository> open() async =>
      FileRepository('ustoz.guest.v1');
  Map<String, dynamic> _decode(String raw) {
    final value = jsonDecode(raw);
    if (value is! Map<String, dynamic>) throw const FormatException('Snapshot');
    if (value['schemaVersion'] != 1) throw UnsupportedError('Snapshot version');
    return value;
  }

  @override
  Future<Map<String, dynamic>?> read() async {
    recoveredFromBackup = false;
    final raw = web.window.localStorage.getItem(key);
    if (raw != null) {
      try {
        return _decode(raw);
      } on UnsupportedError {
        rethrow;
      } catch (_) {
        final previous = web.window.localStorage.getItem('$key.previous');
        if (previous == null) rethrow;
        final value = _decode(previous);
        recoveredFromBackup = true;
        return value;
      }
    }
    final previous = web.window.localStorage.getItem('$key.previous');
    if (previous == null) return null;
    final value = _decode(previous);
    recoveredFromBackup = true;
    return value;
  }

  @override
  Future<void> write(Map<String, dynamic> data) async {
    requireWritableStorage(key);
    final encoded = jsonEncode(data);
    _decode(encoded);
    final old = web.window.localStorage.getItem(key);
    if (old != null) {
      var valid = true;
      try {
        _decode(old);
      } catch (_) {
        valid = false;
      }
      web.window.localStorage.setItem(
        valid && !recoveredFromBackup ? '$key.previous' : '$key.recovery',
        old,
      );
    }
    // A single setItem is atomic; no removal before successful replacement.
    web.window.localStorage.setItem(key, encoded);
    recoveredFromBackup = false;
  }
}
