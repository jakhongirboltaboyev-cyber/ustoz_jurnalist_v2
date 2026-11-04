import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ustoz_jurnalist/data/catalog.dart';
import 'package:ustoz_jurnalist/features/home_feed/catalog.dart';
import 'package:ustoz_jurnalist/features/home_feed/controller.dart';
import 'package:ustoz_jurnalist/features/home_feed/view.dart';
import 'package:ustoz_jurnalist/features/learning.dart';
import 'package:ustoz_jurnalist/features/cv_editor.dart';
import 'package:ustoz_jurnalist/pages/courses.dart';
import 'package:ustoz_jurnalist/repositories/local_repository_base.dart';
import 'package:ustoz_jurnalist/ui/design.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  Future<(HomeFeedController, HomeFeedCatalog)> fixture(
    WidgetTester tester,
  ) async {
    final people = (await tester.runAsync(FeedPerson.load))!;
    final catalog = (await tester.runAsync(HomeFeedCatalog.load))!;
    final c = HomeFeedController(
      MemoryRepository(),
      'widget-fixture',
      people,
      clock: () => DateTime(2026, 11, 4),
    );
    await c.load();
    return (c, catalog);
  }

  for (final width in [320.0, 390.0, 768.0]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('Vertical feed all card types fit $width text scale $scale', (
        tester,
      ) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = Size(width, 900);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final (c, catalog) = await fixture(tester);
        addTearDown(c.dispose);
        await tester.pumpWidget(
          MaterialApp(
            theme: appTheme(),
            home: MediaQuery(
              data: MediaQueryData(
                size: Size(width, 900),
                textScaler: TextScaler.linear(scale),
              ),
              child: Scaffold(
                body: SingleChildScrollView(
                  child: HomeLearningFeed(
                    state: DemoState(repository: MemoryRepository()),
                    controller: c,
                    catalog: catalog,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final pv = tester.widget<PageView>(
          find.byKey(const Key('home-vertical-feed')),
        );
        expect(pv.scrollDirection, Axis.vertical);
        expect(pv.pageSnapping, isTrue);
        final pages = pv.controller!;
        for (var i = 0; i < catalog.entries.length; i++) {
          pages.jumpToPage(i);
          await tester.pumpAndSettle();
          expect(
            tester.takeException(),
            isNull,
            reason: '$width/$scale page $i',
          );
          expect(
            find.byKey(const Key('feed-journalist-photo')).evaluate().length,
            lessThanOrEqualTo(1),
          );
        }
        await tester.pumpWidget(const SizedBox.shrink());
      });
    }
  }
  testWidgets(
    'Actual promo/CV/test routes, vertical drag, answer and screenshot evidence',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 920);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.runAsync(() async {
        await (FontLoader(
          'Roboto',
        )..addFont(rootBundle.load('assets/fonts/Roboto-Regular.ttf'))).load();
        await (FontLoader(
          'MaterialIcons',
        )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
      });
      final (c, catalog) = await fixture(tester);
      addTearDown(c.dispose);
      final state = DemoState(repository: MemoryRepository());
      final key = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: appTheme(),
            home: Scaffold(
              body: HomeLearningFeed(
                state: state,
                controller: c,
                catalog: catalog,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> shot(String name) async {
        await tester.pumpAndSettle();
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        await tester.runAsync(() async {
          final im = await boundary.toImage();
          final bytes = await im.toByteData(format: ui.ImageByteFormat.png);
          final dir = Directory('/private/tmp/ustoz-home-feed-shots');
          await dir.create(recursive: true);
          await File('${dir.path}/$name.png')
              .writeAsBytes(bytes!.buffer.asUint8List());
          im.dispose();
        });
      }

      await shot('01-promo-widget');
      final promo = tester.widget<Image>(
        find.descendant(
          of: find.byKey(const Key('feed-promo')),
          matching: find.byType(Image),
        ),
      );
      expect(promo.fit, BoxFit.contain);
      await tester.tap(find.byKey(const Key('feed-promo')));
      await tester.pumpAndSettle();
      expect(find.byType(CoursePage), findsOneWidget);
      await shot('02-existing-course-widget');
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.drag(
        find.byKey(const Key('feed-promo')),
        const Offset(0, -500),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('daily_lesson_test')), findsOneWidget);
      await shot('03-daily-test-widget');
      await tester.tap(find.text('Testni boshlash'));
      await tester.pumpAndSettle();
      expect(find.byType(DailyTestPage), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      final pages = tester
          .widget<PageView>(find.byKey(const Key('home-vertical-feed')))
          .controller!;
      pages.jumpToPage(2);
      await tester.pumpAndSettle();
      await shot('04-cv-card-widget');
      await tester.tap(find.widgetWithText(FilledButton, 'CV yaratish'));
      await tester.pumpAndSettle();
      expect(find.byType(CvPage), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      pages.jumpToPage(3);
      await tester.pumpAndSettle();
      await shot('05-journalist-widget');
      await tester.tap(find.text(c.today!.options.first));
      await tester.pumpAndSettle();
      expect(c.answer(c.today!.id), 0);
      await shot('06-journalist-answer-widget');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
