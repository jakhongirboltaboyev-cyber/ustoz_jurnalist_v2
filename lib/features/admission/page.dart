import 'tracks.dart';
import 'voice.dart';
import '../../repositories/local_repository_base.dart';

import 'dart:convert';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';

import '../../core/journey/scope.dart';
import '../../features/accounts/service.dart';
import '../../ui/design.dart';
import 'controller.dart';
import 'model.dart';
import 'storage.dart';
import 'video.dart';

class AdmissionHomeCard extends StatefulWidget {
  final WidgetBuilder? destination;
  const AdmissionHomeCard({super.key, this.destination});
  @override
  State<AdmissionHomeCard> createState() => _AdmissionHomeCardState();
}

class _AdmissionHomeCardState extends State<AdmissionHomeCard> {
  @override
  Widget build(BuildContext context) => Card(
    color: const Color(0xffEAF2FD),
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.school_outlined, color: Palette.blue, size: 36),
          Text(
            'Jurnalistikaga kirish uchun qaysi fanlardan tayyorlanish kerak?',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          FutureBuilder<AdmissionScores>(
            future: loadCardScores(context),
            builder: (context, s) => s.hasData
                ? ScoreSummary(s.data!)
                : const Text('Qabul qo‘llanmasi va amaliy tayyorgarlik'),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () async {
              await Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: widget.destination ?? (_) => const AdmissionHost(),
                ),
              );
              if (mounted) setState(() {});
            },
            child: const Text('Ijodiy imtihonga tayyorlanish'),
          ),
        ],
      ),
    ),
  );
}

Future<AdmissionScores> loadCardScores(BuildContext context) async {
  final account = AccountScope.of(context);
  final key = account?.accountActive == true
      ? 'account:${AccountController.base}:${account!.uid}'
      : 'guest-local';
  try {
    final data = await (await openAdmissionRepository(admissionActor(key)))
        .read();
    if (data?['scores'] is Map) {
      return AdmissionScores(
        Map<String, dynamic>.from(data!['scores'] as Map),
        imported: true,
      );
    }
  } catch (_) {}
  return loadScores();
}

Future<AdmissionScores> loadScores() async => AdmissionScores(
  jsonDecode(
    await rootBundle.loadString('assets/admission/admission_scores.json'),
  ) as Map<String, dynamic>,
);

class ScoreSummary extends StatelessWidget {
  final AdmissionScores scores;
  const ScoreSummary(this.scores, {super.key});
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(scores.label(DateTime.now())),
      Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          for (final row in const {
            'creative': 'Ijodiy imtihon',
            'foreign': 'Chet tili',
            'mandatory': 'Majburiy fanlar',
            'total': 'Jami',
          }.entries)
            Chip(label: Text('${row.value} — ${scores.json[row.key]} ball')),
        ],
      ),
      const Text(
        'Maksimal ballar; o‘tish bali yoki o‘qishga kirish kafolati emas. OTMning ijodiy imtihon tartibini alohida tekshiring.',
      ),
    ],
  );
}

class AdmissionHost extends StatefulWidget {
  final String initial;
  final Future<LocalRepository> Function(String)? repositoryOpener;
  const AdmissionHost({
    super.key,
    this.initial = 'guide',
    this.repositoryOpener,
  });
  @override
  State<AdmissionHost> createState() => _AdmissionHostState();
}

