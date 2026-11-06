import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ustoz_jurnalist/main.dart';
import 'package:ustoz_jurnalist/data/catalog.dart';
import 'package:ustoz_jurnalist/pages/courses.dart';
import 'package:ustoz_jurnalist/pages/tools.dart';
import 'package:ustoz_jurnalist/pages/media_profile.dart';
import 'package:ustoz_jurnalist/pages/media_profile.dart' as media;
import 'package:ustoz_jurnalist/ui/design.dart';
import 'package:ustoz_jurnalist/features/language_reference.dart';

void main() {
  testWidgets('Five destinations open their matching pages', (tester) async {
    await tester.pumpWidget(const UstozApp());
    for (final entry in [
      (1, 'O‘rgan. Amalda qo‘lla. O‘z yo‘lingni boshla.'),
      (2, 'Media markazi'),
      (3, 'Birgalikda o‘rganamiz va tajriba almashamiz.'),
      (4, 'Profilni tahrirlash'),
      (0, 'Yana bir qadam.'),
    ]) {
      await tester.tap(find.byType(NavigationDestination).at(entry.$1));
      await tester.pumpAndSettle();
      expect(find.text(entry.$2), findsWidgets);
      expect(tester.takeException(), isNull);
    }
  });
  testWidgets('Course lesson completion updates demo state and back works', (
    tester,
  ) async {
    final state = DemoState();
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme(),
        home: ModulePage(title: 'Reportyorlik', state: state),
      ),
    );
    await tester.ensureVisible(find.text('Oldingi namunaviy mashg‘ulotlar'));
    await tester.tap(find.text('Oldingi namunaviy mashg‘ulotlar'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Asosiy tushunchalar'));
    await tester.tap(find.text('Asosiy tushunchalar'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Darsni yakunlash'));
    await tester.tap(find.text('Darsni yakunlash'));
    await tester.pumpAndSettle();
    expect(
      state.completed,
      contains('lesson-v2:Reportyorlik:Asosiy tushunchalar'),
    );
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Amaliy misol'), findsOneWidget);
  });
  testWidgets('Spelling scope is limited and stale results clear', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme(),
        home: AnalysisPage(reference: LanguageReference({'kitob'}, [])),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Imlo tekshirish'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Imlo tekshirish'));
    await tester.pumpAndSettle();
    expect(find.text('Avval matn kiriting.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'kitob');
    await tester.ensureVisible(find.text('Imlo tekshirish'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Imlo tekshirish'));
    await tester.pumpAndSettle();
    expect(find.text('Matnni nusxalash'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Yangi matn');
    await tester.pump();
    expect(find.text('Matnni nusxalash'), findsNothing);
  });
  testWidgets('Profile rejects blank names', (tester) async {
    final state = DemoState();
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme(),
        home: EditProfilePage(state: state),
      ),
    );
    await tester.enterText(find.byType(TextFormField).first, '   ');
    await tester.ensureVisible(find.text('Saqlash'));
    await tester.tap(find.text('Saqlash'));
    await tester.pumpAndSettle();
    expect(find.text('Maydonni to‘ldiring'), findsOneWidget);
    expect(state.name, 'Jahongir');
  });
  testWidgets('Layouts fit compact phones, tablets and enlarged text', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final width in [320.0, 390.0, 768.0]) {
      tester.view.physicalSize = Size(width, 900);
      final state = DemoState();
      final pages = <Widget>[
        const AppShell(),
        CoursePage(course: courses.first, state: state),
        const TranslationPage(),
        CvPage(state: state),
        const RatingPage(),
        PortfolioPage(state: state),
        ProfilePage(state: state),
        MediaPage(state: state),
        CommunityPage(state: state),
        const AnalysisPage(),
        EditProfilePage(state: state),
        ModulePage(title: 'Intervyu', state: state),
      ];
      for (final page in pages) {
        await tester.pumpWidget(
          MaterialApp(
            theme: appTheme(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(width == 320 ? 1.3 : 1)),
              child: child!,
            ),
            home: page,
          ),
        );
        await tester.pumpAndSettle();
        expect(
          tester.takeException(),
          isNull,
          reason: '$width / ${page.runtimeType}',
        );
      }
    }
  });
  testWidgets('CV wizard previews entered data', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme(),
        home: CvPage(state: DemoState()),
      ),
    );
    await tester.enterText(find.byType(TextFormField).first, 'Aziza Karimova');
    await tester.ensureVisible(find.text('Keyingi qadam'));
    await tester.tap(find.text('Keyingi qadam'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).first,
      'Muxbir, 2024–2026',
    );
    await tester.ensureVisible(find.text('Keyingi qadam'));
    await tester.tap(find.text('Keyingi qadam'));
    await tester.pumpAndSettle();
    expect(find.text('Aziza Karimova'), findsOneWidget);
    expect(find.text('Muxbir, 2024–2026'), findsOneWidget);
  });
  testWidgets('Saved material can be added and removed', (tester) async {
    final state = DemoState();
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme(),
        home: media.MaterialPage(title: 'Sinov material', state: state),
      ),
    );
    await tester.ensureVisible(find.text('Materialni saqlash'));
    await tester.tap(find.text('Materialni saqlash'));
    await tester.pump();
    expect(state.saved, contains('Sinov material'));
    await tester.ensureVisible(find.text('Saqlanganlardan olib tashlash'));
    await tester.tap(find.text('Saqlanganlardan olib tashlash'));
    await tester.pump();
    expect(state.saved, isEmpty);
  });
  testWidgets('Home visual preview', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 1000);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.runAsync(() async {
      final font = FontLoader('Roboto')
        ..addFont(rootBundle.load('assets/fonts/Roboto-Regular.ttf'));
      await font.load();
      final icons = FontLoader('MaterialIcons')
        ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
      await icons.load();
    });
    final key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(key: key, child: const UstozApp()));
    await tester.pumpAndSettle();
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    await tester.runAsync(() async {
      final image = await boundary.toImage();
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      await File('${Directory.systemTemp.path}/ustoz-v2-home.png')
          .writeAsBytes(data!.buffer.asUint8List());
      image.dispose();
    });
  });
}
