import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../../repositories/local_repository.dart';

Future<LocalRepository> openAdmissionRepository(
  String scope,
) async => FileRepository(
  File(
    '${(await getApplicationSupportDirectory()).path}/admission/$scope/progress.json',
  ),
);
