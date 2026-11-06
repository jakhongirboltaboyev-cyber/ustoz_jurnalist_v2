import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:ustoz_jurnalist/data/catalog.dart';
import 'package:ustoz_jurnalist/features/reportaj/page.dart';
import 'package:ustoz_jurnalist/features/reportaj/registry.dart';
import 'package:ustoz_jurnalist/pages/courses.dart';
import 'package:ustoz_jurnalist/repositories/local_repository.dart';
import 'package:ustoz_jurnalist/ui/design.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized()
    ..framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  testWidgets(
    'Native Reportyorlik: all nine articles, images, videos and persistent progress',
    (t) async {
      final dir = await Directory.systemTemp.createTemp('reportaj-device-');
      final state = DemoState(
        repository: FileRepository(File('${dir.path}/progress.json')),
      );
      await t.pumpWidget(
        MaterialApp(
          theme: appTheme(),
          home: ModulePage(title: 'Reportyorlik', state: state),
        ),
      );
      // ignore: avoid_print
      print('REPORTAJ_DEVICE:mounted');
      await t.pumpAndSettle();
      // ignore: avoid_print
      print('REPORTAJ_DEVICE:settled');
      await binding.convertFlutterSurfaceToImage();
      // ignore: avoid_print
      print('REPORTAJ_DEVICE:surface-ready');
      final output = Directory(
        '${(await getApplicationDocumentsDirectory()).path}/reportaj-screenshots',
      );
      await output.create(recursive: true);
      Future<void> shot(String name) async {
        await t.pumpAndSettle();
        await File('${output.path}/$name.png')
            .writeAsBytes(await binding.takeScreenshot(name));
      }

      await shot('01-course');
      // ignore: avoid_print
      print('REPORTAJ_DEVICE:course-captured');
      for (final l in reportajLessons) {
        // ignore: avoid_print
        print('REPORTAJ_DEVICE:lesson-${l.order}');
        final row = find.text('${l.order}. ${l.title}');
        await t.ensureVisible(row);
        await t.pumpAndSettle();
        await t.tap(row);
        await t.pumpAndSettle();
        expect(find.byType(ReportajArticle), findsOneWidget);
        expect(state.completed.contains(l.id), isFalse);
        if (l.images.isNotEmpty) {
          await t.ensureVisible(find.text('Rasmni kattalashtirish'));
          await t.pumpAndSettle();
          await t.tap(find.text('Rasmni kattalashtirish'));
          await t.pumpAndSettle();
          expect(find.byType(InteractiveViewer), findsOneWidget);
          await shot('${l.order}-image-zoom');
          await t.pageBack();
          await t.pumpAndSettle();
        }
        if ([1, 5, 6].contains(l.order)) {
          final scroll = t.widget<SingleChildScrollView>(
            find.byType(SingleChildScrollView).last,
          );
          scroll.controller?.jumpTo(0);
          await t.drag(find.byType(ReportajArticle), const Offset(0, 10000));
          await t.pumpAndSettle();
          await shot('${l.order}-article');
        }
        if (l.video != null) expect(find.byType(ReportajVideo), findsOneWidget);
        await t.ensureVisible(find.byKey(const Key('reportaj-complete')));
        await t.pumpAndSettle();
        await t.tap(find.byKey(const Key('reportaj-complete')));
        await t.pumpAndSettle();
        await state.flush();
        expect(state.completed, contains(l.id));
        await t.pageBack();
        await t.pumpAndSettle();
      }
      final restored = await DemoState.restore(state.repository);
      expect(restored.completed, containsAll(reportajLessons.map((l) => l.id)));
      expect(restored.progress.length, 9);
      await t.pumpWidget(const SizedBox.shrink());
      await dir.delete(recursive: true);
    },
  );
}
