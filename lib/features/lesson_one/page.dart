import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/activity_boundary.dart';
import '../../data/catalog.dart';
import '../../ui/design.dart';
import '../uzbek_transliterator.dart';
import 'content.dart';
import 'model.dart';

String lessonText(String value) =>
    UzbekTransliterator.newLatin(UzbekTransliterator.oldLatin(value));
typedef LessonLinkLauncher = Future<bool> Function(Uri uri);
Future<bool> openLessonLink(Uri uri) async {
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}

class FirstJournalismLessonPage extends StatefulWidget {
  final DemoState state;
  final LessonLinkLauncher? launch;
  const FirstJournalismLessonPage({
    super.key,
    required this.state,
    this.launch,
  });
  @override
  State<FirstJournalismLessonPage> createState() =>
      _FirstJournalismLessonPageState();
}

class _FirstJournalismLessonPageState extends State<FirstJournalismLessonPage> {
  bool busy = false, linkFailed = false;
  Future<void> video() async {
    final ok = await (widget.launch ?? openLessonLink)(
      Uri.parse(firstJournalismVideo),
    );
    if (!mounted) return;
    setState(() => linkFailed = !ok);
  }

  Future<void> finish() async {
    setState(() => busy = true);
    widget.state.completeFirstLesson();
    if (widget.state.saveError != null) widget.state.retrySave();
    try {
      await widget.state.flush();
    } catch (_) {
      if (mounted) {
        notice(
          context,
          lessonText('Saqlash bajarilmadi. Qayta urinib ko‘ring.'),
        );
      }
    }
    if (mounted) setState(() => busy = false);
  }

