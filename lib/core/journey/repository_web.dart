import 'package:web/web.dart' as web;

import '../../repositories/local_repository_web.dart';

Future<FileRepository> openActivityRepository(String scope) async =>
    FileRepository('ustoz.journey.$scope');
Future<void> purgeActivityHistory(
  String scope,
  Map<String, dynamic> clean,
) async {
  final repo = await openActivityRepository(scope);
  await repo.write(clean);
  await repo.write(clean);
  for (final suffix in ['.previous', '.recovery']) {
    web.window.localStorage.removeItem('ustoz.journey.$scope$suffix');
  }
}