class _AdmissionHostState extends State<AdmissionHost> {
  Future<(AdmissionController, AdmissionContent, AdmissionScores)>? future;
  AdmissionController? controller;
  String? owner;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final account = AccountScope.of(context);
    final key = account?.accountActive == true
        ? 'account:${AccountController.base}:${account!.uid}'
        : 'guest-local';
    if (key != owner) {
      owner = key;
      final old = controller;
      controller = null;
      future = _load(key);
      old?.dispose();
    }
    controller?.journey = JourneyScope.of(context);
  }

  Future<(AdmissionController, AdmissionContent, AdmissionScores)> _load(
    String key,
  ) async {
    final c = AdmissionController(
      await (widget.repositoryOpener?.call(admissionActor(key)) ??
          openAdmissionRepository(admissionActor(key))),
      admissionActor(key),
    );
    await c.load();
    final content = await AdmissionContent.load();
    final scores = await loadScores();
    if (!mounted || owner != key) {
      c.dispose();
      throw StateError('Hisob almashdi');
    }
    c.journey = JourneyScope.read(context);
    controller = c;
    c.guideOpened();
    return (c, content, scores);
  }

  @override
  void dispose() {
    controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: future,
    builder: (context, s) {
      if (s.hasError) {
        return Scaffold(
          appBar: AppBar(title: const Text('Esse va suhbat')),
          body: const Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Kurs ma’lumotlari ochilmadi. Asl fayllarga tegilmadi. Qayta ochib ko‘ring.',
            ),
          ),
        );
      }
      if (!s.hasData) {
        return Scaffold(
          appBar: AppBar(title: const Text('Esse va suhbat')),
          body: const Center(child: CircularProgressIndicator()),
        );
      }
      final (c, content, scores) = s.data!;
      return AdmissionCourse(
        key: ValueKey(owner),
        controller: c,
        content: content,
        scores: scores,
        initial: widget.initial,
      );
    },
  );
}

class AdmissionCourse extends StatefulWidget {
  final AdmissionController controller;
  final AdmissionContent content;
  final AdmissionScores scores;
  final String initial;
  const AdmissionCourse({
    super.key,
    required this.controller,
    required this.content,
    required this.scores,
    this.initial = 'guide',
  });
  @override
  State<AdmissionCourse> createState() => _AdmissionCourseState();
}

class _AdmissionCourseState extends State<AdmissionCourse> {
  late String target;
  final history = <String>[];
  final editorKey = GlobalKey<AdmissionEditorState>();
  AdmissionController get c => widget.controller;
  Timer? timer;
  @override
  void initState() {
    super.initState();
    target = widget.initial;
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && target == 'exam') setState(() {});
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  bool get editable =>
      admissionIds.contains(target) ||
      target == 'workshop' ||
      target.startsWith('suhbat_') ||
      target.startsWith('exam-');
  Future<void> back() async {
    if (editable &&
        !await (editorKey.currentState?.leave() ?? Future.value(true))) {
      return;
    }
    if (!mounted) return;
    if (history.isEmpty) {
      Navigator.of(context).pop();
    } else {
      setState(() => target = history.removeLast());
    }
  }

  void go(String value) {
    history.add(target);
    setState(() => target = value);
  }

