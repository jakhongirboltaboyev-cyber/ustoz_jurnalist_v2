import 'dart:typed_data';

import 'model.dart';

abstract interface class VoiceStore {
  Future<String> draftPath(VoiceFormat format);
  Future<List<VoiceClip>> load();
  Future<VoiceClip> finish(String path, VoiceFormat format, Duration duration);
  Future<VoiceClip> rename(VoiceClip clip, String name);
  Future<Uint8List> bytes(VoiceClip clip);
}
