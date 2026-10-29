import 'package:web/web.dart' as web;

import '../../repositories/local_repository_base.dart';
import '../../repositories/local_repository_web.dart';
import '../teleprompter/storage.dart';
import '../teleprompter/storage_base.dart';

Future<LocalRepository> openNotiqlikRepository(String scope) async =>
    FileRepository('ustoz.notiqlik.$scope');
VoiceStore notiqlikVoiceStore(String scope) => DeviceVoiceStore();
Future<void> eraseNotiqlik(String scope) async {
  for (final suffix in ['', '.previous', '.recovery']) {
    web.window.localStorage.removeItem('ustoz.notiqlik.$scope$suffix');
  }
}
