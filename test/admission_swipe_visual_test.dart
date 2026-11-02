import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ustoz_jurnalist/features/admission/daily.dart';
import 'package:ustoz_jurnalist/features/admission/daily_feed.dart';
import 'package:ustoz_jurnalist/features/admission/controller.dart';
import 'package:ustoz_jurnalist/features/admission/model.dart';
import 'package:ustoz_jurnalist/features/admission/page.dart';
import 'package:ustoz_jurnalist/repositories/local_repository.dart';
import 'package:ustoz_jurnalist/ui/design.dart';

void main() {
  testWidgets(
    'Render real Flutter daily feed and admission track screenshots',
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
      final cards = (await tester.runAsync(PeopleCard.load))!;
      final daily = DailyPeopleController(
        MemoryRepository(),
        'visual-fixture',
        cards,
      );
      await daily.load();
      final key = GlobalKey();
      Future<void> shot(String name) async {
        await tester.pumpAndSettle();
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        await tester.runAsync(() async {
          final image = await boundary.toImage();
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          await File('/private/tmp/$name.png')
              .writeAsBytes(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }

      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: appTheme(),
            home: Scaffold(body: DailyPeopleFeed(controller: daily)),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 150)),
      );
      await tester.pump();
      await shot('admission-swipe-widget');
      await tester.pumpWidget(const SizedBox.shrink());
      daily.dispose();
      final content = (await tester.runAsync(AdmissionContent.load))!,
          scores = (await tester.runAsync(loadScores))!;
      final c = AdmissionController(MemoryRepository(), 'visual-fixture');
      await c.load();
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: appTheme(),
            home: AdmissionCourse(
              controller: c,
              content: content,
              scores: scores,
              initial: 'tracks',
            ),
          ),
        ),
      );
      await shot('admission-tracks-widget');
      await tester.tap(find.text('Esse • 3 dars'));
      await tester.pumpAndSettle();
      await shot('admission-essay-track-widget');
      await tester.tap(find.text(admissionTitles[12]));
      await tester.pumpAndSettle();
      await shot('admission-essay-first-widget');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      c.dispose();
    },
  );
}
