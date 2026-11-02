import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ustoz_jurnalist/features/admission/controller.dart';
import 'package:ustoz_jurnalist/features/admission/model.dart';
import 'package:ustoz_jurnalist/features/admission/page.dart';
import 'package:ustoz_jurnalist/repositories/local_repository.dart';
import 'package:ustoz_jurnalist/ui/design.dart';
import 'package:ustoz_jurnalist/pages/courses.dart';
import 'package:ustoz_jurnalist/data/catalog.dart';

void main() {
  testWidgets('New first lesson requires saved text and all four reflections', (
    tester,
  ) async {
    final content = (await tester.runAsync(AdmissionContent.load))!;
    final scores = (await tester.runAsync(loadScores))!;
    final c = AdmissionController(MemoryRepository(), 'track-widget');
    await c.load();
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme(),
        home: AdmissionCourse(
          controller: c,
          content: content,
          scores: scores,
          initial: 'essay_01',
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(c.completed, isEmpty);
    expect(find.byType(CheckboxListTile), findsNWidgets(4));
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(
              FilledButton,
              'Dars va amaliy savolni yakunlash',
            ),
          )
          .onPressed,
      isNull,
    );
    final input = find.byKey(const Key('admission-answer'));
    await tester.ensureVisible(input);
    await tester.pumpAndSettle();
    await tester.enterText(
      input,
      'Mening xotiram va bugungi xulosam. Men fikrimni o‘z tajribam bilan asoslayman.',
    );
    for (var i = 0; i < 4; i++) {
      final f = find.byType(CheckboxListTile).at(i);
      await tester.ensureVisible(f);
      await tester.pumpAndSettle();
      await tester.tap(f);
      await tester.pump();
    }
    final finish = find.text('Dars va amaliy savolni yakunlash');
    await tester.ensureVisible(finish);
    await tester.pumpAndSettle();
    await tester.tap(finish);
    await tester.pumpAndSettle();
    expect(c.completed, contains('essay_01'));
    expect(c.unlocked, true);
    await tester.pumpWidget(const SizedBox.shrink());
    c.dispose();
  });
  testWidgets(
    'Existing Courses applicant tile opens existing Esse/Suhbat paths',
    (tester) async {
      final state = DemoState();
      await tester.pumpWidget(
        MaterialApp(
          theme: appTheme(),
          home: CoursesPage(state: state),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Abituriyent — Esse va suhbat'), findsNothing);
      final course = find.text('Abituriyent jurnalist');
      await tester.ensureVisible(course);
      await tester.pumpAndSettle();
      await tester.tap(course);
      await tester.pumpAndSettle();
      expect(find.text('Darslar'), findsOneWidget);
      expect(
        tester.widget<CoursePage>(find.byType(CoursePage)).course.id,
        'course-applicant',
      );
      await tester.ensureVisible(find.text('Esse'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Esse'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump();
      expect(find.byType(AdmissionHost), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      state.dispose();
    },
  );
}
