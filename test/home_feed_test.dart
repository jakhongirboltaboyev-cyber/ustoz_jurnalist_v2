import 'dart:convert';

import 'package:ustoz_jurnalist/features/home_feed/storage_base.dart';
import 'package:ustoz_jurnalist/repositories/local_repository_native.dart'
    show FileRepository;

import 'dart:io';

import 'package:flutter/services.dart';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ustoz_jurnalist/features/home_feed/catalog.dart';
import 'package:ustoz_jurnalist/features/home_feed/controller.dart';
import 'package:ustoz_jurnalist/repositories/local_repository_base.dart';
import 'package:ustoz_jurnalist/features/admission/daily.dart';
import 'package:ustoz_jurnalist/features/admission/model.dart';

class RegistryFixture extends CachingAssetBundle {
  final Map<String, String> files;
  RegistryFixture(this.files);
  @override
  Future<ByteData> load(String key) async {
    if (!files.containsKey(key)) {
      throw const FormatException('Missing fixture source');
    }
    return ByteData.sublistView(Uint8List.fromList(utf8.encode(files[key]!)));
  }
}

class FailingFeedStore extends MemoryRepository {
  bool fail = false;
  @override
  Future<void> write(Map<String, dynamic> d) async {
    if (fail) throw StateError('full');
    await super.write(d);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Removing the obsolete home wrapper preserves the entire existing admission course', () {
    final page = File('lib/features/admission/page.dart').readAsStringSync();
    // Source changed legitimately for account-scoped module sync. Preserve the
    // actual authored content through asset checksums, not a whole-widget hash.
    expect(page.contains('class AdmissionHost'), isTrue);
    expect(page.contains('SyncedModuleRepository'), isTrue);
    expect(File('assets/admission/lessons.json').existsSync(), isTrue);
    expect(
      File('assets/admission/swipe/04_suhbat/suhbat_40_savol.json')
          .existsSync(),
      isTrue,
    );
    expect(page.contains('class AdmissionHomeCard'), isFalse);
    expect(page.contains('loadCardScores'), isFalse);
    expect(
      File('assets/admission/bosh_sahifa_kartasi.json').existsSync(),
      isFalse,
    );
  });
  test('Registry discovery really loads new source; drafts/missing sources and invalid quizzes excluded', () async {
    const source = 'assets/home_feed/new-lesson.json';
    const noQuiz = 'assets/home_feed/without-quiz.json';
    final bundle = RegistryFixture({
      'assets/home_feed/published_lessons.json': jsonEncode({
        'schemaVersion': 1,
        'items': [
          {
            'id': 'new-live',
            'asset': source,
            'active': true,
            'published': true,
          },
          {'id': 'without', 'asset': noQuiz, 'active': true, 'published': true},
          {
            'id': 'draft',
            'asset': 'assets/home_feed/draft.json',
            'active': true,
            'published': false,
          },
          {
            'id': 'missing',
            'asset': 'assets/home_feed/missing.json',
            'active': true,
            'published': true,
          },
        ],
      }),
      source: jsonEncode({
        'id': 'new-live',
        'title': 'Test-only published fixture',
        'body': 'Test-only source body.',
        'questions': [
          {
            'id': 'q1',
            'type': 'single_choice',
            'question': 'Actual fixture source question',
            'options': ['A', 'B'],
            'correct_index': 1,
          },
          {
            'id': 'broken',
            'type': 'single_choice',
            'question': 'Missing key',
            'options': ['A', 'B'],
          },
          {
            'id': 'q1',
            'type': 'single_choice',
            'question': 'Duplicate',
            'options': ['A', 'B'],
            'correct_index': 0,
          },
        ],
      }),
      noQuiz: jsonEncode({
        'id': 'without',
        'title': 'Test-only no quiz fixture',
        'body': 'Test source.',
      }),
    });
    final discovered = await HomeFeedCatalog.discoverPublished(bundle);
    expect(discovered.map((l) => l.id), ['new-live', 'without']);
    expect(discovered.first.body, 'Test-only source body.');
    expect(
      discovered.first.verifiedQuestions.single.sourceRef,
      '$source#questions/0',
    );
    final c = HomeFeedCatalog(discovered);
    expect(
      c.entries.map((e) => e.id),
      containsAll(['lesson:new-live', 'quiz:new-live', 'lesson:without']),
    );
    expect(c.entries.where((e) => e.id == 'quiz:without'), isEmpty);
  });
  test('Real file persistence uses schemaVersion; legacy raw snapshot is read only', () async {
    final dir = await Directory.systemTemp.createTemp(
      'home-feed-real-storage-',
    );
    try {
      final people = await FeedPerson.load(), now = DateTime(2026, 11, 4);
      final legacyFile = File('${dir.path}/legacy.json');
      await legacyFile.writeAsString(
        jsonEncode({
          'version': 1,
          'actor': 'disk',
          'answers': {
            people.first.id: {'choice': 1, 'at': now.toIso8601String()},
          },
          'assignments': {'2026-11-04': people.first.id},
          'revealed': [people.first.id],
          'courseOpened': [],
        }),
      );
      final before = await legacyFile.readAsBytes();
      final legacy = LegacyFeedReader(() => legacyFile.readAsString());
      final file = File('${dir.path}/new/progress.json');
      final c = HomeFeedController(
        FileRepository(file),
        'disk',
        people,
        legacy: legacy,
        clock: () => now,
      );
      await c.load();
      expect(c.readOnly, isFalse);
      expect(c.answer(people.first.id), 1);
      c.dispose();
      final saved = await FileRepository(file).read();
      expect(saved!['schemaVersion'], 1);
      final restored = HomeFeedController(
        FileRepository(file),
        'disk',
        people,
        clock: () => now,
      );
      await restored.load();
      expect(restored.readOnly, isFalse);
      expect(restored.answer(people.first.id), 1);
      restored.dispose();
      expect(await legacyFile.readAsBytes(), before);
      await expectLater(legacy.write({}), throwsUnsupportedError);
    } finally {
      await dir.delete(recursive: true);
    }
  });
  test('Original supplied content assets remain byte-identical after authorized release edits', () {
    final baseline = jsonDecode(
      File('docs/home_feed/protected-course.sha256.json').readAsStringSync(),
    ) as Map;
    expect(baseline.length, greaterThan(40));
    for (final e in baseline.entries.where(
      (e) => (e.key as String).startsWith('assets/'),
    )) {
      expect(
        sha256.convert(File(e.key as String).readAsBytesSync()).toString(),
        e.value,
        reason: e.key as String,
      );
    }
  });
  test(
    'All original portraits reused; no synthetic duplicate people',
    () async {
      final people = await FeedPerson.load(), old = await PeopleCard.load();
      expect(people.length, 10);
      for (final p in people) {
        final legacy = old.singleWhere((l) => l.id == p.id);
        expect(p.portrait, legacy.portrait);
        expect(p.question, legacy.question);
        expect(p.options, legacy.options);
        expect(p.correct, legacy.correct);
      }
    },
  );
  test('Published real lesson adapters resolve daily sources and forty OPEN prompts', () async {
    final c = await HomeFeedCatalog.load();
    expect(c.dailyBankVerified, isTrue);
    final prompts = c.lessons.singleWhere((l) => l.id == 'suhbat_bank');
    expect(prompts.verifiedQuestions.length, 40);
    expect(
      prompts.verifiedQuestions.every(
        (q) =>
            q.type == 'open_response' && q.options.isEmpty && q.correct == null,
      ),
      isTrue,
    );
    expect(c.entries.where((e) => e.id == 'quiz:suhbat_bank'), isEmpty);
    expect(c.entries.map((e) => e.id).toSet().length, c.entries.length);
    expect(c.entries.where((e) => e.type == 'journalist_of_day').length, 1);
    expect(c.lessons.where((l) => trackIds.contains(l.id)).length, 6);
    // Existing stylistic preference must not become a right/wrong quiz.
    expect(c.entries.where((e) => e.id == 'quiz:essay_03'), isEmpty);
  });
  test('New published lesson auto entry; quiz only with valid source, type and answer', () {
    const source = 'assets/new_published_lesson.json';
    FeedLesson lesson(
      String id, {
      bool active = true,
      bool published = true,
      List<FeedQuestion> qs = const [],
    }) => FeedLesson(
      id: id,
      title: id,
      sourceRef: source,
      destination: 'admission',
      active: active,
      published: published,
      questions: qs,
    );
    const valid = FeedQuestion(
      questionId: 'q1',
      lessonId: 'new',
      sourceRef: '$source#quiz/0',
      type: 'single_choice',
      question: 'Source question',
      options: ['A', 'B'],
      correct: 0,
    );
    final c = HomeFeedCatalog([
      lesson('new', qs: [valid]),
      lesson('without'),
      lesson('draft', published: false),
      lesson('inactive', active: false),
      lesson('new'),
    ]);
    expect(
      c.entries.map((e) => e.id),
      containsAll(['lesson:new', 'quiz:new', 'lesson:without']),
    );
    expect(
      c.entries.where(
        (e) =>
            e.id == 'quiz:without' ||
            e.id == 'lesson:draft' ||
            e.id == 'lesson:inactive',
      ),
      isEmpty,
    );
    expect(c.entries.where((e) => e.id == 'lesson:new').length, 1);
    for (final q in [
      const FeedQuestion(
        questionId: 'x',
        lessonId: 'new',
        sourceRef: '',
        type: 'single_choice',
        question: 'Q',
        options: ['a', 'b'],
        correct: 0,
      ),
      const FeedQuestion(
        questionId: 'x',
        lessonId: 'other',
        sourceRef: '$source#q',
        type: 'single_choice',
        question: 'Q',
        options: ['a', 'b'],
        correct: 0,
      ),
      const FeedQuestion(
        questionId: 'x',
        lessonId: 'new',
        sourceRef: '$source#q',
        type: 'open_response',
        question: 'Q',
        options: ['a', 'b'],
        correct: 0,
      ),
      const FeedQuestion(
        questionId: 'x',
        lessonId: 'new',
        sourceRef: '$source#q',
        type: 'single_choice',
        question: 'Q',
        options: ['a', 'b'],
        correct: 9,
      ),
    ]) {
      expect(
        HomeFeedCatalog([
          lesson('new', qs: [q]),
        ]).entries.where((e) => e.type == 'lesson_quiz'),
        isEmpty,
      );
    }
  });
  test('Legacy committed answers, assignments and unrelated fields preserved; source never written', () async {
    final people = await FeedPerson.load(),
        repo = MemoryRepository(),
        legacy = MemoryRepository();
    final now = DateTime(2026, 11, 4, 23, 59);
    final snapshot = {
      'version': 1,
      'actor': 'test',
      'answers': {
        people.first.id: {'choice': 2, 'at': now.toIso8601String()},
      },
      'assignments': {'2026-11-04': people.first.id},
      'revealed': [people.first.id],
      'courseOpened': [people.first.id],
      'futureField': {'v': 1},
    };
    await legacy.write(snapshot);
    final c = HomeFeedController(
      repo,
      'test',
      people,
      legacy: legacy,
      clock: () => now,
    );
    await c.load();
    expect(c.today!.id, people.first.id);
    expect(c.answer(people.first.id), 2);
    await c.submit(people.first.id, 0);
    expect(c.answer(people.first.id), 2);
    expect(await legacy.read(), snapshot);
    expect((await repo.read())!['futureField'], {'v': 1});
    c.dispose();
    final restart = HomeFeedController(repo, 'test', people, clock: () => now);
    await restart.load();
    expect(restart.answer(people.first.id), 2);
    restart.dispose();
  });
  test('Calendar midnight, repeated refresh, skipped days, clock/TZ rollback keep one stable card', () async {
    final people = await FeedPerson.load(), repo = MemoryRepository();
    var now = DateTime(2026, 11, 4, 23, 59, 59);
    final c = HomeFeedController(repo, 'clock', people, clock: () => now);
    await c.load();
    final first = c.today!.id;
    await c.refresh();
    expect(c.today!.id, first);
    now = DateTime(2026, 11, 5);
    await c.refresh();
    final second = c.today!.id;
    expect(second, isNot(first));
    now = DateTime(2026, 11, 4, 23);
    await c.refresh();
    expect(c.day, '2026-11-05');
    expect(c.today!.id, second);
    now = DateTime(2026, 12, 1);
    await c.refresh();
    expect(c.assignments.length, 3);
    c.dispose();
  });
  test('Ten days exhaust safely; eleventh registry row works before cycle without resetting answers', () async {
    var now = DateTime(2026, 11, 1);
    final people = await FeedPerson.load(), repo = MemoryRepository();
    final c = HomeFeedController(repo, 'eleven', people, clock: () => now);
    await c.load();
    final seen = <String>{};
    for (var i = 0; i < 10; i++) {
      now = DateTime(2026, 11, i + 1);
      await c.refresh();
      seen.add(c.today!.id);
      await c.submit(c.today!.id, c.today!.correct);
    }
    expect(seen.length, 10);
    c.dispose();
    // Test-only registry fixture, never shipped as an invented journalist.
    final eleven = FeedPerson.fromJson({
      'id': 'fixture_11',
      'name': 'Test-only extension',
      'portrait': people.first.portrait,
      'question': 'Fixture',
      'options': ['one', 'two'],
      'correct_index': 0,
      'answer_explanation': 'Fixture',
    });
    now = DateTime(2026, 11, 11);
    final extended = HomeFeedController(repo, 'eleven', [
      ...people,
      eleven,
    ], clock: () => now);
    await extended.load();
    expect(extended.today!.id, 'fixture_11');
    expect(extended.answers.length, 10);
    await extended.submit('fixture_11', 0);
    now = DateTime(2026, 11, 12);
    await extended.refresh();
    expect(extended.today, isNotNull);
    expect(extended.answers.length, 11);
    extended.dispose();
  });
  test(
    'Duplicate taps serialize; failed write rolls back and can retry',
    () async {
      final repo = FailingFeedStore(), people = await FeedPerson.load();
      final c = HomeFeedController(repo, 'failure', people);
      await c.load();
      final id = c.today!.id;
      repo.fail = true;
      await expectLater(c.submit(id, 0), throwsStateError);
      expect(c.answer(id), isNull);
      repo.fail = false;
      await Future.wait([c.submit(id, 1), c.submit(id, 0)]);
      expect(c.answer(id), 1);
      expect(c.answers.length, 1);
      c.dispose();
    },
  );
  test('Corrupt or wrong-account state never overwritten', () async {
    final repo = MemoryRepository();
    await repo.write({'version': 9, 'secret': 'retain'});
    final before = await repo.read();
    final c = HomeFeedController(repo, 'actor', await FeedPerson.load());
    await c.load();
    expect(c.readOnly, isTrue);
    expect(await repo.read(), before);
    c.dispose();
  });
}