  Future<void> action(Future<void> Function() f) async {
    try {
      await f();
      if (mounted) setState(() {});
    } catch (_) {
      if (mounted) {
        notice(
          context,
          c.error ??
              'Avval javobni saqlang va uchta mezon bo‘yicha tekshiring.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: c,
    builder: (context, _) => PopScope(
      canPop: history.isEmpty && !editable,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) unawaited(back());
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            onPressed: back,
            icon: const Icon(Icons.arrow_back),
            tooltip: 'Orqaga',
          ),
          title: const Text('Abituriyent — Esse va suhbat'),
        ),
        body: !c.ready || c.readOnly
            ? Padding(
                padding: const EdgeInsets.all(24),
                child: Text(c.error ?? 'Saqlash mavjud emas'),
              )
            : editable
            ? AdmissionEditor(
                key: editorKey,
                controller: c,
                id: target,
                lesson: [
                  ...widget.content.lessons,
                  ...widget.content.tracks,
                ].where((l) => l['id'] == target).firstOrNull,
                question: question(target),
                onFinished: back,
              )
            : Content(showDemo: false, children: body()),
      ),
    ),
  );
  String question(String id) {
    final qid = id.replaceFirst('exam-', '');
    final q = widget.content.questions.where((q) => q['id'] == qid).firstOrNull;
    if (q != null) return q['question'] as String;
    if (id == 'exam-essay') {
      return 'Jurnalistning jamiyat oldidagi mas’uliyati haqida o‘z pozitsiyangizni asoslab esse yozing.';
    }
    if (id == 'workshop') {
      return 'Men tanlagan jurnalistika yo‘li: fikrim, sabablarim va hayotiy misolim.';
    }
    return 'O‘qigan mavzuingizni o‘z tajribangiz yoki kuzatuvingiz bilan izohlang. Fikringizga asos va misol keltiring.';
  }

  List<Widget> body() {
    if ([
      'tracks',
      'essay-track',
      'interview-track',
      'ai-outline',
    ].contains(target)) {
      if (target == 'ai-outline') {
        return [
          const Section('Namunaviy esse'),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: SelectableText(
              widget.content.sampleOutline,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    height: 1.6,
                  ),
            ),
          ),
        ];
      }
      if (target == 'tracks') {
        return [
          const Section('Abituriyent jurnalist • Darslar'),
          ListTile(
            title: const Text('Esse • 3 dars'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => go('essay-track'),
          ),
          ListTile(
            title: const Text('Suhbat • 3 dars'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => go('interview-track'),
          ),
          TextButton(
            onPressed: () => go('guide'),
            child: const Text('Qo‘llanma va avvalgi darslar'),
          ),
        ];
      }
      final essay = target == 'essay-track';
      return [
        Section(
          essay
              ? 'Esse — o‘z fikringizni ifodalang'
              : 'Suhbat — ishonchli javob bering',
        ),
        const Text(
          'Birinchi dars bepul. To‘lov tizimi ulanmagan; xarid imitatsiyasi yo‘q.',
        ),
        for (final l in widget.content.tracks.where(
          (l) =>
              (l['id'] as String).startsWith(essay ? 'essay_' : 'interview_'),
        ))
          ListTile(
            leading: Icon(
              c.completed.contains(l['id'])
                  ? Icons.check_circle
                  : Icons.menu_book_outlined,
            ),
            title: Text(l['title'] as String),
            subtitle: Text(
              c.completed.contains(l['id'])
                  ? 'Yakunlangan'
                  : l['id'] == 'essay_01'
                  ? 'Bepul'
                  : 'Amaliy dars',
            ),
            onTap: c.unlocked || l['id'] == 'essay_01'
                ? () => go(l['id'] as String)
                : null,
          ),
        if (essay)
          ListTile(
            leading: const Icon(Icons.auto_stories_outlined),
            title: const Text(
              'Namunaviy esse: Sun’iy intellektning jurnalistikadagi o‘rni',
            ),
            subtitle: const Text('Jahongir Boltaboyev • To‘liq matn'),
            onTap: () => go('ai-outline'),
          ),
        if (!essay)
          OutlinedButton(
            onPressed: c.unlocked ? () => go('interview') : null,
            child: const Text('40 savolli suhbat trenajyori'),
          ),
        if (!c.unlocked)
          TextButton(
            onPressed: () => go('essay_01'),
            child: const Text('Birinchi bepul darsni boshlash'),
          ),
        for (final video in widget.content.videos)
          AdmissionVideoTile(video: video),
        ExpansionTile(
          title: const Text('Avvalgi darslar va progress'),
          children: [
            for (final l in widget.content.lessons.where(
              (l) => (l['id'] as String).startsWith('hayajon') == !essay,
            ))
              ListTile(
                title: Text(l['title'] as String),
                onTap: c.unlocked || l['id'] == 'esse_nima'
                    ? () => go(l['id'] as String)
                    : null,
              ),
          ],
        ),
      ];
    }
    if (target == 'review') {
      return [
        const Section('Oldingi darsni mustahkamlash'),
        const Text(
          'Bilim savollarida izohlarni o‘qing va mos mavzuni qayta ko‘ring. Oldingi progress o‘chmaydi.',
        ),
        for (final l in widget.content.lessons)
          if (c.completed.contains(l['id']))
            ListTile(
              title: Text(l['title'] as String),
              trailing: const Icon(Icons.menu_book_outlined),
              onTap: () => go(l['id'] as String),
            ),
      ];
    }
    if (target == 'quiz') {
      return [AdmissionQuiz(onSubmit: (answers) => c.quiz(answers))];
    }
    if (target == 'interview') {
      return [
        const Section('Savol-javob trenajyori'),
        const Text(
          'Yagona to‘g‘ri shaxsiy javob yo‘q. O‘z tajribangizdan javob bering; audio yozish talab qilinmaydi.',
        ),
        for (final q in widget.content.questions)
          ListTile(
            leading: Icon(
              (c.data['attempts'] as Map).containsKey(q['id'])
                  ? Icons.check_circle_outline
                  : Icons.question_answer_outlined,
            ),
            title: Text(q['question'] as String),
            subtitle: Text(
              c.draft(q['id'] as String).isNotEmpty
                  ? 'Qoralama saqlangan'
                  : 'Amaliy savol',
            ),
            onTap: () => go(q['id'] as String),
          ),
      ];
    }
    if (target == 'exam') {
      return [
        const Section('Sinov imtihoni'),
        const Text(
          'Mashq rejimi. Bu rasmiy imtihon yoki kirish bali emas. Bir esse va uch suhbat savoli. Tavsiya: 60 daqiqa; vaqt tugashi javobni o‘chirmaydi.',
        ),
        if (c.data['examCompleted'] == true)
          const Text(
            'Sinov yakunlangan. O‘zini tekshirish qaydlari saqlandi. Avtomatik baho berilmadi.',
          ),
        if (c.hasExam)
          Text('O‘tgan vaqt: ${c.elapsed(DateTime.now()).inMinutes} daqiqa'),
        if (!c.hasExam)
          FilledButton(
            onPressed: () => action(() => c.startExam()),
            child: Text(
              c.data['examCompleted'] == true
                  ? 'Yangi sinov (oldingi javoblar saqlanadi)'
                  : 'Sinovni boshlash',
            ),
          ),
        if (c.hasExam) ...[
          for (final id in [
            'exam-essay',
            'exam-suhbat_001',
            'exam-suhbat_002',
            'exam-suhbat_003',
          ])
            ListTile(
              title: Text(id == 'exam-essay' ? 'Esse yozish' : question(id)),
              subtitle: Text(
                c.draft(id).isEmpty ? 'Javob yozilmagan' : 'Qoralama saqlangan',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => go(id),
            ),
          FilledButton(
            onPressed: () => action(() => c.finishExam()),
            child: const Text('Sinovni yakunlash'),
          ),
        ],
      ];
    }
    final scores = c.data['scores'] is Map
        ? AdmissionScores(
            Map<String, dynamic>.from(c.data['scores'] as Map),
            imported: true,
          )
        : widget.scores;
    return [
      const Text('USTOZ JURNALIST | Jahongir Boltaboyev'),
      const Section('Yana bir qadam.'),
      FilledButton(
        onPressed: () => go('tracks'),
        child: const Text('Darslar — Esse va Suhbat'),
      ),
      ScoreSummary(scores),
      ExpansionTile(
        title: const Text('Qabul yili va rasmiy manbalar'),
        children: [
          for (final url in scores.json['sources'] as List)
            Padding(
              padding: const EdgeInsets.all(8),
              child: SelectableText(url.toString()),
            ),
          const Text(
            'Ijodiy imtihonning esse/suhbat ichki ulushi OTMga bog‘liq. Sertifikat uchun maksimal ball kafolatlanmaydi.',
          ),
          TextButton(
            onPressed: importScores,
            child: const Text('Yangi yil ma’lumotini JSON fayldan yuklash'),
          ),
        ],
      ),
      const SizedBox(height: 12),
      for (final video in widget.content.videos)
        AdmissionVideoTile(video: video),
      const Section('Bepul tanishtiruv va amaliy savol'),
      const Text(
        'Birinchi dars va amaliy savolni yakunlang. So‘ng qolgan mavzular hamda ustaxonalar ochiladi. To‘lov va xarid tizimi ulanmagan; xarid talab qilinmaydi.',
      ),
      for (final l in widget.content.lessons)
        ListTile(
          leading: Icon(
            c.completed.contains(l['id'])
                ? Icons.check_circle
                : !c.unlocked && l['id'] != 'esse_nima'
                ? Icons.lock_outline
                : Icons.menu_book_outlined,
            color: Palette.blue,
          ),
          title: Text(l['title'] as String),
          subtitle: Text(
            l['id'] == 'esse_nima'
                ? 'Bepul • tanishtiruv'
                : c.completed.contains(l['id'])
                ? 'Amaliy savol bilan yakunlangan'
                : 'Mualliflik mavzusi va amaliy savol',
          ),
          onTap: c.unlocked || l['id'] == 'esse_nima'
              ? () => go(l['id'] as String)
              : null,
        ),
      const SizedBox(height: 16),
      for (final row in const {
        'quiz': 'Bilimni mustahkamlash — 3 savol',
        'workshop': 'Amaliy esse yozish ustaxonasi',
        'interview': 'Savol-javob trenajyori — 40 savol',
        'exam': 'Sinov imtihoni',
      }.entries)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: OutlinedButton(
            onPressed: c.unlocked ? () => go(row.key) : null,
            child: Text(row.value),
          ),
        ),
      const Text(
        'Mualliflik materialidagi fikrlar va birinchi shaxs javob namunalari muallif yondashuvi. Ular sizning javobingiz yoki yagona imtihon mezoni emas.',
      ),
    ];
  }

  Future<void> importScores() async {
    try {
      final f = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );
      if (f == null) return;
      if ((await f.length() ?? 32001) > 32000) throw const FormatException();
      final b = await f.readAsBytes();
      if (b.length > 32000) throw const FormatException();
      final j = jsonDecode(utf8.decode(b)) as Map<String, dynamic>;
      AdmissionScores(j, imported: true);
      if (!mounted) return;
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Qabul ma’lumotini yangilash'),
          content: Text(
            '${j['year']} • ${j['direction']}\nMahalliy fayl avtomatik rasmiy tasdiq emas. Manbalarni tekshirdingizmi?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Bekor qilish'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Qo‘llash'),
            ),
          ],
        ),
      );
      if (ok == true) await action(() => c.importScores(j));
    } catch (_) {
      if (mounted) {
        notice(
          context,
          'JSON formati, ballar yig‘indisi, sana yoki rasmiy HTTPS manbalar noto‘g‘ri. Oldingi ma’lumot saqlandi.',
        );
      }
    }
  }
}

