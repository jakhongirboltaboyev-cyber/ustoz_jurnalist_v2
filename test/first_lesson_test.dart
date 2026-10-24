import 'package:ustoz_jurnalist/features/core_step.dart';
import 'package:ustoz_jurnalist/core/models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ustoz_jurnalist/data/catalog.dart';
import 'package:ustoz_jurnalist/features/lesson_one/model.dart';
import 'package:ustoz_jurnalist/features/lesson_one/content.dart';
import 'package:ustoz_jurnalist/features/lesson_one/page.dart';
import 'package:ustoz_jurnalist/pages/courses.dart';
import 'package:ustoz_jurnalist/repositories/local_repository.dart';
import 'package:ustoz_jurnalist/ui/design.dart';

LessonGame win([String id = 'winning']) {
  final g = LessonGame(id: id);
  g.choose(0);
  g.advance();
  for (final id in ['original', 'program', 'reply']) {
    g.inspect(id);
  }
  g.advance();
  for (final a in [1, 2, 1]) {
    g.choose(a);
    g.advance();
  }
  return g;
}

void main() {
  test(
    'Game follows evidence budget, locks choices, computes score and replays',
    () {
      final g = LessonGame(id: 'test');
      expect(() => g.advance(), throwsStateError);
      g.choose(1);
      expect(() => g.choose(0), throwsStateError);
      g.advance();
      g.inspect('comments');
      expect(() => g.inspect('comments'), throwsStateError);
      g.inspect('repost');
      expect(() => g.advance(), throwsStateError);
      g.inspect('original');
      expect(() => g.inspect('reply'), throwsStateError);
      g.advance();
      for (final a in [0, 0, 0]) {
        g.choose(a);
        g.advance();
      }
      expect(g.finished, isTrue);
      expect(g.score, 7);
      expect(win().score, 100);
      expect(win().outcomes.values, everyElement(isTrue));
      expect(() => g.choose(0), throwsStateError);
      expect(LessonGame(id: 'replay').answers, everyElement(-1));
    },
  );
  test('Malformed or future choices cannot become saved results', () {
    final raw = LessonGame(id: 'bad').toJson();
    raw['answers'] = [0, 1, -1, -1];
    expect(() => LessonGame.fromJson(raw), throwsFormatException);
    expect(
      () => LessonAttempt.fromJson({
        'game': LessonGame(id: 'unfinished').toJson(),
        'completedAt': DateTime.now().toIso8601String(),
      }),
      throwsFormatException,
    );
  });
  test('Nine source chapters align with progress ids and all 30 slides', () {
    expect(
      firstLessonChapters.map((c) => c.id).toSet(),
      firstJournalismChapterIds,
    );
    expect(firstLessonChapters.expand((c) => c.slides).toSet(), {
      for (var i = 1; i <= 30; i++) i,
    });
    expect(firstLessonChapters.every((c) => c.paragraphs.isNotEmpty), isTrue);
    expect(
      firstLessonChapters.first.paragraphs.join(' '),
      contains('Menga bitta surat va internet kifoya.'),
    );
    expect(firstJournalismVideo, 'https://www.youtube.com/watch?v=qjmt9NFW__0');
  });
  test('Old data, partial game and completed lesson survive restore without CV points', () async {
    final repo = MemoryRepository();
    final state = DemoState(repository: repo);
    state.cv.fullName = 'Avvalgi foydalanuvchi';
    state.complete('lesson-facts');
    state.completeFirstLesson();
    expect(state.completed, isNot(contains(firstJournalismLessonId)));
    state.readFirstLessonChapter('photo');
    final g = LessonGame(id: 'persist');
    g.choose(0);
    g.advance();
    g.inspect('original');
    state.saveFirstLessonGame(g);
    await state.flush();
    final restored = await DemoState.restore(repo);
    expect(restored.firstLesson.draft!.stage, 1);
    expect(restored.firstLesson.draft!.inspected, {'original'});
    expect(restored.firstLesson.read, {'photo'});
    expect(restored.cv.fullName, 'Avvalgi foydalanuvchi');
    for (final id in firstJournalismChapterIds) {
      restored.readFirstLessonChapter(id);
    }
    restored.saveFirstLessonGame(win('result'));
    restored.saveFirstLessonGame(win('result'));
    restored.completeFirstLesson();
    restored.completeFirstLesson();
    await restored.flush();
    final last = await DemoState.restore(repo);
    expect(last.firstLesson.attempts.length, 1);
    expect(last.firstLesson.bestScore, 100);
    expect(last.firstLesson.draft, isNull);
    expect(
      last.completed,
      containsAll(['lesson-facts', firstJournalismLessonId]),
    );
    expect(
      last.progress.where((p) => p.lessonId == firstJournalismLessonId).length,
      1,
    );
    expect(last.ratingPolicy.approved, isFalse);
    expect(last.cv.fullName, 'Avvalgi foydalanuvchi');
  });
  test(
    'Corrupt lesson data is quarantined while existing profile remains usable',
    () async {
      final repo = MemoryRepository();
      final state = DemoState();
      state.cv.fullName = 'Saqlangan CV';
      final raw = state.toJson();
      raw['journalismLessonOne'] = {'version': 999};
      await repo.write(raw);
      final restored = await DemoState.restore(repo);
      expect(restored.readOnly, isFalse);
      expect(restored.cv.fullName, 'Saqlangan CV');
      expect(restored.quarantined, contains('journalismLessonOne'));
      expect(restored.firstLesson.read, isEmpty);
    },
  );
  testWidgets('First real lesson opens from existing course and module', (
    tester,
  ) async {
    final state = DemoState();
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme(),
        home: CoursesPage(state: state),
      ),
    );
    await tester.tap(find.text('Jurnalistika — ilk qadam'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1-dars. Jurnalistika nima?'));
    await tester.pumpAndSettle();
    expect(find.byType(FirstJournalismLessonPage), findsOneWidget);
    expect(find.text('Jahongir Boltaboyev'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Jurnalistik darslar'));
    await tester.tap(find.text('Jurnalistik darslar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1-dars. Jurnalistika nima?'));
    await tester.pumpAndSettle();
    expect(find.byType(FirstJournalismLessonPage), findsOneWidget);
  });
  testWidgets('Recommendation routes to the implemented first lesson', (
    tester,
  ) async {
    final state = DemoState();
    const decision = RecommendationDecision(
      id: 'first-lesson-step',
      contentId: firstJournalismLessonId,
      day: '2026-10-24',
      reason: 'Dars',
      score: 1,
      evidence: [],
      factors: {},
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme(),
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => openRecommendedStep(context, state, decision),
              child: const Text('Ochish'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Ochish'));
    await tester.pumpAndSettle();
    expect(find.byType(FirstJournalismLessonPage), findsOneWidget);
  });
  testWidgets('Ready lesson completes once through its actual button', (
    tester,
  ) async {
    final state = DemoState();
    for (final id in firstJournalismChapterIds) {
      state.readFirstLessonChapter(id);
    }
    state.saveFirstLessonGame(win('ready'));
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme(),
        home: FirstJournalismLessonPage(state: state),
      ),
    );
    await tester.ensureVisible(find.text('Darsni yakunlash'));
    await tester.tap(find.text('Darsni yakunlash'));
    await tester.pumpAndSettle();
    expect(state.completed, contains(firstJournalismLessonId));
    expect(
      state.progress.where((p) => p.lessonId == firstJournalismLessonId).length,
      1,
    );
    expect(find.text('Dars yakunlangan'), findsOneWidget);
  });
  testWidgets('Video launches requested YouTube URL with offline fallback', (
    tester,
  ) async {
    Uri? opened;
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme(),
        home: FirstJournalismLessonPage(
          state: DemoState(),
          launch: (uri) async {
            opened = uri;
            return false;
          },
        ),
      ),
    );
    final button = find.text(lessonText('Videodarsni YouTube’da ochish'));
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(opened.toString(), firstJournalismVideo);
    expect(find.textContaining(lessonText('Video ochilmadi.')), findsOneWidget);
    expect(
      find.widgetWithText(SelectableText, firstJournalismVideo),
      findsOneWidget,
    );
  });
  testWidgets('Reader marks all nine chapters then returns to lesson', (
    tester,
  ) async {
    final state = DemoState();
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme(),
        home: FirstJournalismLessonPage(state: state),
      ),
    );
    await tester.ensureVisible(find.text('Darsni boshlash'));
    await tester.tap(find.text('Darsni boshlash'));
    await tester.pumpAndSettle();
    for (var i = 0; i < 9; i++) {
      final text = lessonText(
        i == 8
            ? 'O‘qib bo‘ldim — darsga qaytish'
            : 'O‘qib bo‘ldim — keyingi bob',
      );
      await tester.ensureVisible(find.text(text));
      await tester.tap(find.text(text));
      await tester.pumpAndSettle();
    }
    expect(state.firstLesson.read, firstJournalismChapterIds);
    expect(find.byType(FirstJournalismLessonPage), findsOneWidget);
    expect(state.completed, isNot(contains(firstJournalismLessonId)));
  });
  testWidgets('Game round, result, replay and return work on compact screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final state = DemoState();
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme(),
        home: FirstJournalismLessonPage(state: state),
      ),
    );
    final start = find.text(lessonText('O‘yinni boshlash'));
    await tester.ensureVisible(start);
    await tester.tap(start);
    await tester.pumpAndSettle();
    Future<void> tap(String text) async {
      await tester.ensureVisible(find.text(text).last);
      await tester.tap(find.text(text).last);
      await tester.pumpAndSettle();
    }

    await tap(lessonText(lessonDecisions[0].options[0]));
    await tap('Keyingi bosqich');
    for (final id in ['original', 'program', 'reply']) {
      await tap(lessonText(lessonEvidence.firstWhere((e) => e.id == id).title));
    }
    await tap('Keyingi bosqich');
    for (var i = 1; i < 4; i++) {
      await tap(
        lessonText(lessonDecisions[i].options[lessonDecisions[i].correct]),
      );
      await tap(i == 3 ? lessonText('Natijani ko‘rish') : 'Keyingi bosqich');
    }
    expect(find.text('100/100'), findsOneWidget);
    expect(state.firstLesson.attempts.length, 1);
    await tap(lessonText('Qayta o‘ynash'));
    expect(state.firstLesson.draft!.stage, 0);
    expect(state.firstLesson.attempts.length, 1);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(FirstJournalismLessonPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Lesson hero fits 320px phone with enlarged text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme(),
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 568),
            textScaler: TextScaler.linear(1.6),
          ),
          child: FirstJournalismLessonPage(state: DemoState()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
