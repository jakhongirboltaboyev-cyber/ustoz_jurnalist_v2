import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../../repositories/local_repository_base.dart';
import 'storage_base.dart';

Future<LocalRepository> openLegacyFeedReader(String actor) async {
  final f = File(
    '${(await getApplicationSupportDirectory()).path}/admission/$actor-daily-people-v1/progress.json',
  );
  return LegacyFeedReader(() async {
    if (await f.exists()) return f.readAsString();
    final previous = File('${f.path}.previous');
    return await previous.exists() ? previous.readAsString() : null;
  });
}
