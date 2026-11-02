import 'package:ustoz_jurnalist/features/admission/daily_feed.dart';

import 'dart:io';

import 'package:ustoz_jurnalist/features/notiqlik/pages.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ustoz_jurnalist/main.dart';
import 'package:ustoz_jurnalist/data/catalog.dart';
import 'package:ustoz_jurnalist/features/home.dart';
import 'package:ustoz_jurnalist/features/teleprompter/page.dart';
import 'package:ustoz_jurnalist/features/workshop.dart';
import 'package:ustoz_jurnalist/pages/tools.dart';
import 'package:ustoz_jurnalist/ui/design.dart';

Finder shortcut(String name) => find.byKey(ValueKey('home-$name'));

Future<void> openWorkshop(WidgetTester tester) async {
  await tester.tap(shortcut('workshop'));
  await tester.pumpAndSettle();
  expect(find.byType(WorkshopFolderOverlay), findsOneWidget);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory testDirectory;
  setUp(() async {
    testDirectory = await Directory.systemTemp.createTemp(
      'ustoz-workshop-test-',
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (_) async => testDirectory.path,
        );
  });
  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          null,
        );
    await testDirectory.delete(recursive: true);
  });
  testWidgets('Three equal shortcuts expose the three real mini icons', (
    tester,
  ) async {
    await tester.pumpWidget(const UstozApp());
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pumpAndSettle();
    expect(find.byType(WorkshopQuickServices), findsOneWidget);
    expect(find.byType(WorkshopFolderPreview), findsOneWidget);
    for (final name in ['workshop', 'courses', 'cv']) {
      expect(shortcut(name), findsOneWidget);
      expect(tester.getSize(shortcut(name)).height, greaterThanOrEqualTo(48));
    }
    expect(
      tester.getSize(shortcut('workshop')),
      tester.getSize(shortcut('courses')),
    );
    expect(
      tester.getSize(shortcut('workshop')),
      tester.getSize(shortcut('cv')),
    );
    final y = tester.getTopLeft(shortcut('workshop')).dy;
    expect(tester.getTopLeft(shortcut('courses')).dy, y);
    expect(tester.getTopLeft(shortcut('cv')).dy, y);
    for (final service in WorkshopService.values) {
      final mini = find.byKey(ValueKey('mini-${service.name}'));
      expect(mini, findsOneWidget);
      expect(
        find.descendant(of: mini, matching: find.byIcon(service.icon)),
        findsOneWidget,
      );
    }
    expect(find.byType(NavigationDestination), findsNWidgets(5));
  });

  testWidgets(
    'Folder opens and all four dismissal paths preserve home and carousel',
    (tester) async {
      await tester.pumpWidget(const UstozApp());
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pumpAndSettle();
      final home = tester.state(find.byType(EcosystemHome));
      final feed = tester.state(find.byType(DailyPeopleFeed));
      for (final dismiss in ['outside', 'close', 'back', 'escape']) {
        await openWorkshop(tester);
        for (final service in WorkshopService.values) {
          expect(
            find.byKey(ValueKey('workshop-${service.name}')),
            findsOneWidget,
          );
        }
        switch (dismiss) {
          case 'outside':
            await tester.tapAt(const Offset(5, 80));
          case 'close':
            await tester.tap(find.byTooltip('Ustaxonani yopish'));
          case 'back':
            await tester.binding.handlePopRoute();
          case 'escape':
            await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        }
        await tester.pumpAndSettle();
        expect(
          find.byType(WorkshopFolderOverlay),
          findsNothing,
          reason: dismiss,
        );
        expect(tester.state(find.byType(EcosystemHome)), same(home));
        expect(tester.state(find.byType(DailyPeopleFeed)), same(feed));
      }
    },
  );

  for (final entry in [
    ('analysis', AnalysisPage),
    ('translation', TranslationPage),
  ]) {
    testWidgets(
      'Workshop ${entry.$1} closes before opening the existing page',
      (tester) async {
        await tester.pumpWidget(const UstozApp());
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)),
        );
        await tester.pumpAndSettle();
        await openWorkshop(tester);
        await tester.tap(find.byKey(ValueKey('workshop-${entry.$1}')));
        // Existing spelling assets load asynchronously; route presence is independent of that load.
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.byType(WorkshopFolderOverlay), findsNothing);
        expect(find.byType(entry.$2), findsOneWidget);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(shortcut('workshop'), findsOneWidget);
      },
    );
  }

  testWidgets('Suflyor opens its editor; courses and CV use existing routes', (
    tester,
  ) async {
    await tester.pumpWidget(const UstozApp());
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pumpAndSettle();
    await openWorkshop(tester);
    await tester.tap(find.byKey(const ValueKey('workshop-teleprompter')));
    await tester.pump(const Duration(milliseconds: 400));
    for (
      var i = 0;
      i < 20 && find.byType(SuflyorModes).evaluate().isEmpty;
      i++
    ) {
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 30));
      });
      await tester.pump();
    }
    expect(find.byType(SuflyorModes), findsOneWidget);
    await tester.tap(find.text('Shunchaki Suflyordan foydalanaman'));
    await tester.pumpAndSettle();
    expect(find.byType(TeleprompterPage), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(WorkshopFolderOverlay), findsNothing);
    await tester.tap(shortcut('courses'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      1,
    );
    await tester.tap(find.byType(NavigationDestination).first);
    await tester.pumpAndSettle();
    await tester.tap(shortcut('cv'));
    await tester.pumpAndSettle();
    expect(find.byType(CvPage), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Fake News'));
    expect(find.text('Fake News'), findsOneWidget);
    expect(find.byType(NavigationDestination), findsNWidgets(5));
  });

  for (final width in [320.0, 390.0, 768.0]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('Home and folder fit width $width at text scale $scale', (
        tester,
      ) async {
        await tester.binding.setSurfaceSize(Size(width, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final state = DemoState();
        await tester.pumpWidget(
          MaterialApp(
            theme: appTheme(),
            home: MediaQuery(
              data: MediaQueryData(
                size: Size(width, 900),
                textScaler: TextScaler.linear(scale),
              ),
              child: Scaffold(
                body: EcosystemHome(
                  state: state,
                  onCourses: () {},
                  onMedia: () {},
                  onProfile: () {},
                ),
              ),
            ),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await openWorkshop(tester);
        for (final service in WorkshopService.values) {
          expect(find.text(service.label), findsOneWidget);
        }
        expect(tester.takeException(), isNull);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  }
}
