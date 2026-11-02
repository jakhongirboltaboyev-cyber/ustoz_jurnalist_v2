import 'package:flutter/material.dart';

import '../teleprompter/recording.dart';
import '../teleprompter/library.dart';
import '../teleprompter/model.dart';
import 'voice_store.dart';
import '../../ui/design.dart';

class AdmissionVoice extends StatefulWidget {
  final String actor, id;
  const AdmissionVoice({super.key, required this.actor, required this.id});
  @override
  State<AdmissionVoice> createState() => AdmissionVoiceState();
}

class AdmissionVoiceState extends State<AdmissionVoice> {
  late final recorder = VoiceRecorder(
    store: admissionVoiceStore(widget.actor, widget.id),
  );
  @override
  void initState() {
    super.initState();
    recorder.load();
  }

  @override
  void dispose() {
    recorder.dispose();
    super.dispose();
  }

  Future<bool> leave() async {
    if (!recorder.recording && !recorder.busy) return true;
    if (recorder.busy) return false;
    final stop = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Yozuv davom etmoqda'),
        content: const Text('Yozuvni to‘xtatib, lokal saqlab chiqasizmi?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Davom etish'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Saqlab chiqish'),
          ),
        ],
      ),
    );
    if (stop != true) return false;
    await recorder.stop();
    return !recorder.recording;
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: recorder,
    builder: (context, _) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Ixtiyoriy ovozli mashq • 10 daqiqagacha • faqat qurilmada'),
        if (!recorder.available)
          const Text(
            'Audio yozish Android/iOS ilovasida mavjud. Bu brauzerda matnli javobdan foydalaning.',
          ),
        Wrap(
          spacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: !recorder.available || recorder.busy
                  ? null
                  : () async {
                      if (recorder.recording) {
                        await recorder.stop();
                      } else {
                        await recorder.start();
                      }
                      if (context.mounted && recorder.error != null) {
                        notice(context, recorder.error!);
                      }
                    },
              icon: Icon(
                recorder.recording ? Icons.stop_circle : Icons.mic,
                color: Colors.red,
              ),
              label: Text(
                recorder.recording
                    ? 'To‘xtatish ${voiceTime(recorder.elapsed)}'
                    : 'Ovoz yozish',
              ),
            ),
            TextButton(
              onPressed: () => showVoiceLibrary(context, recorder),
              child: const Text('Shu mashq yozuvlari'),
            ),
          ],
        ),
        const Text(
          'Audio darsni avtomatik yakunlamaydi va serverga yuborilmaydi.',
        ),
      ],
    ),
  );
}