  void read(int index) => openPage(
    context,
    FirstLessonReader(state: widget.state, initialIndex: index),
  );
  @override
  Widget build(BuildContext context) => CoreActivity(
    state: widget.state,
    contentId: firstJournalismLessonId,
    child: ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final p = widget.state.firstLesson;
        final done = widget.state.completed.contains(firstJournalismLessonId);
        final next = firstLessonChapters.indexWhere(
          (c) => !p.read.contains(c.id),
        );
        return LessonFrame(
          title: '1-dars',
          children: [
            SizedBox(
              width: double.infinity,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 240),
                  child: Stack(
                    fit: StackFit.loose,
                    children: [
                      Positioned.fill(
                        child: Image.asset(
                          'assets/lessons/journalism_one/office.png',
                          fit: BoxFit.cover,
                        ),
                      ),
                      const Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Color(0x22081636), Color(0xEE081636)],
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            const Text(
                              'USTOZ JURNALIST • 1-DARS',
                              style: TextStyle(
                                color: Colors.white70,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Jurnalistika nima?',
                              style: Theme.of(context).textTheme.headlineMedium!
                                  .copyWith(color: Colors.white),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Jahongir Boltaboyev',
                              style: TextStyle(color: Colors.white),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              lessonText('Bir surat. Minglab hukm. Siz esa dalil izlaysiz.'),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              lessonText(
                '9 bob va 5 bosqichli o‘yin. Matn va o‘yin internetsiz ishlaydi. Video YouTube’da ochiladi va internet talab qiladi.',
              ),
            ),
            const SizedBox(height: 16),
            PrimaryButton(
              lessonText('Videodarsni YouTube’da ochish'),
              onPressed: video,
            ),
            if (linkFailed)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  lessonText(
                    'Video ochilmadi. Internetni tekshiring yoki havolani nusxalab brauzerda oching.',
                  ),
                ),
              ),
            TextButton.icon(
              onPressed: () async {
                await Clipboard.setData(
                  const ClipboardData(text: firstJournalismVideo),
                );
                if (context.mounted) {
                  notice(context, lessonText('Havola nusxalandi.'));
                }
              },
              icon: const Icon(Icons.link),
              label: Text(lessonText('Video havolasini nusxalash')),
            ),
            if (linkFailed) const SelectableText(firstJournalismVideo),
            const SizedBox(height: 16),
            _Note(
              icon: Icons.info_outline,
              text: lessonText(
                'Dars matni — hikoyaviy o‘quv material. Videoning so‘zma-so‘z transkripti emas.',
              ),
            ),
            const Section('Dars xaritasi'),
            Text(
              lessonText(
                '${p.read.length}/9 bob o‘qildi • ${p.attempts.isEmpty ? 'o‘yin hali tugamadi' : 'o‘yin yakunlangan'}',
              ),
            ),
            const SizedBox(height: 10),
            LinearProgressIndicator(
              value: (p.read.length + (p.attempts.isNotEmpty ? 1 : 0)) / 10,
            ),
            const SizedBox(height: 18),
            PrimaryButton(
              next < 0
                  ? lessonText('Boblarni qayta ko‘rish')
                  : p.read.isEmpty
                  ? 'Darsni boshlash'
                  : 'Davom etish',
              onPressed: () => read(next < 0 ? 0 : next),
            ),
            const SizedBox(height: 12),
            for (final entry in firstLessonChapters.indexed)
              Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.all(12),
                  leading: CircleAvatar(
                    backgroundColor: Palette.blue.withValues(alpha: .08),
                    child: p.read.contains(entry.$2.id)
                        ? const Icon(Icons.check, color: Palette.green)
                        : Text('${entry.$1 + 1}'),
                  ),
                  title: Text(entry.$2.title),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => read(entry.$1),
                ),
              ),
            const SizedBox(height: 20),
            DecoratedBox(
              decoration: BoxDecoration(
                color: const Color(0xFFFFEDF2),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Padding(
                padding: const EdgeInsets.all(22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.manage_search,
                      size: 40,
                      color: Palette.red,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Dalil izidan',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      lessonText(
                        'Xayoliy vazir haqidagi postni tekshiring. 3 ta manbani tanlang, dalilga mos sarlavha yozing va xatoni tuzating.',
                      ),
                    ),
                    if (p.bestScore != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          lessonText(
                            'Eng yaxshi mashq natijasi: ${p.bestScore}/100. CV reytingiga ball qo‘shilmaydi.',
                          ),
                        ),
                      ),
                    const SizedBox(height: 16),
                    PrimaryButton(
                      p.draft != null
                          ? lessonText('O‘yinni davom ettirish')
                          : p.attempts.isEmpty
                          ? lessonText('O‘yinni boshlash')
                          : lessonText('Qayta o‘ynash'),
                      onPressed: widget.state.readOnly
                          ? null
                          : () => openPage(
                              context,
                              FirstLessonGamePage(state: widget.state),
                            ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            if (!p.readyToComplete)
              Text(
                lessonText(
                  'Darsni yakunlash uchun 9 bobni o‘qib belgilang va o‘yinni bir marta tugating. Video ko‘rildi deb avtomatik hisoblanmaydi.',
                ),
              ),
            if (widget.state.saveError != null) Text(widget.state.saveError!),
            if (widget.state.readOnly)
              Text(
                lessonText(
                  'Lokal saqlash hozir yopiq. Matn va video ochiq, natijani saqlash mumkin emas.',
                ),
              ),
            const SizedBox(height: 12),
            PrimaryButton(
              busy
                  ? lessonText('Saqlanmoqda…')
                  : widget.state.saveError != null
                  ? lessonText('Saqlashni qayta urinish')
                  : done
                  ? 'Dars yakunlangan'
                  : 'Darsni yakunlash',
              onPressed:
                  busy ||
                      widget.state.readOnly ||
                      !p.readyToComplete ||
                      (done && widget.state.saveError == null)
                  ? null
                  : finish,
            ),
            const SizedBox(height: 12),
            TextButton.icon(
              icon: const Icon(Icons.library_books_outlined),
              label: Text(lessonText('Manbalar va muallif haqida')),
              onPressed: () =>
                  openPage(context, const FirstLessonSourcesPage()),
            ),
          ],
        );
      },
    ),
  );
}

class LessonFrame extends StatelessWidget {
  final String title;
  final List<Widget> children;
  final ScrollController? controller;
  const LessonFrame({
    super.key,
    required this.title,
    required this.children,
    this.controller,
  });
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: SafeArea(
      child: SingleChildScrollView(
        controller: controller,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: children,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _Note extends StatelessWidget {
  final String text;
  final IconData icon;
  const _Note({required this.text, this.icon = Icons.lightbulb_outline});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: Palette.blue.withValues(alpha: .06),
      borderRadius: BorderRadius.circular(18),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: Palette.blue),
        const SizedBox(width: 12),
        Expanded(child: Text(text)),
      ],
    ),
  );
}