class AdmissionVideoTile extends StatelessWidget {
  final Map<String, dynamic> video;
  const AdmissionVideoTile({super.key, required this.video});
  @override
  Widget build(BuildContext context) => Card(
    child: Column(
      children: [
        Container(
          height: 118,
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Palette.ink, Palette.blue]),
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Icon(
            Icons.smart_display_outlined,
            size: 56,
            color: Colors.white,
          ),
        ),
        ListTile(
          title: Text(video['label'] as String),
          subtitle: const Text(
            'YouTube • internet kerak • avtomatik yuklanmaydi',
          ),
          trailing: const Icon(Icons.open_in_new),
          onTap: () async {
            final msg = await openAdmissionVideo(video['url'] as String);
            if (context.mounted) {
              notice(
                context,
                msg ?? 'YouTube ochildi. Video uchun internet kerak.',
              );
            }
          },
        ),
      ],
    ),
  );
}

class AdmissionEditor extends StatefulWidget {
  final AdmissionController controller;
  final String id, question;
  final Map<String, dynamic>? lesson;
  final Future<void> Function() onFinished;
  const AdmissionEditor({
    super.key,
    required this.controller,
    required this.id,
    required this.question,
    this.lesson,
    required this.onFinished,
  });
  @override
  State<AdmissionEditor> createState() => AdmissionEditorState();
}

