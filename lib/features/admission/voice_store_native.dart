import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../teleprompter/storage.dart';
import '../teleprompter/storage_base.dart';

VoiceStore admissionVoiceStore(String actor, String id) => DeviceVoiceStore(
  directory: () async => Directory(
    '${(await getApplicationSupportDirectory()).path}/admission/$actor/audio/$id',
  ),
);
