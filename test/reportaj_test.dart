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
import 'package:ustoz_jurnalist/features/home_feed/catalog.dart';
import 'package:ustoz_jurnalist/features/home_feed/controller.dart';
import 'package:ustoz_jurnalist/features/home_feed/view.dart';
import 'package:ustoz_jurnalist/features/reportaj/page.dart';
import 'package:ustoz_jurnalist/features/reportaj/registry.dart';
import 'package:ustoz_jurnalist/pages/courses.dart';
import 'package:ustoz_jurnalist/repositories/local_repository.dart';
import 'package:ustoz_jurnalist/ui/design.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Supplied 16 checksums, nine articles, metadata and generated registry match', () async {
    final base = Directory('assets/reportaj');
    for (final line in File('${base.path}/SHA256SUMS.txt').readAsLinesSync()) {
      final parts = line.split(RegExp(r'\s+'));
      expect(
        sha256
            .convert(File('${base.path}/${parts.last}').readAsBytesSync())
            .toString(),
        parts.first,
      );
    }
    final manifest = jsonDecode(
      File('${base.path}/manifest.json').readAsStringSync(),
    ) as Map;
    expect(reportajLessons.length, 9);
    expect(reportajLessons.map((l) => l.order), List.generate(9, (i) => i + 1));
    for (final (i, l) in reportajLessons.indexed) {
      final raw = (manifest['lessons'] as List)[i] as Map;
      expect(l.title, raw['title']);
      expect(l.slug, raw['slug']);
      expect(File(l.article).readAsStringSync(), isNotEmpty);
      expect(l.outline, i >= 7);
      expect(
        JourneyCoordinator.route(l.id, DemoState()),
        isA<ReportajLessonPage>(),
      );
      expect(coreCatalog().where((c) => c.id == l.id && !c.demo).length, 1);
      for (final image in l.images) {
        expect(File(image).lengthSync(), greaterThan(100000));
      }
    }
    expect(reportajLessons.where((l) => l.video != null).map((l) => l.video), [
      'https://youtu.be/NKJk3tCVvUs',
      'https://youtu.be/UryulxsS1po',
    ]);
    final generated = Process.runSync('python3', [
      'scripts/generate_reportaj_registry.py',
      '--check',
    ]);
    expect(
      generated.exitCode,
      0,
      reason: '${generated.stdout}${generated.stderr}',
    );
  });
  test('One authored snippet progresses; old feed entries and daily scoring remain unchanged', () async {
    final actual = await HomeFeedCatalog.load();
    final old = HomeFeedCatalog(actual.lessons);
    for (var n = 0; n <= 9; n++) {
      final completed = reportajLessons.take(n).map((l) => l.id).toSet();
      final entries = actual.entriesFor(completed, DateTime(2026, 11, 6));
      final snippets = entries
          .where((e) => e.type == 'reportaj_snippet')
          .toList();
      expect(snippets.length, 1);
      if (n < 9) expect(snippets.single.reportaj!.id, reportajLessons[n].id);
      expect(
        entries.where((e) => e.type != 'reportaj_snippet').map((e) => e.id),
        old.entries.map((e) => e.id),
      );
      expect(entries.map((e) => e.id).toSet().length, entries.length);
    }
    expect(actual.dailyBankVerified, isTrue);
    expect(
      reportajDestination('reportaj:unknown', DemoState()),
      isA<ReportajCoursePage>(),
    );
  });
  test('Real file restore retains Reportaj and legacy progress; no CV rating points', () async {
    final dir = await Directory.systemTemp.createTemp('reportaj-progress-');
    try {
      final repo = FileRepository(File('${dir.path}/state.json'));
      final state = DemoState(repository: repo);
      state.complete('lesson-v2:Reportyorlik:Asosiy tushunchalar');
      state.complete(reportajLessons.first.id);
      state.complete(reportajLessons.first.id);
      await state.flush();
      final restored = await DemoState.restore(repo);
      expect(
        restored.completed,
        containsAll([
          'lesson-v2:Reportyorlik:Asosiy tushunchalar',
          reportajLessons.first.id,
        ]),
      );
      expect(
        restored.progress
            .where((p) => p.lessonId == reportajLessons.first.id)
            .length,
        1,
      );
      expect(
        restored.ratingEvents.every((e) => e.toJson()['points'] == null),
        isTrue,
      );
    } finally {
      await dir.delete(recursive: true);
    }
  });
  test(
    'Both videos validate, handle offline and failed external launch',
    () async {
      for (final l in reportajLessons.where((l) => l.video != null)) {
        var launched = false;
        expect(
          await openAdmissionVideo(
            l.video!,
            online: () async => false,
            launch: (_) async {
              launched = true;
              return true;
            },
          ),
          contains('internet kerak'),
        );
        expect(launched, isFalse);
        expect(
          await openAdmissionVideo(
            l.video!,
            online: () async => true,
            launch: (u) async => u.toString() == l.video,
          ),
          isNull,
        );
        expect(
          await openAdmissionVideo(
            l.video!,
            online: () async => true,
            launch: (_) async => false,
          ),
          contains('ochilmadi'),
        );
      }
    },
  );

  Future<void> ready(WidgetTester t) async {
    for (
      var i = 0;
      i < 100 && find.byType(ReportajArticle).evaluate().isEmpty;
      i++
    ) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await t.pump();
    }
    expect(find.byType(ReportajArticle), findsOneWidget);
    for (final img in t.widgetList<Image>(find.byType(Image))) {
      await t.runAsync(
        () => precacheImage(img.image, t.element(find.byType(ReportajArticle))),
      );
    }
    await t.pumpAndSettle();
  }

  testWidgets(
    'Existing Reportyorlik opens nine articles, preserves old demo access',
    (t) async {
      await t.runAsync(() async {
        for (final l in reportajLessons) {
          rootBundle.evict(l.article);
          await rootBundle.loadString(l.article);
        }
      });
      await t.pumpWidget(
        MaterialApp(
          theme: appTheme(),
          home: ModulePage(title: 'Reportyorlik', state: DemoState()),
        ),
      );
      expect(find.byType(ReportajCoursePage), findsOneWidget);
      expect(find.text('1. Hamma voqea ham reportajmi?'), findsOneWidget);
      expect(find.text('Oldingi namunaviy mashg‘ulotlar'), findsOneWidget);
      expect(find.text('9. Insert, intershum va fishka'), findsOneWidget);
      await t.tap(find.text('1. Hamma voqea ham reportajmi?'));
      await t.pump();
      await ready(t);
      expect(find.byType(ReportajArticle), findsOneWidget);
    },
  );
  for (final width in [320.0, 768.0]) {
    for (final number in [1, 5, 6, 8, 9]) {
      testWidgets(
        'Article $number fits $width at 200% and opens no mandatory test',
        (t) async {
          t.view.devicePixelRatio = 1;
          t.view.physicalSize = Size(width, 900);
          addTearDown(t.view.resetPhysicalSize);
          addTearDown(t.view.resetDevicePixelRatio);
          final state = DemoState();
          final l = reportajLessons[number - 1];
          await t.runAsync(() async {
            rootBundle.evict(l.article);
            await rootBundle.loadString(l.article);
          });
          await t.pumpWidget(
            MaterialApp(
              theme: appTheme(),
              builder: (c, child) => MediaQuery(
                data: MediaQuery.of(c)
                    .copyWith(textScaler: const TextScaler.linear(2)),
                child: child!,
              ),
              home: ReportajLessonPage(state: state, lesson: l),
            ),
          );
          await ready(t);
          expect(t.takeException(), isNull);
          expect(state.completed, isEmpty);
          expect(
            find.byType(ReportajVideo),
            l.video == null ? findsNothing : findsOneWidget,
          );
          if (l.outline) {
            expect(
              find.textContaining('qisqa material mavjud'),
              findsOneWidget,
            );
          }
          if (l.images.isNotEmpty) {
            await t.ensureVisible(find.text('Rasmni kattalashtirish'));
            await t.pumpAndSettle();
            await t.tap(find.text('Rasmni kattalashtirish'));
            await t.pumpAndSettle();
            expect(find.byType(InteractiveViewer), findsOneWidget);
            await t.pageBack();
            await t.pumpAndSettle();
          }
          await t.ensureVisible(find.byKey(const Key('reportaj-complete')));
          await t.pumpAndSettle();
          await t.tap(find.byKey(const Key('reportaj-complete')));
          await t.pumpAndSettle();
          expect(state.completed, contains(l.id));
          await state.flush();
          expect(
            state.ratingEvents.every((e) => e.toJson()['points'] == null),
            isTrue,
          );
          expect(t.takeException(), isNull);
          await t.pumpWidget(const SizedBox.shrink());
        },
      );
    }
  }
  testWidgets(
    'Actual snippet CTA opens canonical article, back retains vertical feed position',
    (t) async {
      await t.runAsync(() async {
        rootBundle.evict(reportajLessons.first.article);
        await rootBundle.loadString(reportajLessons.first.article);
      });
      final catalog = (await t.runAsync(HomeFeedCatalog.load))!;
      final people = (await t.runAsync(FeedPerson.load))!;
      final c = HomeFeedController(MemoryRepository(), 'reportaj-test', people);
      await c.load();
      addTearDown(c.dispose);
      final state = DemoState();
      await t.pumpWidget(
        MaterialApp(
          theme: appTheme(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: HomeLearningFeed(
                state: state,
                controller: c,
                catalog: catalog,
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      final pv = t.widget<PageView>(
        find.byKey(const Key('home-vertical-feed')),
      );
      pv.controller!.jumpToPage(4);
      await t.pumpAndSettle();
      await t.tap(find.text('Reportaj darsiga o‘tish'));
      await t.pump();
      await ready(t);
      expect(
        t.widget<ReportajLessonPage>(find.byType(ReportajLessonPage)).lesson.id,
        reportajLessons.first.id,
      );
      await t.pageBack();
      await t.pumpAndSettle();
      expect(pv.controller!.page, 4);
      expect(find.text('Reportaj darsiga o‘tish'), findsOneWidget);
    },
  );
  testWidgets('Video UI exposes truthful offline message', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ReportajVideo(
            url: reportajLessons.first.video!,
            title: 'Reportaj',
            opener: (url) => openAdmissionVideo(url, online: () async => false),
          ),
        ),
      ),
    );
    await t.tap(find.text('YouTube’da ko‘rish'));
    await t.pumpAndSettle();
    expect(find.textContaining('Video uchun internet kerak'), findsOneWidget);
  });
}
