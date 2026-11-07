import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../ui/design.dart';
import '../teleprompter/page.dart';
import '../teleprompter/library.dart';
import '../teleprompter/model.dart';
import 'model.dart';
import 'session.dart';
import 'lesson.dart';

Future<void> notiqlikAction(
  BuildContext context,
  Future<void> Function() action,
) async {
  try {
    await action();
  } catch (_) {
    if (context.mounted) {
      notice(
        context,
        'Amal bajarilmadi. Ruxsat va lokal saqlash imkoniyatini tekshiring.',
      );
    }
  }
}

Future<void> openNotiqlikVideo(BuildContext context) async {
  try {
    if (!await launchUrl(
          Uri.parse('https://youtu.be/LkTNu_aWsMc'),
          mode: LaunchMode.externalApplication,
        ) &&
        context.mounted) {
      notice(
        context,
        'Video ochilmadi. Internet va video ilovasini tekshiring.',
      );
    }
  } catch (_) {
    if (context.mounted) {
      notice(context, 'Video ochilmadi. Havola uchun internet kerak.');
    }
  }
}

class SuflyorModes extends StatelessWidget {
  final NotiqlikSession session;
  const SuflyorModes({super.key, required this.session});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: session.controller,
    builder: (context, _) => PageFrame(
      title: 'Suflyor',
      showDemo: false,
      children: [
        const Text(
          'O‘z maromingizda gapiring',
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
        ),
        const Text(
          'Matnni ovoz yozmasdan ham ishlatishingiz mumkin. Kursga qo‘shilish ixtiyoriy.',
        ),
        const SizedBox(height: 20),
        PrimaryButton(
          'Shunchaki Suflyordan foydalanaman',
          onPressed: () => openPage(context, const TeleprompterPage()),
        ),
        const SizedBox(height: 16),
        EditorialCard(
          title: session.controller.data.baseline == null
              ? 'Birinchi audioimni yozaman'
              : 'Birinchi audioim saqlangan',
          subtitle: 'Rozilik bilan lokal profilga yozuv. Keyin Notiqlik kursini ko‘rishingiz mumkin.',
          icon: Icons.mic_none_rounded,
          color: Palette.red,
          onTap: () => openPage(
            context,
            session.controller.data.baseline == null
                ? RecordingTaskPage(session: session, finalRecording: false)
                : NotiqlikProfile(session: session),
          ),
        ),
        TextButton(
          onPressed: () => openPage(context, NotiqlikCourse(session: session)),
          child: const Text('Notiqlik — 5 dars'),
        ),
      ],
    ),
  );
}

class NotiqlikCourse extends StatelessWidget {
  final NotiqlikSession session;
  const NotiqlikCourse({super.key, required this.session});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: session.controller,
    builder: (context, _) => PageFrame(
      title: 'Notiqlik',
      showDemo: false,
      children: [
        const Text(
          'Bilim. Mashq. Yana bir qadam.',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        Text('${session.controller.data.lessons.length}/5 dars • lokal natija'),
        if (session.controller.error != null)
          Text(
            session.controller.error!,
            style: const TextStyle(color: Palette.red),
          ),
        for (var i = 0; i < 5; i++)
          EditorialCard(
            title: '${i + 1}. ${notiqlikTitles[i]}',
            subtitle: session.controller.data.lessons.contains(i + 1)
                ? 'Yakunlangan • qayta mashq qilish'
                : 'Bepul • interaktiv dars',
            icon: [
              Icons.face_retouching_natural,
              Icons.air,
              Icons.record_voice_over,
              Icons.menu_book,
              Icons.translate,
            ][i],
            color: i.isEven ? Palette.blue : Palette.red,
            onTap: () => openPage(
              context,
              NotiqlikLesson(session: session, number: i + 1),
            ),
          ),
        TextButton.icon(
          onPressed: () => openPage(context, NotiqlikProfile(session: session)),
          icon: const Icon(Icons.insights),
          label: const Text('30 kunlik rejam va audiolarim'),
        ),
        const Text(
          'Ovoz AI bilan baholanmaydi. Video tashqi havola; qolgan mashqlar internetsiz ishlaydi.',
        ),
      ],
    ),
  );
}

