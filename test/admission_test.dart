import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ustoz_jurnalist/features/admission/model.dart';
import 'package:ustoz_jurnalist/features/admission/controller.dart';
import 'package:ustoz_jurnalist/features/admission/page.dart';
import 'package:ustoz_jurnalist/features/admission/video.dart';
import 'package:ustoz_jurnalist/core/journey/controller.dart';
import 'package:ustoz_jurnalist/repositories/local_repository.dart';
import 'package:ustoz_jurnalist/ui/design.dart';

class FailingAdmissionRepository implements LocalRepository {
  @override
  Future<Map<String, dynamic>?> read() async => null;
  @override
  Future<void> write(Map<String, dynamic> data) async =>
      throw const FileSystemException('disk full');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  Future<AdmissionController> fresh({
    LocalRepository? repo,
    JourneyController? core,
    String actor = 'guest-test',
  }) async {
    final c = AdmissionController(
      repo ?? MemoryRepository(),
      actor,
      journey: core,
    );
    await c.load();
    return c;
  }

  Future<void> intro(AdmissionController c) async {
    await c.saveDraft('esse_nima', 'Mening fikrim va asosim.', [
      true,
      true,
      true,
    ]);
    await c.completeLesson('esse_nima');
  }

  test(
    'All 12 source sections reconstruct full author text without deletion',
    () async {
      final content = await AdmissionContent.load();
      final m = jsonDecode(
        await rootBundle.loadString('assets/admission/lessons.json'),
      ) as Map;
      expect(content.lessons.length, 12);
      expect(content.questions.length, 40);
      expect(content.questions.map((q) => q['id']).toSet().length, 40);
      expect(content.questions.map((q) => q['question']).toSet().length, 40);
      expect(
        '${m['sourcePreamble']}${content.lessons.map((l) => l['body']).join()}',
        await rootBundle.loadString(
          'assets/admission/Esse_va_Suhbat_toliq_matn.txt',
        ),
      );
    },
  );
  test('Scores validate sums, HTTPS origins, expiry and imports', () async {
    final scores = await loadScores();
    expect(scores.json['total'], 189);
    expect(scores.stale(DateTime(2027, 1, 2)), true);
    expect(
      () => AdmissionScores({...scores.json, 'total': 190}),
      throwsFormatException,
    );
    expect(
      () => AdmissionScores({
        ...scores.json,
        'sources': ['https://example.com'],
      }),
      throwsFormatException,
    );
    final c = await fresh();
    await c.importScores({
      ...scores.json,
      'year': '2027/2028',
      'validUntil': '2028-01-01',
    });
    expect(c.data['scores']['year'], '2027/2028');
    c.dispose();
  });
  test(
    'Opening guide and saving draft never completes lesson, duplicates ignored',
    () async {
      final core = JourneyController(
        repository: MemoryRepository(),
        actor: 'core-test',
      );
      await core.load();
      final c = await fresh(core: core);
      c.guideOpened();
      await core.flush();
      expect(core.completed, isEmpty);
      await c.saveDraft('esse_nima', 'Texnik test matni', [
        false,
        false,
        false,
      ]);
      await core.flush();
      expect(c.completed, isEmpty);
      expect(core.completed, isEmpty);
      final count = core.memory.events.length;
      await c.saveDraft('esse_nima', 'Texnik test matni', [
        false,
        false,
        false,
      ]);
      await core.flush();
      expect(core.memory.events.length, count);
      expect(jsonEncode(core.toJson()), isNot(contains('Texnik test matni')));
      expect(() => c.completeLesson('esse_nima'), throwsStateError);
      c.dispose();
      core.dispose();
    },
  );
  test(
    'Intro practice gate, real completion and subjective answers not scored',
    () async {
      final core = JourneyController(
        repository: MemoryRepository(),
        actor: 'core-test',
      );
      await core.load();
      final c = await fresh(core: core);
      expect(() => c.completeLesson('pafos'), throwsStateError);
      await intro(c);
      await core.flush();
      expect(c.unlocked, true);
      expect(core.completed, contains('admission:esse_nima'));
      final count = core.memory.events.length;
      await c.completeLesson('esse_nima');
      await core.flush();
      expect(core.memory.events.length, count);
      await c.saveDraft('suhbat_001', 'Men mustaqil fikr bildiraman', [
        true,
        true,
        true,
      ]);
      await c.completePractice('suhbat_001');
      await core.flush();
      expect(
        core.memory.events.values.any(
          (e) => e.action == 'interview_practice_completed',
        ),
        true,
      );
      expect(
        core.memory.events.values
            .where((e) => e.contentId.startsWith('admission:'))
            .every((e) => e.outcomes.isEmpty && e.game == null),
        true,
      );
      c.dispose();
      core.dispose();
    },
  );
  test('Draft checklist is copied; later UI mutation cannot change persisted state', () async {
    final c = await fresh();
    final checks = [true, true, true];
    await c.saveDraft('esse_nima', 'Asos', checks);
    checks[0] = false;
    expect(c.checks('esse_nima'), [true, true, true]);
    c.dispose();
  });
  test('Real file persistence restores private drafts and old external progress untouched', () async {
    final dir = await Directory.systemTemp.createTemp('admission-test-');
    final old = File('${dir.path}/old-progress.json');
    await old.writeAsString('{"lesson":"old","completed":true}');
    final repo = FileRepository(File('${dir.path}/admission/progress.json'));
    var c = await fresh(repo: repo);
    await intro(c);
    await c.saveDraft('workshop', 'Faqat qurilmadagi qoralama', [
      false,
      true,
      false,
    ]);
    c.dispose();
    c = await fresh(repo: repo);
    expect(c.unlocked, true);
    expect(c.draft('workshop'), 'Faqat qurilmadagi qoralama');
    expect(c.checks('workshop'), [false, true, false]);
    expect(await old.readAsString(), '{"lesson":"old","completed":true}');
    c.dispose();
    await dir.delete(recursive: true);
  });
  test(
    'Wrong actor and future schema fail closed without overwriting original',
    () async {
      final repo = MemoryRepository();
      var c = await fresh(repo: repo);
      await intro(c);
      c.dispose();
      final before = jsonEncode(await repo.read());
      c = await fresh(repo: repo, actor: 'other-user');
      expect(c.readOnly, true);
      await expectLater(
        c.saveDraft('esse_nima', 'x', [true, true, true]),
        throwsStateError,
      );
      expect(jsonEncode(await repo.read()), before);
      c.dispose();
    },
  );
  test('Failed write rolls back completion and never emits event', () async {
    final core = JourneyController(
      repository: MemoryRepository(),
      actor: 'core',
    );
    await core.load();
    final c = await fresh(repo: FailingAdmissionRepository(), core: core);
    await expectLater(
      c.saveDraft('esse_nima', 'Draft', [true, true, true]),
      throwsA(isA<FileSystemException>()),
    );
    await core.flush();
    expect(c.draft('esse_nima'), '');
    expect(core.memory.events, isEmpty);
    expect(c.error, isNotNull);
    c.dispose();
    core.dispose();
  });
  test('Exam resumes and requires essay plus 3 actual reviewed answers; repeat archives', () async {
    final repo = MemoryRepository();
    var c = await fresh(repo: repo);
    await intro(c);
    await c.startExam();
    final began = c.data['examStarted'];
    expect(() => c.finishExam(), throwsStateError);
    await c.saveDraft('exam-essay', 'Esse', [true, true, true]);
    c.dispose();
    c = await fresh(repo: repo);
    expect(c.hasExam, true);
    expect(c.data['examStarted'], began);
    for (final id in [
      'exam-suhbat_001',
      'exam-suhbat_002',
      'exam-suhbat_003',
    ]) {
      await c.saveDraft(id, 'Asoslangan javob', [true, true, true]);
    }
    await c.finishExam();
    expect(c.hasExam, false);
    await c.startExam();
    expect(c.draft('exam-essay'), '');
    expect((c.data['examHistory'] as List).length, 1);
    expect(() => c.finishExam(), throwsStateError);
    c.dispose();
  });
  test(
    'Admission draft drives resume and completion drives real next lesson',
    () async {
      final core = JourneyController(
        repository: MemoryRepository(),
        actor: 'core',
      );
      await core.load();
      final c = await fresh(core: core);
      await intro(c);
      await core.flush();
      await c.saveDraft('workshop', 'Xususiy esse', [false, false, false]);
      await core.flush();
      expect(core.candidates.first.content.id, 'admission:workshop');
      expect(core.candidates.first.reason, contains('qoralama'));
      await c.saveDraft('workshop', 'Xususiy esse', [true, true, true]);
      await c.completePractice('workshop');
      await core.flush();
      expect(
        core.candidates.any(
          (r) => r.content.id == 'admission:aforizm' && r.evidence.isNotEmpty,
        ),
        true,
      );
      expect(jsonEncode(core.toJson()), isNot(contains('Xususiy esse')));
      c.dispose();
      core.dispose();
    },
  );
  test('Module opt-out and unavailable locked lessons excluded', () async {
    final core = JourneyController(
      repository: MemoryRepository(),
      actor: 'core',
    );
    await core.load();
    expect(
      core.candidates.any((r) => r.content.id == 'admission:aforizm'),
      false,
    );
    await core.configure(link: 'admission', linked: false);
    final c = await fresh(core: core);
    await intro(c);
    await core.flush();
    expect(core.memory.events, isEmpty);
    expect(c.unlocked, true);
    c.dispose();
    core.dispose();
  });
  test('Videos reject malformed URLs, offline gives useful message, valid opens externally', () async {
    var launches = 0;
    expect(
      await openAdmissionVideo(
        'https://youtu.be/hd0lVS_tsH8',
        online: () async => false,
        launch: (u) async {
          launches++;
          return true;
        },
      ),
      contains('internet kerak'),
    );
    expect(launches, 0);
    expect(
      await openAdmissionVideo('https://evil.test/video'),
      contains('noto‘g‘ri'),
    );
    expect(
      await openAdmissionVideo(
        'https://youtu.be/KCqY1w_e_6w',
        online: () async => true,
        launch: (u) async {
          launches++;
          return true;
        },
      ),
      isNull,
    );
    expect(launches, 1);
    expect(
      await openAdmissionVideo(
        'https://youtu.be/hd0lVS_tsH8',
        online: () async => true,
        launch: (u) async => false,
      ),
      contains('ochilmadi'),
    );
  });
  test('Objective quiz counters recommend review without grading subjective essays', () async {
    final core = JourneyController(
      repository: MemoryRepository(),
      actor: 'core-review',
    );
    await core.load();
    final c = await fresh(core: core);
    await intro(c);
    await c.quiz([1, 0, 1]);
    await core.flush();
    final quiz = core.memory.events.values.firstWhere(
      (e) => e.action == 'admission_quiz_completed',
    );
    expect(quiz.counters['correctAnswers'], 1);
    expect(quiz.outcomes, isEmpty);
    expect(
      core.candidates.any(
        (r) =>
            r.content.id == 'admission:review' && r.evidence.contains(quiz.id),
      ),
      true,
    );
    c.dispose();
    core.dispose();
  });
  test('Future or malformed admission snapshot remains unchanged', () async {
    for (final extra in <Map<String, dynamic>>[
      {'schemaVersion': 2},
      {
        'drafts': {
          'workshop': {'text': 4},
        },
      },
    ]) {
      final repo = MemoryRepository();
      final a = await fresh(repo: repo);
      await intro(a);
      a.dispose();
      final old = (await repo.read())!..addAll(extra);
      await repo.write(old);
      final before = jsonEncode(await repo.read());
      final b = await fresh(repo: repo);
      expect(b.readOnly, true);
      expect(jsonEncode(await repo.read()), before);
      b.dispose();
    }
  });
  testWidgets(
    '320px editor saves actual draft and self-review gates completion',
    (tester) async {
      tester.view.physicalSize = const Size(320, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final c = AdmissionController(MemoryRepository(), 'widget');
      await c.load();
      await tester.pumpWidget(
        MaterialApp(
          theme: appTheme(),
          home: Scaffold(
            body: AdmissionEditor(
              controller: c,
              id: 'workshop',
              question: 'Mening fikrim',
              onFinished: () async {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('admission-answer')),
        'Shaxsiy test qoralamasi',
      );
      await tester.pump();
      final save = find.text('Qoralamani saqlash');
      await tester.ensureVisible(save);
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(c.draft('workshop'), 'Shaxsiy test qoralamasi');
      expect(c.completed, isEmpty);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      c.dispose();
    },
  );
  testWidgets(
    'Course gate shows all outlines and videos without claiming payment',
    (tester) async {
      final c = AdmissionController(MemoryRepository(), 'widget');
      await c.load();
      final content = await tester.runAsync(AdmissionContent.load);
      final scores = await tester.runAsync(loadScores);
      await tester.pumpWidget(
        MaterialApp(
          theme: appTheme(),
          home: AdmissionCourse(
            controller: c,
            content: content!,
            scores: scores!,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AdmissionVideoTile), findsNWidgets(2));
      expect(find.text('Bepul tanishtiruv va amaliy savol'), findsOneWidget);
      expect(c.completed, isEmpty);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      c.dispose();
    },
  );
}
