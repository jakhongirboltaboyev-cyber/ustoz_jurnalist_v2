import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../../repositories/local_repository.dart';

Future<FileRepository> openActivityRepository(
  String scope,
) async => FileRepository(
  File(
    '${(await getApplicationSupportDirectory()).path}/journey/$scope/history.json',
  ),
);
Future<void> purgeActivityHistory(
  String scope,
  Map<String, dynamic> clean,
) async {
  final repo = await openActivityRepository(scope);
  await repo.write(clean);
  await repo.write(clean);
  await for (final f in repo.file.parent.list(followLinks: false)) {
    if (f is File &&
        f.path != repo.file.path &&
        f.path.startsWith('${repo.file.path}.')) {
      await f.delete();
    }
  }
}