class AdmissionEditorState extends State<AdmissionEditor> {
  final exercisesKey = GlobalKey<TrackExercisesState>();
  final voiceKey = GlobalKey<AdmissionVoiceState>();
  late final TextEditingController text;
  late List<bool> checks;
  bool dirty = false, busy = false;
  List<String> advice = [];
  AdmissionController get c => widget.controller;
  @override
  void initState() {
    super.initState();
    text = TextEditingController(text: c.draft(widget.id));
    checks = c.checks(widget.id);
  }

  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }

  Future<bool> save() async {
    if (busy) return false;
    setState(() => busy = true);
    try {
      await exercisesKey.currentState?.save();
      await c.saveDraft(widget.id, text.text, checks);
      if (mounted) setState(() => dirty = false);
      return true;
    } catch (_) {
      if (mounted) {
        notice(
          context,
          c.error ?? 'Qoralama saqlanmadi. Matnni nusxalab oling.',
        );
      }
      return false;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<bool> leave() async {
    if (!await (voiceKey.currentState?.leave() ?? Future.value(true))) {
      return false;
    }
    if (!mounted) return false;
    if (!dirty) return true;
    final answer = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Saqlanmagan qoralama'),
        content: const Text('Qoralamani saqlab chiqasizmi?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'stay'),
            child: const Text('Qolish'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'discard'),
            child: const Text('Saqlamasdan chiqish'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, 'save'),
            child: const Text('Saqlash'),
          ),
        ],
      ),
    );
    if (answer == 'save') return save();
    return answer == 'discard';
  }

  Future<void> finish() async {
    if (text.text.trim().isEmpty || !checks.every((x) => x)) return;
    if (!await save()) return;
    try {
      if (widget.lesson != null) {
        await c.completeLesson(widget.id);
      } else if (!widget.id.startsWith('exam-')) {
        await c.completePractice(widget.id);
      }
      if (mounted) {
        notice(
          context,
          widget.id.startsWith('exam-')
              ? 'Javob sinovga saqlandi.'
              : 'Amaliy ish saqlandi. Bu avtomatik sifat bahosi emas.',
        );
        await widget.onFinished();
      }
    } catch (_) {
      if (mounted) {
        notice(
          context,
          c.error ?? 'Amaliy ish yakunlanmadi. Qoralama saqlangan.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Content(
    showDemo: false,
    children: [
      if (widget.lesson != null) ...[
        Text(
          widget.lesson!['title'] as String,
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const Text('Muallif: Jahongir Boltaboyev • asl material'),
        const Text(
          'Quyidagi matn muallif yondashuvi. Namunaviy shaxsiy javoblarni ko‘chirish shart emas; ulardagi da’volar avtomatik tasdiqlangan fakt emas.',
        ),
        const SizedBox(height: 16),
        SelectableText(widget.lesson!['body'] as String),
        if (widget.lesson!['authorOriginal'] != null)
          ExpansionTile(
            title: const Text('Muallifning asl matni (tahrirsiz ilova)'),
            children: [
              SelectableText(widget.lesson!['authorOriginal'] as String),
            ],
          ),
        if (trackIds.contains(widget.id))
          TrackExercises(
            key: exercisesKey,
            lesson: widget.lesson!,
            controller: c,
            onDirty: () => setState(() => dirty = true),
          ),
      ],
      if (widget.id.startsWith('interview_') || widget.id.startsWith('suhbat_'))
        AdmissionVoice(key: voiceKey, actor: c.actor, id: widget.id),
      const Section('Amaliy savol'),
      Text(widget.question),
      const Text(
        'Javob faqat shu qurilma va shu foydalanuvchi xotirasida saqlanadi. Tavsiya tarixiga matn yuborilmaydi.',
      ),
      const SizedBox(height: 12),
      TextField(
        key: const Key('admission-answer'),
        controller: text,
        minLines: 6,
        maxLines: 16,
        maxLength: 20000,
        decoration: const InputDecoration(
          labelText: 'O‘z javobingiz',
          alignLabelWithHint: true,
        ),
        onChanged: (_) => setState(() {
          dirty = true;
          checks = List<bool>.filled(checkCount(widget.id), false);
          advice = [];
        }),
      ),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          FilledButton.icon(
            onPressed: busy ? null : save,
            icon: const Icon(Icons.save_outlined),
            label: Text(busy ? 'Saqlanmoqda…' : 'Qoralamani saqlash'),
          ),
          OutlinedButton.icon(
            onPressed: () => setState(() => advice = writingAdvice(text.text)),
            icon: const Icon(Icons.fact_check_outlined),
            label: const Text('O‘zini tekshirish tavsiyalari'),
          ),
          TextButton(
            onPressed: () => Clipboard.setData(ClipboardData(text: text.text)),
            child: const Text('Matnni nusxalash'),
          ),
        ],
      ),
      Text(
        dirty ? 'Saqlanmagan o‘zgarishlar bor' : 'Qoralama holati saqlangan',
      ),
      for (final line in advice)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Text(line),
        ),
      const Section('O‘zingiz tekshiring'),
      for (var i = 0; i < checkCount(widget.id); i++)
        CheckboxListTile(
          value: checks[i],
          controlAffinity: ListTileControlAffinity.leading,
          title: Text(
            widget.id == 'essay_01'
                ? (((widget.lesson!['sections'] as List).last
                              as Map)['criteria']
                          as List)[i]
                      as String
                : reviewCriteria[i],
          ),
          onChanged: busy
              ? null
              : (v) => setState(() {
                  checks[i] = v ?? false;
                  dirty = true;
                }),
        ),
      const Text(
        'Belgilash — sizning o‘zini tekshirishingiz. Ilova fikringizning to‘g‘riligini yoki imtihon balini avtomatik baholamaydi.',
      ),
      FilledButton(
        onPressed:
            !busy && text.text.trim().isNotEmpty && checks.every((x) => x)
            ? finish
            : null,
        child: Text(
          widget.lesson != null
              ? 'Dars va amaliy savolni yakunlash'
              : widget.id.startsWith('exam-')
              ? 'Javobni sinovga saqlash'
              : 'Mashqni yakunlash',
        ),
      ),
    ],
  );
}