class RecordingTaskPage extends StatefulWidget {
  final NotiqlikSession session;
  final bool finalRecording;
  const RecordingTaskPage({
    super.key,
    required this.session,
    required this.finalRecording,
  });
  @override
  State<RecordingTaskPage> createState() => _RecordingTaskPageState();
}

class _RecordingTaskPageState extends State<RecordingTaskPage> {
  late final text = TextEditingController(
    text: widget.finalRecording
        ? (widget.session.controller.data.baseline?['script'] as String? ?? '')
        : (widget.session.controller.data.drafts['baseline'] ?? ''),
  );
  final Map<String, String> scripts = {};
  bool consent = false, busy = false;
  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }

  Future<void> record() async {
    final script = text.text.trim();
    if (script.isEmpty || !consent) return;
    final before = (await widget.session.recorder.store.load())
        .map((c) => c.path)
        .toSet();
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PromptScreen(
          text: script,
          settings: const PromptSettings(),
          recorder: widget.session.recorder,
        ),
      ),
    );
    await widget.session.recorder.load();
    for (final clip in widget.session.recorder.clips) {
      if (!before.contains(clip.path) && !clip.recovered) {
        scripts[clip.path] = script;
      }
    }
    if (mounted) setState(() {});
  }

  Future<void> save(VoiceClip clip) async {
    setState(() => busy = true);
    try {
      await widget.session.controller.attach(
        clip,
        scripts[clip.path]!,
        finalRecording: widget.finalRecording,
        now: DateTime.now(),
      );
      if (!mounted) return;
      if (widget.finalRecording) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => NotiqlikProfile(session: widget.session),
          ),
        );
      } else {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => NotiqlikCourse(session: widget.session),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        notice(
          context,
          'Yozuv profilga biriktirilmadi. Asl audio saqlandi; qayta urinishingiz mumkin.',
        );
      }
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.session.recorder;
    return PageFrame(
      title: widget.finalRecording ? 'Yakuniy audio' : 'Birinchi audioim',
      showDemo: false,
      children: [
        const Text(
          'Yaxshi tayyorlanib yozing. Audio, sana va o‘qilgan matn shu qurilmadagi shaxsiy profilga saqlanadi. Serverga yuborilmaydi. Keyinchalik hammasini o‘chirish mumkin.',
        ),
        if (!r.available)
          const Text(
            'Bu platformada audio yozish yoqilmagan. Android/iOS ilovasida foydalaning. Kurslar va oddiy matn Suflyori ochiq.',
            style: TextStyle(color: Palette.red),
          ),
        if (widget.finalRecording)
          const Text(
            'Solishtirish uchun birinchi audio matni ko‘chirildi. Xohlasangiz uni tahrir qilishingiz mumkin.',
          ),
        TextField(
          key: const ValueKey('baseline-script'),
          controller: text,
          maxLength: 2000,
          minLines: 4,
          maxLines: 9,
          maxLengthEnforcement: MaxLengthEnforcement.enforced,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(labelText: 'O‘qiladigan matn'),
        ),
        CheckboxListTile(
          value: consent,
          onChanged: busy ? null : (v) => setState(() => consent = v ?? false),
          title: const Text(
            'Audio va matnni lokal profilimda saqlashga roziman.',
          ),
        ),
        PrimaryButton(
          'Suflyorda yozish',
          onPressed:
              !r.available || !consent || text.text.trim().isEmpty || busy
              ? null
              : () => notiqlikAction(context, record),
        ),
        TextButton(
          onPressed: () => notiqlikAction(
            context,
            () => widget.session.controller.draft('baseline', text.text),
          ),
          child: const Text('Matn qoralamasini saqlash'),
        ),
        const Section('Shu oynada yozilgan audio'),
        for (final clip in r.clips.where((c) => scripts.containsKey(c.path)))
          Card(
            child: ListTile(
              title: Text(clip.title),
              subtitle: Text(
                '${voiceTime(clip.duration)} • ${clip.format.label}',
              ),
              trailing: FilledButton(
                onPressed: busy ? null : () => save(clip),
                child: const Text('Profilga saqlash'),
              ),
            ),
          ),
        TextButton(
          onPressed: () => showVoiceLibrary(context, r),
          child: const Text('Lokal yozuvlarni tinglash'),
        ),
        const Text(
          'Audio yozib saqlash darsni avtomatik yakunlamaydi. Kursni davom ettirish ixtiyoriy.',
        ),
      ],
    );
  }
}

