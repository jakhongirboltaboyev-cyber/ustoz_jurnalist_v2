import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:crypto/crypto.dart';

import 'dart:convert';

import 'package:ustoz_jurnalist/main.dart';
import 'package:ustoz_jurnalist/ui/design.dart';
import 'package:ustoz_jurnalist/data/catalog.dart';
import 'package:ustoz_jurnalist/domain/ecosystem.dart';
import 'package:ustoz_jurnalist/features/core_step.dart';
import 'package:ustoz_jurnalist/features/learning.dart';
import 'package:ustoz_jurnalist/features/notiqlik/lesson.dart';
import 'package:ustoz_jurnalist/features/notiqlik/storage.dart';
import 'package:ustoz_jurnalist/features/notiqlik/model.dart' show privateScope;
import 'package:ustoz_jurnalist/pages/tools.dart';
import 'package:ustoz_jurnalist/core/journey/controller.dart';
import 'package:ustoz_jurnalist/core/journey/repository.dart';
import 'package:ustoz_jurnalist/core/journey/scope.dart';

void stage(String name) {
  // ignore: avoid_print
  print('JOURNEY_DEVICE:$name');
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized()
    ..framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  testWidgets(
    'Real offline daily task, lesson, Notiqlik resume, tools and restart without Account/CV',
    (tester) async {
      final scope = sha256
          .convert(utf8.encode('journey-native-core-test'))
          .toString();
      final repository = await openActivityRepository(scope);
      final state = DemoState()
        ..user = User(id: 'journey-native-test-user')
        ..journeyManaged = true
        ..readOnly = true;
      await purgeActivityHistory(scope, {
        'schemaVersion': 1,
        'journeyVersion': 2,
        'actor': 'native-offline',
        'memory': <String, dynamic>{
          'coreVersion': 1,
          'sequence': 0,
          'migrated': true,
          'clearedAt': null,
          'preferences': {'enabled': true, 'maxMinutes': 10},
          'currentDecisionId': null,
          'events': [],
          'decisions': [],
          'feedback': [],
        },
        'completed': [],
        'hidden': [],
        'interests': [],
        'links': {},
        'requested': null,
      });
      await eraseNotiqlik(privateScope('guest:journey-native-test-user'));
      var core = JourneyController(
        repository: repository,
        actor: 'native-offline',
        purge: (data) => purgeActivityHistory(scope, data),
      );
      await core.load();
      state.journeyObserver = core.legacy;
      Widget app() => MaterialApp(
        key: ValueKey(core),
        theme: appTheme(),
        builder: (context, child) =>
            JourneyScope(controller: core, child: child!),
        home: AppShell(state: state),
      );
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      await binding.convertFlutterSurfaceToImage();
      await tester.pumpAndSettle();
      final screenshots = Directory(
        '${(await getApplicationDocumentsDirectory()).path}/journey-smoke-screenshots',
      );
      await screenshots.create(recursive: true);
      Future<void> shot(String name) async {
        await tester.pump(const Duration(seconds: 1));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(seconds: 1)),
        );
        await tester.pump();
        final data = await binding.takeScreenshot(name);
        await File('${screenshots.path}/$name.png')
            .writeAsBytes(data, flush: true);
        stage('SCREENSHOT:$name');
      }

      Future<void> waitFor(bool Function() condition) async {
        for (var i = 0; i < 240 && !condition(); i++) {
          await tester.pump(const Duration(milliseconds: 250));
        }
        expect(condition(), true);
      }

      Future<void> tapText(String text) async {
        final f = find.text(text).last;
        await tester.ensureVisible(f);
        await tester.pumpAndSettle();
        await tester.tap(f);
        await tester.pumpAndSettle();
      }

      Future<void> homeCard() async {
        await tester.ensureVisible(find.byType(TodayStep));
        await tester.pumpAndSettle();
      }

      await homeCard();
      await shot('01-daily-guest');
      expect(core.current, isNotNull);
      expect(state.readOnly, true);
      stage('ACCOUNT_CV_UNAVAILABLE_CORE_OK');
      await tapText(
        core.catalog.firstWhere((x) => x.id == core.current!.contentId).title,
      );
      await waitFor(() => find.byType(DailyTestPage).evaluate().isNotEmpty);
      for (var i = 0; i < 5; i++) {
        final q = dailyQuestions[i];
        final answer = q.topicId == 'source'
            ? (q.correct + 1) % q.options.length
            : q.correct;
        await tapText(q.options[answer]);
        await tapText(i == 4 ? 'Natijani ko‘rish' : 'Keyingi savol');
      }
      await core.flush();
      await tester.pageBack();
      await tester.pumpAndSettle();
      await homeCard();
      expect(core.done, true);
      expect(core.candidates.first.content.id, 'lesson-source');
      await shot('02-quiz-to-lesson');
      stage('REAL_QUIZ_RECOMMENDATION_OK');
      await tapText('Bugungi qadam bajarildi');
      await waitFor(() => find.byType(MiniLessonPage).evaluate().isNotEmpty);
      // CV is deliberately read-only; use a separate healthy learning state only for the
      // existing lesson's domain storage. The independent core remains the same.
      state.readOnly = false;
      await tapText('Darsni yakunlash');
      await core.flush();
      expect(core.done, true);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await homeCard();
      await shot('03-daily-completed');
      state.readOnly = true;
      await core.choose('notiqlik:1');
      await tester.pumpAndSettle();
      await homeCard();
      await tapText('Notiqlik: Nutq mashqlari');
      await waitFor(() => find.byType(NotiqlikLesson).evaluate().isNotEmpty);
      await tapText('Bajardim');
      await core.flush();
      expect(core.completed.contains('notiqlik:1'), false);
      await tester.pageBack();
      await tester.pumpAndSettle();
      final saved = (await repository.read())!;
      expect((saved['memory']['events'] as List).length, greaterThan(2));
      final old = core;
      core = JourneyController(
        repository: repository,
        actor: 'native-offline',
        purge: (data) => purgeActivityHistory(scope, data),
      );
      await core.load();
      state.journeyObserver = core.legacy;
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      old.dispose();
      await homeCard();
      await shot('04-restarted');
      expect(core.current!.contentId, 'notiqlik:1');
      stage('PERSISTED_DAILY_AND_GUEST_RESTART_OK');
      await tapText('Notiqlik: Nutq mashqlari');
      await waitFor(() => find.byType(NotiqlikLesson).evaluate().isNotEmpty);
      expect(find.textContaining('2/5'), findsWidgets);
      await shot('05-notiqlik-resume');
      await tester.pageBack();
      await tester.pumpAndSettle();
      await core.dismiss();
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const ValueKey('home-workshop')));
      await tester.tap(find.byKey(const ValueKey('home-workshop')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('workshop-analysis')));
      await tester.pumpAndSettle();
      expect(find.byType(AnalysisPage), findsOneWidget);
      final checkSpelling = find.widgetWithText(
        FilledButton,
        'Imlo tekshirish',
      );
      await waitFor(
        () =>
            checkSpelling.evaluate().isNotEmpty &&
            tester.widget<FilledButton>(checkSpelling).onPressed != null,
      );
      await tester.enterText(find.byType(TextField), 'sаlom');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await tapText('Imlo tekshirish');
      await waitFor(
        () => core.memory.events.values.any((e) => e.action == 'text_analyzed'),
      );
      await core.flush();
      await tester.pageBack();
      await tester.pumpAndSettle();
      await homeCard();
      expect(core.current!.contentId, 'service-script');
      await shot('06-analysis-to-script');
      stage('ANALYSIS_CAUSES_REAL_NEXT_STEP_OK');
      await tapText('O‘girish');
      await waitFor(() => find.byType(TranslationPage).evaluate().isNotEmpty);
      await tester.enterText(find.byType(TextField), 'Салом');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await tapText('Yozuvni o‘girish');
      await waitFor(
        () => core.memory.events.values.any(
          (e) => e.action == 'text_transliterated',
        ),
      );
      await core.flush();
      final dump = jsonEncode(await repository.read());
      expect(dump, isNot(contains('sаlom')));
      expect(dump, isNot(contains('Салом')));
      await shot('07-private-tools');
      stage('NO_PRIVATE_TEXT_STORED_OK');
      await tester.pageBack();
      await tester.pumpAndSettle();
      await homeCard();
      await tapText('Tavsiyalar va lokal tarix');
      await shot('08-event-history');
      await core.clearHistory();
      expect(core.memory.events, isEmpty);
      expect(core.completed, contains('lesson-source'));
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      await eraseNotiqlik(privateScope('guest:journey-native-test-user'));
      core.dispose();
      state.dispose();
      stage('PASS');
    },
    timeout: const Timeout(Duration(minutes: 20)),
  );
}
