import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../../ui/design.dart';
import 'model.dart';
import 'recording.dart';

abstract interface class ClipActions {
  Future<bool> export(VoiceClip clip, VoiceRecorder recorder);
  Future<void> share(VoiceClip clip, VoiceRecorder recorder, Rect origin);
}

class DeviceClipActions implements ClipActions {
  @override
  Future<bool> export(VoiceClip clip, VoiceRecorder recorder) async =>
      await FilePicker.saveFile(
        fileName: clip.exportName,
        bytes: await recorder.store.bytes(clip),
        mimeType: clip.format.mime,
        dialogTitle: 'Yozuvni saqlash',
      ) !=
      null;
  @override
  Future<void> share(
    VoiceClip clip,
    VoiceRecorder recorder,
    Rect origin,
  ) async {
    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile.fromData(
            await recorder.store.bytes(clip),
            mimeType: clip.format.mime,
            name: clip.exportName,
          ),
        ],
        fileNameOverrides: [clip.exportName],
        sharePositionOrigin: origin,
      ),
    );
  }
}

Future<void> showVoiceLibrary(
  BuildContext context,
  VoiceRecorder recorder, {
  ClipActions? actions,
}) async {
  if (recorder.recording || recorder.busy) {
    notice(context, 'Avval ovoz yozishni to‘xtating.');
    return;
  }
  await recorder.load();
  if (!context.mounted) return;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => VoiceLibrary(
      recorder: recorder,
      actions: actions ?? DeviceClipActions(),
    ),
  );
}

class VoiceLibrary extends StatefulWidget {
  final VoiceRecorder recorder;
  final ClipActions actions;
  const VoiceLibrary({
    super.key,
    required this.recorder,
    required this.actions,
  });
  @override
  State<VoiceLibrary> createState() => _VoiceLibraryState();
}

class _VoiceLibraryState extends State<VoiceLibrary> {
  AudioPlayer? _player;
  String? playing;
  bool busy = false;
  Future<void> _action(Future<void> Function() action) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await action();
    } catch (_) {
      if (mounted) {
        notice(context, 'Amal bajarilmadi. Asl lokal yozuv saqlangan.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _play(VoiceClip clip) async {
    _player ??= AudioPlayer()
      ..onPlayerComplete.listen((_) {
        if (mounted) setState(() => playing = null);
      });
    await _player!.stop();
    if (playing == clip.path) {
      setState(() => playing = null);
      return;
    }
    await _player!.play(DeviceFileSource(clip.path));
    if (mounted) setState(() => playing = clip.path);
  }

  Future<void> _rename(VoiceClip clip) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _RecordingNameDialog(clip: clip),
    );
    if (name != null && name.trim().isNotEmpty) {
      await widget.recorder.store.rename(clip, name);
      await widget.recorder.load();
    }
  }

  @override
  void dispose() {
    unawaited(_player?.dispose() ?? Future<void>.value());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    height: MediaQuery.sizeOf(context).height * .75,
    child: ListenableBuilder(
      listenable: widget.recorder,
      builder: (_, _) => ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Lokal yozuvlar',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
              ),
              IconButton(
                tooltip: 'Yopish',
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          const Text(
            'Yozuvlar faqat shu qurilmada. Ilova ma’lumotlarini o‘chirishdan oldin faylni tashqariga saqlang.',
          ),
          if (widget.recorder.clips.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Hali yozuv yo‘q. Suflyorni ovozsiz ham ishlatishingiz mumkin.',
              ),
            ),
          for (final clip in widget.recorder.clips)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      clip.title,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      '${clip.format.label} • ${voiceTime(clip.duration)}${clip.recovered ? ' • Tiklangan fayl: tinglab tekshiring' : ''}',
                    ),
                    Wrap(
                      spacing: 8,
                      children: [
                        TextButton.icon(
                          onPressed: busy
                              ? null
                              : () => _action(() => _play(clip)),
                          icon: Icon(
                            playing == clip.path
                                ? Icons.stop
                                : Icons.play_arrow,
                          ),
                          label: const Text('Tinglash'),
                        ),
                        TextButton.icon(
                          onPressed: busy
                              ? null
                              : () => _action(() => _rename(clip)),
                          icon: const Icon(Icons.edit_outlined),
                          label: const Text('Nomlash'),
                        ),
                        TextButton.icon(
                          onPressed: busy
                              ? null
                              : () => _action(() async {
                                  final saved = await widget.actions.export(
                                    clip,
                                    widget.recorder,
                                  );
                                  if (context.mounted && saved) {
                                    notice(
                                      context,
                                      'Fayl tanlangan joyga saqlandi.',
                                    );
                                  }
                                }),
                          icon: const Icon(Icons.save_alt),
                          label: const Text('Faylga saqlash'),
                        ),
                        Builder(
                          builder: (buttonContext) => TextButton.icon(
                            onPressed: busy
                                ? null
                                : () => _action(() async {
                                    final box =
                                        buttonContext.findRenderObject()
                                            as RenderBox;
                                    await widget.actions.share(
                                      clip,
                                      widget.recorder,
                                      box.localToGlobal(Offset.zero) & box.size,
                                    );
                                  }),
                            icon: const Icon(Icons.share_outlined),
                            label: const Text('Ulashish'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

class _RecordingNameDialog extends StatefulWidget {
  final VoiceClip clip;
  const _RecordingNameDialog({required this.clip});
  @override
  State<_RecordingNameDialog> createState() => _RecordingNameDialogState();
}

class _RecordingNameDialogState extends State<_RecordingNameDialog> {
  late final text = TextEditingController(text: widget.clip.title);
  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Yozuv nomi'),
    content: TextField(
      controller: text,
      maxLength: 60,
      decoration: InputDecoration(
        helperText: 'Haqiqiy format: .${widget.clip.format.extension}',
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Bekor qilish'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, text.text),
        child: const Text('Saqlash'),
      ),
    ],
  );
}