class NotiqlikProfile extends StatefulWidget {
  final NotiqlikSession session;
  const NotiqlikProfile({super.key, required this.session});
  @override
  State<NotiqlikProfile> createState() => _NotiqlikProfileState();
}

class _NotiqlikProfileState extends State<NotiqlikProfile> {
  final player = AudioPlayer();
  String? playing;
  int? morning, evening;
  bool working = false;
  @override
  void initState() {
    super.initState();
    final times = widget.session.controller.data.reminders;
    if (times != null) {
      morning = times[0];
      evening = times[1];
    }
    player.onPlayerComplete.listen((_) {
      if (mounted) setState(() => playing = null);
    });
  }

  @override
  void dispose() {
    unawaited(player.dispose());
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => working = true);
    await notiqlikAction(context, action);
    if (mounted) setState(() => working = false);
  }

  Future<void> pick(bool am) async {
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (t == null || !mounted) return;
    if (am && t.hour >= 12 || !am && t.hour < 12) {
      notice(
        context,
        am
            ? 'Ertalabki vaqt 00:00–11:59 bo‘lsin.'
            : 'Kechki vaqt 12:00–23:59 bo‘lsin.',
      );
      return;
    }
    setState(() {
      if (am) {
        morning = t.hour * 60 + t.minute;
      } else {
        evening = t.hour * 60 + t.minute;
      }
    });
  }

  String timeLabel(int? m) => m == null
      ? 'Vaqt tanlang'
      : '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.session.controller,
    builder: (context, _) {
      final c = widget.session.controller, d = c.data;
      final now = DateTime.now();
      return PageFrame(
        title: 'Notiqlik — mening yo‘lim',
        showDemo: false,
        children: [
          Text(
            '${d.elapsedDays(now).clamp(0, 30)}/30 kun • ${d.lessons.length}/5 dars',
            style: const TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
          ),
          Text(
            '${d.practice.length} ta qayd etilgan AM/PM mashq. 60/60 sharti yakuniy audioni bloklamaydi.',
          ),
          if (c.error != null)
            Text(c.error!, style: const TextStyle(color: Palette.red)),
          const Text(
            'Ovozlar lokal va shaxsiy. Oddiy Suflyor yozuvlari boshlang‘ich audio o‘rnini bosmaydi. Akkauntlar va mehmon yozuvlari alohida saqlanadi.',
          ),
          if (d.baseline == null)
            PrimaryButton(
              'Birinchi audioimni yozaman',
              onPressed: () => openPage(
                context,
                RecordingTaskPage(
                  session: widget.session,
                  finalRecording: false,
                ),
              ),
            ),
          for (final entry in [
            ('Birinchi audio', d.baseline),
            ('Yakuniy audio', d.finalAudio),
          ])
            if (entry.$2 != null) ...[
              if ((entry.$2!['path'] as String? ?? '').isEmpty)
                const Text(
                  'Audio asl qurilmada saqlangan; natija va matn sinxronlangan.',
                ),
              Section(entry.$1),
              Text('${entry.$2!['createdAt']} • ${entry.$2!['format']}'),
              OutlinedButton.icon(
                onPressed:
                    working || (entry.$2!['path'] as String? ?? '').isEmpty
                    ? null
                    : () => _run(() async {
                        await player.stop();
                        if (playing == entry.$1) {
                          setState(() => playing = null);
                          return;
                        }
                        final clips = await c.voiceStore.load();
                        final clip = clips
                            .where((x) => x.path == entry.$2!['path'])
                            .firstOrNull;
                        if (clip == null) throw StateError('Missing audio');
                        await player.play(DeviceFileSource(clip.path));
                        setState(() => playing = entry.$1);
                      }),
                icon: Icon(playing == entry.$1 ? Icons.stop : Icons.play_arrow),
                label: Text(playing == entry.$1 ? 'To‘xtatish' : 'Tinglash'),
              ),
              Text('Matn: ${entry.$2!['script']}'),
            ],
          if (d.baseline != null && d.finalAudio == null)
            PrimaryButton(
              d.finalEligible(now)
                  ? 'Yakuniy audioni yozish'
                  : 'Yakuniy audio: 30 kun va 5 darsdan keyin',
              onPressed: d.finalEligible(now)
                  ? () => openPage(
                      context,
                      RecordingTaskPage(
                        session: widget.session,
                        finalRecording: true,
                      ),
                    )
                  : null,
            ),
          TextButton(
            onPressed: () => showVoiceLibrary(context, widget.session.recorder),
            child: const Text('Audioni nomlash, saqlash va ulashish'),
          ),
          const Section('Bugungi mashq'),
          Text('${localDay(now)} • ${now.hour < 12 ? 'Ertalab' : 'Kechqurun'}'),
          PrimaryButton(
            'Mashqni bajardim',
            onPressed:
                working ||
                    d.baseline == null ||
                    d.practice.contains(
                      '${localDay(now)}:${now.hour < 12 ? 'am' : 'pm'}',
                    )
                ? null
                : () =>
                      _run(() => c.practice(now, now.hour < 12 ? 'am' : 'pm')),
          ),
          const Text(
            'Faqat amalda bajarganingizni belgilang. Oldingi kunlar avtomatik to‘ldirilmaydi.',
          ),
          const Section('Ixtiyoriy eslatmalar'),
          if (!c.reminders.available)
            const Text('Mahalliy eslatmalar Android/iOS ilovasida mavjud.'),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => pick(true),
                  child: Text('Ertalab: ${timeLabel(morning)}'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  onPressed: () => pick(false),
                  child: Text('Kechqurun: ${timeLabel(evening)}'),
                ),
              ),
            ],
          ),
          PrimaryButton(
            'Ruxsat berib eslatmalarni yoqish',
            onPressed:
                working ||
                    !c.reminders.available ||
                    d.baseline == null ||
                    morning == null ||
                    evening == null
                ? null
                : () => _run(
                    () => c.configureReminders([
                      morning!,
                      evening!,
                    ], DateTime.now()),
                  ),
          ),
          if (d.reminderEnabled)
            TextButton(
              onPressed: working ? null : () => _run(c.disableReminders),
              child: const Text('Eslatmalarni o‘chirish'),
            ),
          const Text(
            'Eslatmalar 30 kunlik reja ichida, kuniga ikki marta. OS quvvat tejashi sabab aniq daqiqada kelishi kafolatlanmaydi. Vaqt zonasi o‘zgarsa ilovani qayta oching.',
          ),
          const Section('Maxfiylik'),
          TextButton.icon(
            onPressed: working
                ? null
                : () => _run(() async {
                    final yes = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Notiqlik ma’lumotlarini o‘chirish'),
                        content: const Text(
                          'Faqat shu profilning Notiqlik audiolari, qoralamalari, progressi va eslatmalari o‘chiriladi. Tashqariga eksport qilingan fayllarni alohida o‘chiring. Bu amal qaytarilmaydi.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: const Text('Bekor qilish'),
                          ),
                          FilledButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            child: const Text('O‘chirish'),
                          ),
                        ],
                      ),
                    );
                    if (yes == true) {
                      await player.stop();
                      await c.erase();
                      await widget.session.recorder.load();
                    }
                  }),
            icon: const Icon(Icons.delete_outline),
            label: const Text(
              'Notiqlikdagi barcha shaxsiy ma’lumotlarimni o‘chirish',
            ),
          ),
        ],
      );
    },
  );
}
