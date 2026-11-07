import 'dart:io';

import '../../repositories/write_barrier.dart';

import 'package:path_provider/path_provider.dart';

import '../../repositories/local_repository.dart';
import '../teleprompter/storage.dart';
import '../teleprompter/storage_base.dart';

Future<Directory> notiqlikDirectory(String scope) async {
  final dir = Directory(
    '${(await getApplicationSupportDirectory()).path}/notiqlik/$scope',
  );
  requireWritableStorage(dir.path);
  return dir.create(recursive: true);
}

Future<LocalRepository> openNotiqlikRepository(String scope) async =>
    FileRepository(
      File('${(await notiqlikDirectory(scope)).path}/progress.json'),
    );
VoiceStore notiqlikVoiceStore(String scope) => DeviceVoiceStore(
  directory: () async =>
      Directory('${(await notiqlikDirectory(scope)).path}/audio'),
);
Future<void> eraseNotiqlik(String scope) async {
  final d = await notiqlikDirectory(scope);
  if (await d.exists()) await d.delete(recursive: true);
}