class FirstLessonReader extends StatefulWidget {
  final DemoState state;
  final int initialIndex;
  const FirstLessonReader({
    super.key,
    required this.state,
    this.initialIndex = 0,
  });
  @override
  State<FirstLessonReader> createState() => _FirstLessonReaderState();
}

class _FirstLessonReaderState extends State<FirstLessonReader> {
  late int index = widget.initialIndex;
  final scroll = ScrollController();
  bool busy = false;
  String? error;
  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  void move(int value) {
    setState(() => index = value);
    if (scroll.hasClients) scroll.jumpTo(0);
  }

  Future<void> next() async {
    setState(() => busy = true);
    widget.state.readFirstLessonChapter(firstLessonChapters[index].id);
    if (widget.state.saveError != null) widget.state.retrySave();
    try {
      await widget.state.flush();
      if (!mounted) return;
      setState(() {
        busy = false;
        error = null;
      });
      if (index < firstLessonChapters.length - 1) {
        move(index + 1);
      } else {
        Navigator.pop(context);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          busy = false;
          error = lessonText(
            'Saqlanmadi. Yana bosing yoki keyinroq qayta urinib ko‘ring.',
          );
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = firstLessonChapters[index];
    return LessonFrame(
      title: '${index + 1}/9 • 1-dars',
      controller: scroll,
      children: [
        LinearProgressIndicator(value: (index + 1) / 9),
        const SizedBox(height: 20),
        Text(c.title, style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 16),
        if (index == 0) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Image.asset(
              'assets/lessons/journalism_one/event.png',
              semanticLabel: lessonText(
                'Ikki voyaga yetgan xayoliy tadbir ishtirokchisi',
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            lessonText(
              'Xayoliy o‘quv sahnasi. AI bilan yaratilgan tasvir, haqiqiy vazir yoki voqea emas.',
            ),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 20),
        ],
        for (final p in c.paragraphs)
          Padding(
            padding: const EdgeInsets.only(bottom: 18),
            child: SelectableText(
              p,
              style: Theme.of(context).textTheme.bodyLarge!
                  .copyWith(height: 1.6),
            ),
          ),
        _Note(text: c.takeaway),
        const SizedBox(height: 24),
        if (error != null) Text(error!),
        PrimaryButton(
          busy
              ? lessonText('Saqlanmoqda…')
              : index == 8
              ? lessonText('O‘qib bo‘ldim — darsga qaytish')
              : lessonText('O‘qib bo‘ldim — keyingi bob'),
          onPressed: busy || widget.state.readOnly ? null : next,
        ),
        if (index > 0)
          TextButton(
            onPressed: busy ? null : () => move(index - 1),
            child: const Text('Oldingi bob'),
          ),
      ],
    );
  }
}

class FirstLessonGamePage extends StatefulWidget {
  final DemoState state;
  const FirstLessonGamePage({super.key, required this.state});
  @override
  State<FirstLessonGamePage> createState() => _FirstLessonGamePageState();
}

class _FirstLessonGamePageState extends State<FirstLessonGamePage> {
  late LessonGame game;
  final scroll = ScrollController();
  bool busy = true;
  String? error;
  @override
  void initState() {
    super.initState();
    game =
        widget.state.firstLesson.draft ??
        LessonGame(id: 'lesson-one:${DateTime.now().microsecondsSinceEpoch}');
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) save();
    });
  }

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  Future<void> save([VoidCallback? mutation]) async {
    if (!mounted) return;
    setState(() => busy = true);
    try {
      mutation?.call();
      widget.state.saveFirstLessonGame(game);
      if (widget.state.saveError != null) widget.state.retrySave();
      await widget.state.flush();
      error = null;
    } catch (_) {
      error = lessonText(
        'Natija saqlanmadi. Qayta urinib ko‘ring; ma’lumot hozir xotirada.',
      );
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> advance() async {
    await save(game.advance);
    if (mounted && scroll.hasClients) scroll.jumpTo(0);
  }

  Future<void> replay() async {
    await save(
      () => game = LessonGame(
        id: 'lesson-one:${DateTime.now().microsecondsSinceEpoch}',
      ),
    );
    if (mounted && scroll.hasClients) scroll.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) => CoreActivity(
    state: widget.state,
    contentId: firstJournalismGameId,
    child: LessonFrame(
      title: 'Dalil izidan',
      controller: scroll,
      children: [
        if (error != null) ...[
          Text(error!),
          TextButton(
            onPressed: busy ? null : () => save(),
            child: Text(lessonText('Saqlashni qayta urinish')),
          ),
        ],
        if (!game.finished) ...[
          Text(
            '${game.stage + 1}/5',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 10),
          LinearProgressIndicator(value: (game.stage + 1) / 5),
          const SizedBox(height: 18),
          Text(
            lessonText(
              'Barcha personaj va vaziyatlar xayoliy. Maqsad — obro‘ni yashirish emas, dalilni tekshirish.',
            ),
          ),
          const SizedBox(height: 20),
          if (game.stage == 0) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: AspectRatio(
                aspectRatio: 16 / 10,
                child: Image.asset(
                  'assets/lessons/journalism_one/event.png',
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(height: 12),
            _Note(
              icon: Icons.warning_amber_rounded,
              text: lessonText(
                'Lentada: «Vazirning sirli uchrashuvi!» Asl sana, joy va manba ko‘rsatilmagan. Bu — tekshirilmagan talqin.',
              ),
            ),
            const SizedBox(height: 20),
          ],
          if (game.evidenceStage)
            ...evidence(context)
          else
            ...question(context),
          const SizedBox(height: 22),
          PrimaryButton(
            game.stage == 4
                ? lessonText('Natijani ko‘rish')
                : 'Keyingi bosqich',
            onPressed: busy || error != null || !game.canAdvance
                ? null
                : advance,
          ),
          const SizedBox(height: 12),
          Text(
            lessonText('Chiqsangiz, o‘yin shu joydan davom etadi.'),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ] else
          ...result(context),
      ],
    ),
  );
  List<Widget> evidence(BuildContext context) => [
    Text(
      lessonText('3 ta tekshiruvni tanlang'),
      style: Theme.of(context).textTheme.headlineSmall,
    ),
    const SizedBox(height: 10),
    Text(
      lessonText(
        'Imkoniyat: ${3 - game.inspected.length}/3. Kartani ochish bir imkoniyat sarflaydi. Qaysi manbalar voqeani aniqlashtiradi?',
      ),
    ),
    const SizedBox(height: 14),
    for (final e in lessonEvidence)
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              OutlinedButton.icon(
                onPressed:
                    busy ||
                        game.inspected.contains(e.id) ||
                        game.inspected.length == 3
                    ? null
                    : () => save(() => game.inspect(e.id)),
                icon: Icon(
                  game.inspected.contains(e.id)
                      ? Icons.visibility
                      : Icons.search,
                ),
                label: Text(lessonText(e.title)),
              ),
              if (game.inspected.contains(e.id))
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(lessonText(e.detail)),
                ),
            ],
          ),
        ),
      ),
  ];
  List<Widget> question(BuildContext context) {
    final q = lessonDecisions[game.questionIndex],
        selected = game.answers[game.questionIndex];
    return [
      Text(
        lessonText(q.title),
        style: Theme.of(context).textTheme.headlineSmall,
      ),
      const SizedBox(height: 12),
      Text(
        lessonText(q.question),
        style: Theme.of(context).textTheme.titleLarge,
      ),
      const SizedBox(height: 18),
      for (final option in q.options.indexed)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: OutlinedButton(
            onPressed: busy || selected >= 0
                ? null
                : () => save(() => game.choose(option.$1)),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.all(18),
              backgroundColor: selected == option.$1
                  ? Palette.blue.withValues(alpha: .09)
                  : null,
            ),
            child: Row(
              children: [
                Icon(
                  selected == option.$1
                      ? Icons.check_circle
                      : Icons.radio_button_unchecked,
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(lessonText(option.$2))),
              ],
            ),
          ),
        ),
      if (selected >= 0) ...[
        const SizedBox(height: 12),
        Text(
          selected == q.correct
              ? 'Dalilga mos qaror'
              : lessonText('Bu qarorni qayta ko‘rib chiqing'),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        _Note(
          icon: selected == q.correct
              ? Icons.check_circle_outline
              : Icons.info_outline,
          text: lessonText(q.explanation),
        ),
      ],
    ];
  }

  List<Widget> result(BuildContext context) => [
    const Icon(Icons.fact_check_outlined, size: 64, color: Palette.blue),
    const SizedBox(height: 12),
    Text(
      'Dalil izidan — natija',
      style: Theme.of(context).textTheme.headlineMedium,
    ),
    const SizedBox(height: 16),
    Text('${game.score}/100', style: Theme.of(context).textTheme.displaySmall),
    const SizedBox(height: 8),
    Text(
      lessonText(
        'Bu faqat mashq bali. CV yoki umumiy reytingga ball qo‘shilmaydi.',
      ),
    ),
    const SizedBox(height: 20),
    _Note(
      text: lessonText(
        'Suratning kontekstini aniqladik. Shaxsiy munosabat haqidagi da’vo isbotlanmadi. E’tiborni burish haqiqatni o‘zgartirmaydi.',
      ),
    ),
    const Section('Qarorlaringiz'),
    for (final q in lessonDecisions.indexed)
      Card(
        child: ListTile(
          leading: Icon(
            game.answers[q.$1] == q.$2.correct
                ? Icons.check_circle
                : Icons.info_outline,
            color: game.answers[q.$1] == q.$2.correct
                ? Palette.green
                : Palette.red,
          ),
          title: Text(lessonText(q.$2.title)),
          subtitle: Text(lessonText(q.$2.explanation)),
        ),
      ),
    Text(
      lessonText(
        'Manba tanlash: ${game.evidenceScore}/20 • ${game.inspected.map((id) => lessonEvidence.firstWhere((e) => e.id == id).title).join(', ')}',
      ),
    ),
    const SizedBox(height: 24),
    PrimaryButton(
      lessonText('Qayta o‘ynash'),
      onPressed: busy || error != null ? null : replay,
    ),
    const SizedBox(height: 12),
    OutlinedButton.icon(
      onPressed: busy ? null : () => Navigator.pop(context),
      icon: const Icon(Icons.arrow_back),
      label: const Text('Darsga qaytish'),
    ),
  ];
}

