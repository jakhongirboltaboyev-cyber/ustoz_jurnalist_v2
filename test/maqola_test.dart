import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ustoz_jurnalist/core/content_catalog.dart';
import 'package:ustoz_jurnalist/core/journey/ui.dart';
import 'package:ustoz_jurnalist/data/catalog.dart';
import 'package:ustoz_jurnalist/features/admission/video.dart';
import 'package:ustoz_jurnalist/features/maqola/model.dart';
import 'package:ustoz_jurnalist/features/maqola/page.dart';
import 'package:ustoz_jurnalist/features/reportaj/page.dart';
import 'package:ustoz_jurnalist/pages/courses.dart';
import 'package:ustoz_jurnalist/repositories/local_repository.dart';
import 'package:ustoz_jurnalist/ui/design.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('All supplied hashes, eight ordered routes and source generated stages match', () {
    final manifest = jsonDecode(
      File('assets/maqola/manifest.json').readAsStringSync(),
    ) as Map;
    expect(manifest.length, 11);
    for (final e in manifest.entries) {
      expect(
        sha256
            .convert(File('assets/maqola/${e.key}').readAsBytesSync())
            .toString(),
        e.value,
      );
    }
    expect(maqolaLessons.map((l) => l.order), [1, 2, 3, 4, 5, 6, 7, 8]);
    expect(maqolaLessons.where((l) => l.interactive).single.order, 3);
    expect(
      maqolaLessons.where((l) => l.video != null).single.video,
      'https://youtu.be/evM0RnNDhVY',
    );
    for (final l in maqolaLessons) {
      expect(
        JourneyCoordinator.route(l.id, DemoState()),
        isA<MaqolaLessonPage>(),
      );
      expect(
        coreCatalog()
            .where((c) => c.id == l.id && c.available && !c.demo)
            .length,
        1,
      );
    }
    expect(
      maqolaDestination('maqola:unknown', DemoState()),
      isA<MaqolaCoursePage>(),
    );
    expect(leadStages.map((s) => s.expected), [1, 0, 1]);
    final check = Process.runSync('python3', [
      'scripts/generate_maqola_registry.py',
      '--check',
    ]);
    expect(check.exitCode, 0, reason: '${check.stdout}${check.stderr}');
  });
  for (var n = 0; n < 27; n++) {
    test(
      'Lead round combination $n: no skipping/double scoring, accurate result and replay',
      () {
        final choices = [n % 3, (n ~/ 3) % 3, n ~/ 9];
        final r = LeadRound();
        expect(r.next(), isFalse);
        expect(r.choose(-1), isFalse);
        expect(r.choose(3), isFalse);
        for (var i = 0; i < 3; i++) {
          expect(r.index, i);
          expect(r.choose(choices[i]), isTrue);
          expect(r.choose((choices[i] + 1) % 3), isFalse);
          expect(r.next(), i < 2);
        }
        expect(r.finished, isTrue);
        expect(r.answers, choices);
        expect(
          r.score,
          choices.indexed
              .where((e) => e.$2 == leadStages[e.$1].expected)
              .length,
        );
        r.replay();
        expect(r.index, 0);
        expect(r.score, 0);
        expect(r.finished, isFalse);
        expect(r.answers, [null, null, null]);
      },
    );
  }
  test('Durable restore retains old Maqola/Reportaj progress and CV without awarding points', () async {
    final dir = await Directory.systemTemp.createTemp('maqola-restore-');
    try {
      final repo = FileRepository(File('${dir.path}/state.json'));
      final state = DemoState(repository: repo);
      state.complete('lesson-v2:Maqola yozish:Asosiy tushunchalar');
      state.complete('reportaj:01_reportaj_nima');
      final cv = jsonEncode(state.cv.toJson());
      for (final l in maqolaLessons) {
        state.complete(l.id);
        state.complete(l.id);
      }
      await state.flush();
      final restored = await DemoState.restore(repo);
      expect(
        restored.completed,
        containsAll([
          ...maqolaLessons.map((l) => l.id),
          'lesson-v2:Maqola yozish:Asosiy tushunchalar',
          'reportaj:01_reportaj_nima',
        ]),
      );
      expect(
        restored.progress.where((p) => p.lessonId.startsWith('maqola:')).length,
        8,
      );
      expect(jsonEncode(restored.cv.toJson()), cv);
      expect(
        restored.ratingEvents.every((e) => e.toJson()['points'] == null),
        isTrue,
      );
    } finally {
      await dir.delete(recursive: true);
    }
  });
  test(
    'Video supports offline message, successful launch and safe failure',
    () async {
      final url = maqolaLessons.first.video!;
      expect(
        await openAdmissionVideo(url, online: () async => false),
        contains('internet kerak'),
      );
      expect(
        await openAdmissionVideo(
          url,
          online: () async => true,
          launch: (u) async => u.toString() == url,
        ),
        isNull,
      );
      expect(
        await openAdmissionVideo(
          url,
          online: () async => true,
          launch: (_) async => false,
        ),
        contains('ochilmadi'),
      );
    },
  );
  Future<void> load(WidgetTester t, MaqolaLesson l) async {
    await t.runAsync(() async {
      rootBundle.evict(l.asset);
      await rootBundle.loadString(l.asset);
    });
  }

  Future<void> mount(
    WidgetTester t,
    MaqolaLesson l,
    DemoState state, {
    double scale = 1,
  }) async {
    await load(t, l);
    await t.pumpWidget(
      MaterialApp(
        theme: appTheme(),
        builder: (c, child) => MediaQuery(
          data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: MaqolaLessonPage(state: state, lesson: l),
      ),
    );
    await t.pump();
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 30)),
    );
    await t.pumpAndSettle();
  }

  Future<void> tap(WidgetTester t, Finder f) async {
    await t.ensureVisible(f);
    await t.pumpAndSettle();
    await t.tap(f);
    await t.pump();
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 30)),
    );
    await t.pumpAndSettle();
  }

  testWidgets(
    'Existing module opens eight lessons and retains old demo access; back works',
    (t) async {
      await load(t, maqolaLessons[1]);
      await t.pumpWidget(
        MaterialApp(
          theme: appTheme(),
          home: ModulePage(title: 'Maqola yozish', state: DemoState()),
        ),
      );
      expect(find.byType(MaqolaCoursePage), findsOneWidget);
      expect(find.byType(ReportajCoursePage), findsNothing);
      final row = find.text('2. ${maqolaLessons[1].title}');
      await tap(t, row);
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await t.pumpAndSettle();
      expect(find.byType(MaqolaArticle), findsOneWidget);
      expect(find.byType(LeadExercise), findsNothing);
      expect(find.textContaining('Qozon-tovoq'), findsOneWidget);
      await t.pageBack();
      await t.pumpAndSettle();
      expect(find.text('8. Ijodiy maqola'), findsOneWidget);
      await tap(t, find.text('Oldingi namunaviy mashg‘ulotlar'));
      await tap(t, find.text('Asosiy tushunchalar'));
      expect(find.byType(LessonPage), findsOneWidget);
    },
  );
  for (final width in [320.0, 768.0]) {
    for (final l in maqolaLessons) {
      testWidgets(
        'Lesson ${l.order} readable at $width / 200%, never completes on open',
        (t) async {
          t.view.devicePixelRatio = 1;
          t.view.physicalSize = Size(width, 920);
          addTearDown(t.view.resetPhysicalSize);
          addTearDown(t.view.resetDevicePixelRatio);
          final state = DemoState();
          await mount(t, l, state, scale: 2);
          expect(find.byType(MaqolaArticle), findsOneWidget);
          expect(state.completed, isEmpty);
          expect(t.takeException(), isNull);
          expect(
            find.byType(LeadExercise),
            l.interactive ? findsOneWidget : findsNothing,
          );
          expect(
            find.byType(ReportajVideo),
            l.video == null ? findsNothing : findsOneWidget,
          );
          final complete = find.byKey(const Key('maqola-complete'));
          if (!l.interactive) {
            await tap(t, complete);
            expect(state.completed, contains(l.id));
          } else {
            expect(t.widget<FilledButton>(complete).onPressed, isNull);
          }
          expect(t.takeException(), isNull);
          await state.flush();
          await t.pumpWidget(const SizedBox.shrink());
        },
      );
    }
  }
  testWidgets(
    'Lead UI reveals one stage, feedback, final result, save gate and replay',
    (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(320, 920);
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final state = DemoState();
      await mount(t, maqolaLessons[2], state, scale: 2);
      for (var i = 0; i < 3; i++) {
        expect(find.text(leadStages[i].situation), findsOneWidget);
        for (var j = i + 1; j < 3; j++) {
          expect(find.text(leadStages[j].situation), findsNothing);
        }
        expect(
          t.widget<FilledButton>(find.byKey(const Key('lead-next'))).onPressed,
          isNull,
        );
        await tap(t, find.byKey(Key('lead-option-${[1, 0, 1][i]}')));
        expect(find.text(leadStages[i].explanation), findsOneWidget);
        expect(
          t
              .widget<OutlinedButton>(find.byKey(const Key('lead-option-0')))
              .onPressed,
          isNull,
        );
        await tap(t, find.byKey(const Key('lead-next')));
      }
      expect(
        find.text('Ushbu mashqdagi kutilgan tanlovlar: 3 / 3'),
        findsOneWidget,
      );
      expect(state.completed, isEmpty);
      await tap(t, find.byKey(const Key('lead-replay')));
      expect(
        t
            .widget<FilledButton>(find.byKey(const Key('maqola-complete')))
            .onPressed,
        isNull,
      );
      for (var i = 0; i < 3; i++) {
        await tap(t, find.byKey(const Key('lead-option-2')));
        await tap(t, find.byKey(const Key('lead-next')));
      }
      expect(
        find.text('Ushbu mashqdagi kutilgan tanlovlar: 0 / 3'),
        findsOneWidget,
      );
      await tap(t, find.byKey(const Key('maqola-complete')));
      await state.flush();
      expect(state.completed, contains(maqolaLessons[2].id));
      expect(
        state.progress.where((p) => p.lessonId == maqolaLessons[2].id).length,
        1,
      );
      expect(t.takeException(), isNull);
    },
  );
  testWidgets('Read-only state can practice but cannot create completion', (
    t,
  ) async {
    final state = DemoState()..readOnly = true;
    await mount(t, maqolaLessons.first, state);
    expect(
      t
          .widget<FilledButton>(find.byKey(const Key('maqola-complete')))
          .onPressed,
      isNull,
    );
    expect(state.completed, isEmpty);
  });
}
