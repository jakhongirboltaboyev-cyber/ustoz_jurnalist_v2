import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

import 'model.dart';
import 'storage_base.dart';

class DeviceVoiceStore implements VoiceStore {
  final Future<Directory> Function()? directory;
  const DeviceVoiceStore({this.directory});
  Future<Directory> _directory() async {
    if (directory != null) return (await directory!()).create(recursive: true);
    final base = await getApplicationDocumentsDirectory();
    return Directory('${base.path}/suflyor/recordings').create(recursive: true);
  }

  @override
  Future<String> draftPath(VoiceFormat format) async =>
      '${(await _directory()).path}/nutq_${DateTime.now().microsecondsSinceEpoch}.${format.extension}';

  Future<VoiceClip> _write(VoiceClip clip) async {
    final file = File('${clip.path}.json');
    final temporary = File('${clip.path}.json.pending');
    await temporary.writeAsString(
      jsonEncode({
        'version': 1,
        'title': clip.title,
        'durationMs': clip.duration.inMilliseconds,
        'recovered': clip.recovered,
      }),
      flush: true,
    );
    await temporary.rename(file.path);
    return clip;
  }

  @override
  Future<VoiceClip> finish(
    String path,
    VoiceFormat format,
    Duration duration,
  ) async {
    final file = File(path);
    final handle = await file.open();
    late Uint8List header;
    try {
      header = await handle.read(128);
    } finally {
      await handle.close();
    }
    if (!format.matches(header)) {
      throw const FormatException(
        'Audio container mismatch; original file retained',
      );
    }
    return _write(
      VoiceClip(
        path: path,
        title: 'Nutq ${DateTime.now().toLocal().toString().substring(0, 16)}',
        format: format,
        duration: duration,
      ),
    );
  }

  @override
  Future<List<VoiceClip>> load() async {
    final clips = <VoiceClip>[];
    await for (final item in (await _directory()).list(followLinks: false)) {
      if (item is! File) continue;
      final formats = VoiceFormat.values.where(
        (f) => item.path.endsWith('.${f.extension}'),
      );
      if (formats.isEmpty || await item.length() == 0) continue;
      final format = formats.first;
      var title = 'Tiklangan yozuv';
      var duration = Duration.zero;
      var recovered = true;
      try {
        final json = jsonDecode(
          await File('${item.path}.json').readAsString(),
        ) as Map<String, dynamic>;
        if (json['version'] == 1) {
          title = json['title'] as String;
          duration = Duration(milliseconds: json['durationMs'] as int);
          recovered = json['recovered'] == true;
        }
      } catch (_) {
        /* Retain orphan recordings after interruption or process death. */
      }
      clips.add(
        VoiceClip(
          path: item.path,
          title: title,
          format: format,
          duration: duration,
          recovered: recovered,
        ),
      );
    }
    clips.sort((a, b) => b.path.compareTo(a.path));
    return clips;
  }

  @override
  Future<VoiceClip> rename(VoiceClip clip, String name) => _write(
    VoiceClip(
      path: clip.path,
      title: recordingName(name, clip.format),
      format: clip.format,
      duration: clip.duration,
      recovered: clip.recovered,
    ),
  );
  @override
  Future<Uint8List> bytes(VoiceClip clip) => File(clip.path).readAsBytes();
}