class FirstLessonSourcesPage extends StatelessWidget {
  const FirstLessonSourcesPage({super.key});
  @override
  Widget build(BuildContext context) => LessonFrame(
    title: 'Manbalar',
    children: [
      const Text('USTOZ JURNALIST | Jahongir Boltaboyev'),
      const SizedBox(height: 16),
      Text(
        lessonText(
          'Dars muallifning kirish hikoyasi hamda 30 slaydli taqdimotidagi o‘quv matniga asoslangan. Kirish videoning so‘zma-so‘z transkripti emas.',
        ),
      ),
      const SizedBox(height: 12),
      Text(
        lessonText(
          'Kabinet va tadbir surati taqdimotdan olindi. Muallif izohiga ko‘ra, ular AI bilan yaratilgan xayoliy sahnalardir. Tarixiy arxiv fotosurati deb ko‘rsatilmaydi.',
        ),
      ),
      const Section('Tekshirish uchun manbalar'),
      for (final entry in const {
        'Gutenberg • Library of Congress':
            'https://www.loc.gov/exhibits/bibles/the-gutenberg-bible.html',
        'Joseph Pulitzer • Pulitzer Prizes':
            'https://www.pulitzer.org/page/biography-joseph-pulitzer',
        'Richard Jewell • FBI Atlanta':
            'https://www.fbi.gov/history/field-office-histories/atlanta',
        'Pentagon Papers • National Archives':
            'https://www.archives.gov/research/pentagon-papers',
        'Watergate • FBI':
            'https://www.fbi.gov/history/cases-and-criminals/watergate',
        'Nixon • National Archives': 'https://www.archives.gov/education/lessons/watergate-constitution/chronology.html',
      }.entries)
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(entry.key),
          trailing: const Icon(Icons.open_in_new),
          onTap: () async {
            final ok = await openLessonLink(Uri.parse(entry.value));
            if (!ok && context.mounted) {
              notice(
                context,
                lessonText('Havola ochilmadi. Internetni tekshiring.'),
              );
            }
          },
        ),
      const SizedBox(height: 12),
      Text(lessonText('Tashqi manbalarni ochish internet talab qiladi.')),
    ],
  );
}
