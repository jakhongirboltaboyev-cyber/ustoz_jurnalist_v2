import 'dart:io';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:ustoz_jurnalist/features/admission/page.dart';
import 'package:ustoz_jurnalist/repositories/local_repository.dart';
import 'package:ustoz_jurnalist/core/journey/controller.dart';
import 'package:ustoz_jurnalist/core/journey/scope.dart';
import 'package:ustoz_jurnalist/ui/design.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'Offline native admission course, real lesson practice, essay draft and restart',
    (tester) async {
      final support = await getApplicationSupportDirectory();
      final dir = Directory(
        '${support.path}/admission-native-test-${DateTime.now().microsecondsSinceEpoch}',
      );
      await dir.create(recursive: true);
      final repo = FileRepository(File('${dir.path}/progress.json'));
      final core = JourneyController(
        repository: FileRepository(File('${dir.path}/core.json')),
        actor: 'native-admission-fixture',
      );
      await core.load();
      var id = 0;
      Future<void> shot(String name) async {
        final bytes = await binding.takeScreenshot(name);
        final shots = Directory('${support.path}/admission-native-shots');
        await shots.create(recursive: true);
        await File('${shots.path}/$name.png').writeAsBytes(bytes);
        // ignore: avoid_print
        print('ADMISSION_NATIVE:SCREENSHOT:$name');
      }

      Future<void> mount() async {
        await tester.pumpWidget(
          JourneyScope(
            controller: core,
            child: MaterialApp(
              key: ValueKey(id++),
              theme: appTheme(),
              home: AdmissionHost(repositoryOpener: (_) async => repo),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      Future<void> tapText(String text) async {
        final f = find.text(text).first;
        await tester.ensureVisible(f);
        await tester.pumpAndSettle();
        await tester.tap(f);
        await tester.pumpAndSettle();
      }

      Future<void> fill(String value) async {
        final f = find.byKey(const Key('admission-answer'));
        await tester.ensureVisible(f);
        await tester.enterText(f, value);
        await tester.pumpAndSettle();
      }

      await mount();
      await binding.convertFlutterSurfaceToImage();
      await tester.pumpAndSettle();
      await shot('01-admission-guide');
      expect(find.byType(AdmissionVideoTile), findsNWidgets(2));
      await tapText('Esse: chuqurroq yondashuv');
      await fill(
        'Men jurnalistikaning jamiyatdagi o‘rnini o‘z kuzatuvim bilan izohlayman. Bu faqat avtomatik sinov matni.',
      );
      await tapText('Qoralamani saqlash');
      expect((await repo.read())!['completed'], isEmpty);
      for (final text in [
        'Fikrimni sabab va misol bilan asosladim',
        'Kirish, asosiy fikr va xulosaning izchilligini ko‘rdim',
        'Javobimning mavzuga mosligini tekshirdim',
      ]) {
        final criterion = find.widgetWithText(CheckboxListTile, text);
        await tester.ensureVisible(criterion);
        await tester.pumpAndSettle();
        await tester.tap(criterion);
        await tester.pumpAndSettle();
        expect(tester.widget<CheckboxListTile>(criterion).value, isTrue);
      }
      await shot('02-intro-practice');
      final finishLesson = find.widgetWithText(
        FilledButton,
        'Dars va amaliy savolni yakunlash',
      );
      expect(tester.widget<FilledButton>(finishLesson).onPressed, isNotNull);
      await tapText('Dars va amaliy savolni yakunlash');
      // A settled animation can precede completion of the native file write.
      final completionDeadline = DateTime.now().add(
        const Duration(seconds: 10),
      );
      while (DateTime.now().isBefore(completionDeadline) &&
          !((await repo.read())!['completed'] as List).contains('esse_nima')) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect((await repo.read())!['completed'], contains('esse_nima'));
      await tester.pumpAndSettle();
      await tapText('Amaliy esse yozish ustaxonasi');
      await fill(
        'Mahalliy muammo haqida shaxsiy qoralama. Sinov nusxasi, haqiqiy foydalanuvchi natijasi emas.',
      );
      await tapText('Qoralamani saqlash');
      await shot('03-essay-saved');
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      await mount();
      await tapText('Amaliy esse yozish ustaxonasi');
      expect(
        find.text(
          'Mahalliy muammo haqida shaxsiy qoralama. Sinov nusxasi, haqiqiy foydalanuvchi natijasi emas.',
        ),
        findsOneWidget,
      );
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      await mount();
      await tapText('Savol-javob trenajyori — 40 savol');
      await tapText(
        'Nega aynan jurnalist bo‘lmoqchisiz? Bu tanlov kimning ta’sirida bo‘ldi?',
      );
      await fill('O‘z tajribamdan sabab va misol keltiraman. Sinov javobi.');
      for (final text in [
        'Fikrimni sabab va misol bilan asosladim',
        'Kirish, asosiy fikr va xulosaning izchilligini ko‘rdim',
        'Javobimning mavzuga mosligini tekshirdim',
      ]) {
        await tapText(text);
      }
      await tapText('Mashqni yakunlash');
      await core.flush();
      await shot('04-interview-completed');
      final coreText = jsonEncode(core.toJson());
      expect(coreText, contains('admission_lesson_completed'));
      expect(coreText, contains('essay_draft_saved'));
      expect(coreText, contains('interview_practice_completed'));
      expect(
        coreText,
        isNot(contains('Mahalliy muammo haqida shaxsiy qoralama')),
      );
      expect(coreText, isNot(contains('O‘z tajribamdan sabab')));
      expect(core.completed, contains('admission:esse_nima'));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      core.dispose();
      // ignore: avoid_print
      print(
        'ADMISSION_NATIVE:PASS:local-restart-and-private-content-isolation',
      );
    },
  );
}
