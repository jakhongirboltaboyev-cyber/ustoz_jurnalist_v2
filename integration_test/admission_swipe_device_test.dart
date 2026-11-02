import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:ustoz_jurnalist/features/admission/daily.dart';
import 'package:ustoz_jurnalist/features/admission/daily_feed.dart';
import 'package:ustoz_jurnalist/features/admission/controller.dart';
import 'package:ustoz_jurnalist/features/admission/model.dart';
import 'package:ustoz_jurnalist/features/admission/page.dart';
import 'package:ustoz_jurnalist/repositories/local_repository.dart';
import 'package:ustoz_jurnalist/ui/design.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'Android daily photo, answer, existing course and durable restart',
    (tester) async {
      debugPrint('ADMISSION_SWIPE:begin');
      final dir = (await tester.runAsync(
        () async => Directory(
          '${(await getApplicationSupportDirectory()).path}/swipe-test-${DateTime.now().microsecondsSinceEpoch}',
        ).create(recursive: true),
      ))!;
      debugPrint('ADMISSION_SWIPE:directory_ready');
      final cards = (await tester.runAsync(PeopleCard.load))!;
      debugPrint('ADMISSION_SWIPE:cards_ready');
      final repo = FileRepository(File('${dir.path}/daily.json'));
      final c = DailyPeopleController(repo, 'isolated-device-test', cards);
      await tester.runAsync(c.load);
      debugPrint('ADMISSION_SWIPE:controller_ready');
      final content = (await tester.runAsync(AdmissionContent.load))!;
      final scores = (await tester.runAsync(loadScores))!;
      final progress = AdmissionController(
        FileRepository(File('${dir.path}/course.json')),
        'isolated-course-test',
      );
      await tester.runAsync(progress.load);
      debugPrint('ADMISSION_SWIPE:mount_start');
      await tester.pumpWidget(
        MaterialApp(
          theme: appTheme(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: DailyPeopleFeed(
                controller: c,
                courseDestination: (_) => AdmissionCourse(
                  controller: progress,
                  content: content,
                  scores: scores,
                  initial: 'tracks',
                ),
              ),
            ),
          ),
        ),
      );
      debugPrint('ADMISSION_SWIPE:mount_returned');
      await tester.pumpAndSettle();
      debugPrint('ADMISSION_SWIPE:feed_mounted');
      final p = cards.firstWhere((p) => p.id == c.todayId);
      expect(find.text(p.explanation), findsNothing);
      final button = find.byKey(ValueKey('answer-${p.id}-0'));
      await tester.ensureVisible(button);
      await tester.tap(button);
      for (var i = 0; i < 100 && c.answer(p.id) == null; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump();
      }
      await tester.pumpAndSettle();
      expect(c.answer(p.id), 0);
      debugPrint('ADMISSION_SWIPE:answer_saved');
      final details = find.text('Batafsil ma’lumot');
      await tester.ensureVisible(details);
      await tester.tap(details);
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pumpAndSettle();
      final cta = find.text('Abituriyent jurnalist kursiga o‘tish');
      await tester.ensureVisible(cta);
      await tester.tap(cta);
      for (
        var i = 0;
        i < 30 && find.text('Esse • 3 dars').evaluate().isEmpty;
        i++
      ) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump();
      }
      await tester.pumpAndSettle();
      expect(find.text('Esse • 3 dars'), findsOneWidget);
      await tester.tap(find.text('Esse • 3 dars'));
      await tester.pumpAndSettle();
      expect(find.text(admissionTitles[12]), findsOneWidget);
      debugPrint('ADMISSION_SWIPE:existing_course_opened');
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(() async {
        await progress.saveDraft(
          'essay_01',
          'Qurilmadagi shaxsiy sinov matni.',
          [true, true, true, true],
        );
        await progress.completeLesson('essay_01');
        await progress.saveDraft('suhbat_001', 'Men o‘z fikrimni asoslayman.', [
          true,
          true,
          true,
        ]);
        await progress.completePractice('suhbat_001');
        final restored = DailyPeopleController(
          repo,
          'isolated-device-test',
          cards,
        );
        await restored.load();
        expect(restored.answer(p.id), 0);
        expect(restored.answers.length, 1);
        final course = AdmissionController(
          FileRepository(File('${dir.path}/course.json')),
          'isolated-course-test',
        );
        await course.load();
        expect(course.completed, contains('essay_01'));
        expect(course.draft('suhbat_001'), contains('o‘z fikrimni'));
        expect(
          (course.data['attempts'] as Map).containsKey('suhbat_001'),
          true,
        );
        course.dispose();
        restored.dispose();
      });
      debugPrint('ADMISSION_SWIPE:durable_restart_passed');
      c.dispose();
      progress.dispose();
      // Only this test's isolated directory is removed, never user progress.
      await tester.runAsync(() => dir.delete(recursive: true));
      expect(binding, isNotNull);
    },
  );
}
