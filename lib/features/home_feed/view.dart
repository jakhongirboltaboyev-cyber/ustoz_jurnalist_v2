import '../news/view.dart';
import '../reportaj/page.dart';

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../data/catalog.dart';
import '../../pages/courses.dart';
import '../../ui/design.dart';
import '../accounts/service.dart';
import '../admission/controller.dart' show admissionActor;
import '../admission/page.dart';
import '../admission/storage.dart';
import '../cv_editor.dart';
import '../learning.dart';
import '../lesson_one/page.dart';
import '../notiqlik/session.dart';
import 'catalog.dart';
import 'controller.dart';
import 'storage.dart';
import 'published_page.dart';
import '../../core/journey/scope.dart';

class HomeLearningFeed extends StatefulWidget {
  final DemoState state;
  final HomeFeedController? controller;
  final HomeFeedCatalog? catalog;
  const HomeLearningFeed({
    super.key,
    required this.state,
    this.controller,
    this.catalog,
  });
  @override
  State<HomeLearningFeed> createState() => _HomeLearningFeedState();
}

class _HomeLearningFeedState extends State<HomeLearningFeed>
    with WidgetsBindingObserver {
  final pages = PageController(viewportFraction: .82);
  HomeFeedController? controller;
  HomeFeedCatalog? catalog;
  String? owner, error;
  Timer? midnight;
  int page = 0;
  List<NewsCardData> newsCards = [];
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.controller != null) {
      controller = widget.controller;
      catalog = widget.catalog;
      return;
    }
    final account = AccountScope.of(context);
    final key = account?.hasLocalAccount == true
        ? 'account:${AccountController.base}:${account!.storageUid}'
        : 'guest-local';
    if (owner != key) {
      owner = key;
      controller?.dispose();
      controller = null;
      catalog = null;
      unawaited(load(key));
    }
    controller?.journey = JourneyScope.of(context);
  }

  Future<void> load(String key) async {
    HomeFeedController? candidate;
    try {
      final actor = admissionActor(key);
      candidate = HomeFeedController(
        await openAdmissionRepository('$actor-home-feed-v1'),
        actor,
        await FeedPerson.load(),
        legacy: await openLegacyFeedReader(actor),
      );
      await candidate.load();
      final loaded = await HomeFeedCatalog.load();
      final latest = await loadNewsSnapshot();
      if (!mounted || owner != key) {
        candidate.dispose();
        return;
      }
      candidate.journey = JourneyScope.read(context);
      setState(() {
        controller = candidate;
        catalog = loaded;
        newsCards = latest.take(3).toList();
        error = null;
      });
      unawaited(
        loadNews(home: true).then((fresh) {
          if (mounted && owner == key) {
            setState(() {
              newsCards = fresh.take(3).toList();
            });
          }
        }),
      );
      scheduleMidnight();
    } catch (_) {
      candidate?.dispose();
      if (mounted && owner == key) {
        setState(() => error = 'Lenta yuklanmadi. Qayta urinib ko‘ring.');
      }
    }
  }

  void scheduleMidnight() {
    midnight?.cancel();
    final now = DateTime.now();
    midnight = Timer(
      DateTime(now.year, now.month, now.day + 1).difference(now),
      () {
        unawaited(refresh());
        scheduleMidnight();
      },
    );
  }

  Future<void> refresh() async {
    if (controller == null || controller!.readOnly) return;
    try {
      await controller!.refresh();
    } catch (_) {
      /* Controller exposes a retryable error. */
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) {
      unawaited(refresh());
      scheduleMidnight();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    midnight?.cancel();
    pages.dispose();
    if (widget.controller == null) controller?.dispose();
    super.dispose();
  }

  Widget course() => CoursePage(
    course: courses.firstWhere((c) => c.id == 'course-applicant'),
    state: widget.state,
  );
  void openLesson(FeedLesson lesson) {
    // Admission entry stays behind its existing track unlock policy.
    final Widget destination;
    switch (lesson.destination) {
      case 'asset':
        destination = PublishedFeedLessonPage(
          lesson: lesson,
          actor: admissionActor(owner ?? 'guest-local'),
        );
      case 'mini':
        destination = MiniLessonPage(state: widget.state, lessonId: lesson.id);
      case 'journalism-one':
        destination = FirstJournalismLessonPage(state: widget.state);
      case 'notiqlik':
        destination = NotiqlikHost(
          state: widget.state,
          initialLesson: int.tryParse(lesson.id.split('-').last),
        );
      default:
        destination = AdmissionHost(
          initial: lesson.id.startsWith('essay_')
              ? 'essay-track'
              : 'interview-track',
        );
    }
    openPage(context, destination);
  }

  Widget tile({
    required IconData icon,
    required String title,
    required String body,
    required String action,
    required VoidCallback? onTap,
    Color color = const Color(0xffEAF2FD),
    String? image,
  }) => Material(
    color: color,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 44, color: Palette.blue),
            const SizedBox(height: 16),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    if (image != null)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Image.asset(
                          image,
                          fit: BoxFit.contain,
                          semanticLabel: title,
                        ),
                      ),
                    const SizedBox(height: 12),
                    Text(body, style: Theme.of(context).textTheme.titleMedium),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: onTap,
              icon: const Icon(Icons.arrow_forward),
              label: Text(action),
            ),
          ],
        ),
      ),
    ),
  );
  Widget item(FeedEntry entry) {
    switch (entry.type) {
      case 'news':
        return NewsTile(
          item: newsCards.firstWhere((n) => n.id == entry.id),
          compact: true,
        );
      case 'reportaj_snippet':
        final snippet = entry.reportaj!;
        return tile(
          icon: Icons.article_outlined,
          title: snippet.headline,
          body: snippet.excerpt,
          action: snippet.cta,
          image: snippet.images.firstOrNull,
          onTap: () =>
              openPage(context, reportajDestination(snippet.id, widget.state)),
        );
      case 'promo_admission':
        return Semantics(
          button: true,
          label: 'Jurnalistika ijodiy imtihoni. Mavjud Abituriyent jurnalist kursini ochish',
          child: Material(
            color: Colors.white,
            child: InkWell(
              key: const Key('feed-promo'),
              onTap: () => openPage(context, course()),
              child: Center(
                child: AspectRatio(
                  aspectRatio: 1672 / 941,
                  child: Image.asset(
                    'assets/home_feed/promo_jurnalistika_ijodiy_imtihon.png',
                    fit: BoxFit.contain,
                    excludeFromSemantics: true,
                  ),
                ),
              ),
            ),
          ),
        );
      case 'daily_test':
        return tile(
          icon: Icons.quiz_outlined,
          title: 'Kunlik test',
          body: 'Mavjud 5 mini-dars asosidagi 5 savol. Javoblar va oldingi natijalar saqlanadi.\n\nSuhbatning 40 savoli alohida ochiq mashq sifatida kursda mavjud.',
          action: 'Testni boshlash',
          onTap: catalog!.dailyBankVerified
              ? () => openPage(context, DailyTestPage(state: widget.state))
              : null,
          color: const Color(0xffFFF2BA),
        );
      case 'cv_entry':
        return tile(
          icon: Icons.description_outlined,
          title: 'Professional CV',
          body: 'O‘zingiz haqingizdagi haqiqiy ma’lumotlardan CV yarating yoki mavjud qoralamani davom ettiring.',
          action: 'CV yaratish',
          onTap: () => openPage(context, CvPage(state: widget.state)),
          color: const Color(0xffDEF6EB),
        );
      case 'journalist_of_day':
        return person();
      default:
        final lesson = entry.lesson!;
        final quiz = entry.type == 'lesson_quiz';
        return tile(
          icon: quiz ? Icons.fact_check_outlined : Icons.menu_book_outlined,
          title: lesson.title,
          body: quiz
              ? '${lesson.verifiedQuestions.where((q) => q.type == 'single_choice').length} ta manbali savol. Amaldagi dars va mashqlarni oching.'
              : lesson.id == 'suhbat_bank'
              ? '40 ta ochiq savol. Javoblar avtomatik to‘g‘ri yoki noto‘g‘ri deb baholanmaydi. Birinchi darsdan keyin mavjud trenajyor ochiladi.'
              : 'Mavjud darsni o‘rganing va amaliy mashqlarni bajaring. Sahifani ochish darsni yakunlangan deb belgilamaydi.',
          action: quiz ? 'Mashqlarni ochish' : 'Darsni ochish',
          onTap: () => quiz && lesson.destination == 'mini'
              ? openPage(
                  context,
                  DailyTestPage(state: widget.state, practice: true),
                )
              : openLesson(lesson),
        );
    }
  }

  Widget person() {
    final p = controller!.today;
    if (p == null) {
      return const Center(child: Text('Bugungi jurnalist mavjud emas.'));
    }
    final answer = controller!.answer(p.id);
    return ColoredBox(
      color: const Color(0xffFCEEF4),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Bugungi jurnalist • ${controller!.day}',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.asset(
                    p.portrait,
                    key: const Key('feed-journalist-photo'),
                    width: 92,
                    height: 92,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const SizedBox(
                      width: 92,
                      height: 92,
                      child: Icon(Icons.person_outline, size: 50),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    p.name,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.question,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    for (final option in p.options.indexed)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: OutlinedButton(
                          onPressed: answer != null
                              ? null
                              : () async {
                                  try {
                                    await controller!.submit(p.id, option.$1);
                                  } catch (_) {
                                    /* Error displayed below. */
                                  }
                                },
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              '${answer == option.$1 ? '✓ ' : ''}${option.$2}',
                            ),
                          ),
                        ),
                      ),
                    if (answer != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        answer == p.correct
                            ? 'Javob mos.'
                            : 'To‘g‘ri javob: ${p.options[p.correct]}',
                      ),
                      Text(p.explanation),
                      TextButton(
                        onPressed: () => openPage(context, course()),
                        child: const Text('Abituriyent jurnalist kursi'),
                      ),
                    ],
                    const SizedBox(height: 10),
                    const Text(
                      'Surat va savol: taqdim etilgan mualliflik paketi. Keyingi jurnalist yangi kalendar kuni ko‘rinadi.',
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

  @override
  Widget build(BuildContext context) {
    if (controller == null || catalog == null) {
      return SizedBox(
        height: 260,
        child: Center(
          child: error == null
              ? const Text('Lenta yuklanmoqda…')
              : TextButton(onPressed: () => load(owner!), child: Text(error!)),
        ),
      );
    }
    return ListenableBuilder(
      listenable: Listenable.merge([controller!, widget.state]),
      builder: (context, _) {
        if (controller!.readOnly) {
          return Padding(
            padding: const EdgeInsets.all(20),
            child: Text(controller!.error!),
          );
        }
        final entries = [
          ...catalog!
              .entriesFor(widget.state.completed, DateTime.now())
              .take(1),
          for (final card in newsCards) FeedEntry(card.id, 'news'),
          ...catalog!
              .entriesFor(widget.state.completed, DateTime.now())
              .skip(1),
        ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Text(
                'Yana bir qadam.',
                style: TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.w800,
                  color: Palette.ink,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Yuqoriga / pastga svayp qiling • ${page + 1}/${entries.length}',
                    ),
                  ),
                  IconButton(
                    tooltip: 'Bugungi lentani yangilash',
                    onPressed: refresh,
                    icon: const Icon(Icons.refresh),
                  ),
                ],
              ),
            ),
            if (controller!.error != null)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text(controller!.error!),
              ),
            SizedBox(
              height: math.min(
                760,
                math.max(480, MediaQuery.sizeOf(context).height * .76),
              ),
              child: PageView.builder(
                key: const Key('home-vertical-feed'),
                controller: pages,
                scrollDirection: Axis.vertical,
                pageSnapping: true,
                itemCount: entries.length,
                onPageChanged: (v) => setState(() => page = v),
                itemBuilder: (context, index) => Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: ClipRRect(
                    key: ValueKey(entries[index].id),
                    borderRadius: BorderRadius.circular(24),
                    child: item(entries[index]),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
