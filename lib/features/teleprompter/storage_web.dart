import 'dart:typed_data';

import 'model.dart';
import 'storage_base.dart';

/// Native recordings have durable device storage. Browser audio is deliberately
/// unavailable until a durable browser recording/recovery workflow is provided.
class DeviceVoiceStore implements VoiceStore {
  Never _unsupported() =>
      throw UnsupportedError('Audio yozish Android va iOS ilovasida mavjud');
  @override
  Future<String> draftPath(VoiceFormat format) async => _unsupported();
  @override
  Future<List<VoiceClip>> load() async => [];
  @override
  Future<VoiceClip> finish(
    String path,
    VoiceFormat format,
    Duration duration,
  ) async => _unsupported();
  @override
  Future<VoiceClip> rename(VoiceClip clip, String name) async => _unsupported();
  @override
  Future<Uint8List> bytes(VoiceClip clip) async => _unsupported();
}
