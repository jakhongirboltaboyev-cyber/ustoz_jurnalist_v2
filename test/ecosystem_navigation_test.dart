import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ustoz_jurnalist/main.dart';
import 'package:ustoz_jurnalist/data/catalog.dart';
import 'package:ustoz_jurnalist/domain/ecosystem.dart';
import 'package:ustoz_jurnalist/features/learning.dart';
import 'package:ustoz_jurnalist/features/cv_editor.dart';
import 'package:ustoz_jurnalist/features/cv_pdf.dart';
import 'package:ustoz_jurnalist/features/ranking.dart';
import 'package:ustoz_jurnalist/features/lego.dart';
import 'package:ustoz_jurnalist/features/language_reference.dart';
import 'package:ustoz_jurnalist/ui/design.dart';

void main() {
  testWidgets(
    'Original brand, vertical feed and preserved Fake News/CV routes',
    (tester) async {
      await tester.pumpWidget(const UstozApp());
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Yana bir qadam.'), findsWidgets);
      expect(
        find.text(
          'Jurnalistikaga kirish uchun qaysi fanlardan tayyorlanish kerak?',
        ),
        findsNothing,
      );
      expect(find.text('Ijodiy imtihonga tayyorlanish'), findsNothing);
      expect(find.text('Ijodiy imtihon — 93 ball'), findsNothing);
      expect(find.text('Chet tili — 63 ball'), findsNothing);
      expect(find.text('Majburiy fanlar — 33 ball'), findsNothing);
      expect(find.text('Jami — 189 ball'), findsNothing);

      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Image &&
              w.image is AssetImage &&
              (w.image as AssetImage).assetName == 'assets/brand/logo.png',
        ),
        findsOneWidget,
      );
      await tester.ensureVisible(find.text('Fake News'));
      await tester.tap(find.text('Fake News'));
      await tester.pumpAndSettle();
      expect(find.text('Troll oramizda!'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.drag(
        find.byType(SingleChildScrollView).first,
        const Offset(0, 600),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const ValueKey('home-cv')));
      await tester.tap(find.byKey(const ValueKey('home-cv')));
      await tester.pumpAndSettle();
      expect(find.text('Professional hikoyangiz'), findsOneWidget);
    },
  );
  testWidgets('Daily test result recommends free lesson and permits retest', (
    tester,
  ) async {
    final state = DemoState();
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme(),
        home: DailyTestPage(state: state),
      ),
    );
    for (var i = 0; i < 5; i++) {
      await tester.ensureVisible(find.text(dailyQuestions[i].options[0]));
      await tester.tap(find.text(dailyQuestions[i].options[0]));
      await tester.pump();
      final next = find.text(i == 4 ? 'Natijani ko‘rish' : 'Keyingi savol');
      await tester.ensureVisible(next);
      await tester.tap(next);
      await tester.pumpAndSettle();
    }
    expect(state.attempts.single.correct, 1);
    expect(find.text('1 / 5'), findsOneWidget);
    await tester.ensureVisible(find.text('Mos bepul darsni ochish').first);
    await tester.tap(find.text('Mos bepul darsni ochish').first);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Darsni yakunlash'));
    await tester.tap(find.text('Darsni yakunlash'));
    await tester.pumpAndSettle();
    expect(state.completed, contains('lesson-facts'));
    await tester.ensureVisible(find.text('Qayta sinov'));
    await tester.tap(find.text('Qayta sinov'));
    await tester.pumpAndSettle();
    expect(find.text('Qayta sinov'), findsOneWidget);
  });
  testWidgets('LEGO appears on own profile only', (tester) async {
    await tester.pumpWidget(const UstozApp());
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    expect(find.byType(PersonalLego), findsNothing);
    await tester.tap(find.byType(NavigationDestination).last);
    await tester.pumpAndSettle();
    expect(find.byType(PersonalLego), findsOneWidget);
    await tester.pumpWidget(
      MaterialApp(home: PublicAccountPage(profile: demoRanking.first)),
    );
    await tester.pumpAndSettle();
    expect(find.byType(PersonalLego), findsNothing);
    expect(find.text('Ism-familiya'), findsNothing);
  });
  testWidgets('CV template switching retains form data', (tester) async {
    final state = DemoState();
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme(),
        home: CvPage(state: state),
      ),
    );
    await tester.enterText(find.byType(TextFormField).first, 'Aziza Test');
    for (var i = 0; i < 2; i++) {
      await tester.ensureVisible(find.text('Keyingi qadam'));
      await tester.tap(find.text('Keyingi qadam'));
      await tester.pumpAndSettle();
    }
    await tester.ensureVisible(find.text(cvTemplateNames[8]));
    await tester.tap(find.text(cvTemplateNames[8]));
    await tester.pumpAndSettle();
    expect(state.cv.template, 8);
    expect(state.cv.fullName, 'Aziza Test');
  });
  test(
    'Language reference preserves unknown foreign names and punctuation',
    () {
      final r = LanguageReference(
        {'kitob'},
        [
          {'old_latin': 'shahar', 'cyrillic': 'шаҳар'},
        ],
      );
      expect(
        r.convert('SHAHAR, 2026! Chrome', toCyrillic: true).text,
        'ШАҲАР, 2026! Chrome',
      );
      expect(r.convert('shaҳar', toCyrillic: true).text, 'shaҳar');
      expect(r.unknown('kitob yangi'), ['yangi']);
    },
  );
}