class AdmissionQuiz extends StatefulWidget {
  final Future<void> Function(List<int>) onSubmit;
  const AdmissionQuiz({super.key, required this.onSubmit});
  @override
  State<AdmissionQuiz> createState() => _AdmissionQuizState();
}

class _AdmissionQuizState extends State<AdmissionQuiz> {
  final answers = <int, int>{};
  bool submitted = false, busy = false;
  static const questions = [
    (
      'Muallif matnida essening markazida nima turadi?',
      [
        'Muallifning shaxsiy qarashi va uni ifodalash',
        'Faqat tayyor iqtiboslar to‘plami',
      ],
    ),
    (
      'Mantiqiy izchillikni qanday tekshirish mumkin?',
      [
        'Tushunchani bir xil ma’noda ishlatish orqali',
        'Har abzasda tushuncha ma’nosini o‘zgartirish orqali',
      ],
    ),
    (
      'Suhbatdagi shaxsiy javob uchun nima zarur?',
      [
        'O‘z fikri, asos va hayotiy misol',
        'Namunadagi hayotni o‘ziniki deb takrorlash',
      ],
    ),
  ];
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Section('Bilimni mustahkamlash'),
      const Text(
        'Muallif materiali bo‘yicha uch savol. Natija ijodiy imtihon bali emas.',
      ),
      for (var i = 0; i < questions.length; i++) ...[
        Text(questions[i].$1, style: Theme.of(context).textTheme.titleMedium),
        for (var j = 0; j < 2; j++)
          CheckboxListTile(
            value: answers[i] == j,
            title: Text(questions[i].$2[j]),
            onChanged: busy
                ? null
                : (_) => setState(() {
                    answers[i] = j;
                    submitted = false;
                  }),
          ),
        if (submitted)
          Text(
            answers[i] == 0
                ? 'Materialga mos javob.'
                : 'Materialga qayting: ${questions[i].$2[0]}.',
          ),
      ],
      FilledButton(
        onPressed: answers.length == 3 && !busy
            ? () async {
                setState(() => busy = true);
                try {
                  await widget.onSubmit(List.generate(3, (i) => answers[i]!));
                } catch (_) {
                  if (context.mounted) {
                    setState(() => busy = false);
                    notice(context, 'Natija saqlanmadi. Qayta urinib ko‘ring.');
                  }
                  return;
                }
                if (mounted) {
                  setState(() {
                    submitted = true;
                    busy = false;
                  });
                }
              }
            : null,
        child: const Text('Javoblarni tekshirish'),
      ),
      if (submitted)
        Text(
          '${answers.values.where((v) => v == 0).length} / 3 — material bo‘yicha. Shaxsiy javoblar baholanmaydi.',
        ),
    ],
  );
}
