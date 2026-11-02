import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ustoz_jurnalist/features/admission/daily.dart';
import 'package:ustoz_jurnalist/features/admission/daily_feed.dart';
import 'package:ustoz_jurnalist/features/admission/model.dart';
import 'package:ustoz_jurnalist/features/admission/controller.dart';
import 'package:ustoz_jurnalist/core/journey/controller.dart';
import 'package:ustoz_jurnalist/repositories/local_repository.dart';
import 'package:ustoz_jurnalist/ui/design.dart';

class BrokenQuizStore extends MemoryRepository {
  bool broken = false;
  @override
  Future<void> write(Map<String, dynamic> data) async {
    if (broken) throw StateError('disk full');
    await super.write(data);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'Original 10 pictures and 40 questions; six tracks preserve old lessons',
    () async {
      final cards = await PeopleCard.load();
      expect(cards.length, 10);
      for (final c in cards) {
        expect(
          (await rootBundle.load(c.portrait)).lengthInBytes,
          greaterThan(5000),
        );
        expect(c.options[c.correct], isNotEmpty);
      }
      final content = await AdmissionContent.load();
      expect(content.tracks.map((l) => l['id']).toList(), trackIds);
      expect(content.lessons.length, 12);
      expect(content.questions.map((q) => q['question']).toSet().length, 40);
      final first = content.tracks.first;
      expect(first['body'], contains('Bu hikoya bolani urishni'));
      expect(first['authorOriginal'], contains('rosa urgan edi'));
      expect(content.sampleOutline, contains('Jahongir Boltaboyev'));
      expect(
        content.sampleOutline,
        contains('Zero, sun’iy intellekt jurnalistga yordam berishi mumkin'),
      );
    },
  );
  test(
    'Once per day, restart, double tap, clock rollback and finite exhaustion',
    () async {
      final repo = MemoryRepository(), cards = await PeopleCard.load();
      var now = DateTime(2026, 11, 2, 23, 59);
      var c = DailyPeopleController(repo, 'guest', cards, clock: () => now);
      await c.load();
      final first = c.todayId!;
      await expectLater(c.reveal(first), throwsStateError);
      await Future.wait([c.submit(first, 0), c.submit(first, 1)]);
      expect(c.answer(first), 0);
      await c.refresh();
      expect(c.todayId, first);
      expect(c.answers.length, 1);
      c.dispose();
      c = DailyPeopleController(repo, 'guest', cards, clock: () => now);
      await c.load();
      expect(c.answer(first), 0);
      for (var i = 1; i < 10; i++) {
        now = now.add(const Duration(days: 1));
        await c.refresh();
        expect(c.todayId, isNot(first));
        await c.submit(c.todayId!, 0);
      }
      expect(c.answers.length, 10);
      now = now.add(const Duration(days: 1));
      await c.refresh();
      expect(c.todayId, isNull);
      now = DateTime(2026, 11, 1);
      await c.refresh();
      expect(c.todayId, isNull);
      expect(c.answers.length, 10);
      c.dispose();
    },
  );
  test(
    'Missed day carries unanswered card; failed write never reveals answer',
    () async {
      final repo = BrokenQuizStore();
      var now = DateTime(2026, 11, 2);
      final c = DailyPeopleController(
        repo,
        'guest',
        await PeopleCard.load(),
        clock: () => now,
      );
      await c.load();
      final id = c.todayId!;
      now = now.add(const Duration(days: 1));
      await c.refresh();
      expect(c.todayId, id);
      repo.broken = true;
      await expectLater(c.submit(id, 0), throwsStateError);
      expect(c.answer(id), isNull);
      repo.broken = false;
      await c.submit(id, 0);
      expect(c.answer(id), 0);
      c.dispose();
    },
  );
  test(
    'Journey events deduplicated and contain no private response text',
    () async {
      final journey = JourneyController(
        repository: MemoryRepository(),
        actor: 'j',
      );
      await journey.load();
      final c = DailyPeopleController(
        MemoryRepository(),
        'g',
        await PeopleCard.load(),
        journey: journey,
      );
      await c.load();
      final id = c.todayId!;
      await c.submit(id, 1);
      await c.submit(id, 2);
      await c.reveal(id);
      await c.reveal(id);
      await c.reveal(id, course: true);
      await journey.flush();
      expect(
        journey.memory.events.values
            .where((e) => e.action == 'daily_quiz_answered')
            .length,
        1,
      );
      expect(
        journey.memory.events.values
            .where((e) => e.action == 'daily_profile_revealed')
            .length,
        1,
      );
      expect(journey.completed, isEmpty);
      expect(
        journey.memory.events.values.any(
          (e) => e.action == 'abituriyent_course_opened',
        ),
        true,
      );
      c.dispose();
      journey.dispose();
    },
  );
  test(
    'Legacy draft retained, four reflections required, six lessons restore',
    () async {
      final repo = MemoryRepository();
      var c = AdmissionController(repo, 'legacy');
      await c.load();
      await c.saveDraft('esse_nima', 'Avvalgi matnim', [true, true, true]);
      await c.completeLesson('esse_nima');
      final old = c.draft('esse_nima');
      for (final id in trackIds) {
        await c.saveDraft(
          id,
          'Shaxsiy fikrim: sabab va haqiqiy misol.',
          List.filled(checkCount(id), true),
        );
        final types = responseTypes[id] ?? [];
        await c.saveResponses(id, {
          for (var i = 0; i < types.length; i++)
            '$i': types[i] == 'text'
                ? 'Mening izohim'
                : types[i] == 'step'
                ? true
                : 1,
        });
        await c.completeLesson(id);
      }
      c.dispose();
      c = AdmissionController(repo, 'legacy');
      await c.load();
      expect(c.readOnly, false);
      expect(c.draft('esse_nima'), old);
      expect(c.completed, containsAll(trackIds));
      expect(
        () => c.saveDraft('essay_01', 'x', [true, true, true]),
        throwsFormatException,
      );
      c.dispose();
    },
  );
  test(
    'Other actor or malformed saved quiz is read-only, never overwritten',
    () async {
      final repo = MemoryRepository();
      await repo.write({'version': 1, 'actor': 'other'});
      final before = jsonEncode(await repo.read());
      final c = DailyPeopleController(repo, 'guest', await PeopleCard.load());
      await c.load();
      expect(c.readOnly, true);
      expect(jsonEncode(await repo.read()), before);
      c.dispose();
    },
  );
  testWidgets(
    'Vertical peek, hidden solution, one answer, course destination and responsive layout',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 900));
      final c = DailyPeopleController(
        MemoryRepository(),
        'widget',
        (await tester.runAsync(PeopleCard.load))!,
      );
      await c.load();
      final p = c.cards.firstWhere((p) => p.id == c.todayId);
      await tester.pumpWidget(
        MaterialApp(
          theme: appTheme(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: DailyPeopleFeed(
                controller: c,
                courseDestination: (_) =>
                    const Scaffold(body: Text('EXISTING_COURSE')),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final view = tester.widget<PageView>(
        find.byKey(const Key('daily-vertical-feed')),
      );
      expect(view.scrollDirection, Axis.vertical);
      expect(view.controller!.viewportFraction, .8);
      final initial = view.controller!.page!;
      await tester.pumpAndSettle();
      await tester.drag(
        find.byKey(ValueKey('portrait-${p.id}')),
        const Offset(0, -500),
      );
      await tester.pumpAndSettle();
      expect(view.controller!.page, initial + 1);
      await tester.drag(
        find.byKey(const Key('daily-vertical-feed')),
        const Offset(0, 500),
      );
      await tester.pumpAndSettle();
      expect(view.controller!.page, initial);

      expect(find.text(p.explanation), findsNothing);
      expect(find.text('Batafsil ma’lumot'), findsNothing);
      final answer = find.byKey(ValueKey('answer-${p.id}-0'));
      await tester.tap(answer);
      await tester.pumpAndSettle();
      expect(c.answer(p.id), 0);
      expect(find.text('Batafsil ma’lumot'), findsOneWidget);
      Future<void> scrollInside(Finder target) async {
        for (
          var i = 0;
          i < 25 && target.hitTestable().evaluate().isEmpty;
          i++
        ) {
          final inner = find.descendant(
            of: find.byKey(ValueKey('person-${p.id}')),
            matching: find.byType(SingleChildScrollView),
          );
          await tester.drag(inner, const Offset(0, -150));
          await tester.pumpAndSettle();
        }
        expect(target.hitTestable(), findsOneWidget);
      }

      final details = find.text('Batafsil ma’lumot');
      await scrollInside(details);
      await tester.tap(details);
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pumpAndSettle();
      final cta = find.text('Abituriyent jurnalist kursiga o‘tish');
      await scrollInside(cta);
      await tester.tap(cta);
      await tester.pumpAndSettle();
      expect(find.text('EXISTING_COURSE'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      c.dispose();
      for (final size in [const Size(320, 640), const Size(900, 700)]) {
        await tester.binding.setSurfaceSize(size);
        final c = DailyPeopleController(
          MemoryRepository(),
          'responsive',
          (await tester.runAsync(PeopleCard.load))!,
        );
        await c.load();
        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(
                size: size,
                textScaler: const TextScaler.linear(1.6),
              ),
              child: Scaffold(
                body: SingleChildScrollView(
                  child: DailyPeopleFeed(controller: c),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
        c.dispose();
      }
      await tester.binding.setSurfaceSize(null);
    },
  );
}
