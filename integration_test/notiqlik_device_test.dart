import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:ustoz_jurnalist/main.dart';
import 'package:ustoz_jurnalist/data/catalog.dart';
import 'package:ustoz_jurnalist/domain/ecosystem.dart';
import 'package:ustoz_jurnalist/features/notiqlik/pages.dart';
import 'package:ustoz_jurnalist/features/notiqlik/lesson.dart';
import 'package:ustoz_jurnalist/features/teleprompter/page.dart';
import 'package:ustoz_jurnalist/features/teleprompter/library.dart';

// Use --no-uninstall. This test uses its own guest key, never real account data.
void stage(String name) {
  // ignore: avoid_print
  print('NOTIQLIK_DEVICE:$name');
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized()
    ..framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  testWidgets('Native five lessons, consent, private audio and local reminders', (
    tester,
  ) async {
    final state = DemoState()
      ..user = User(
        id: 'notiqlik-native-smoke-${DateTime.now().microsecondsSinceEpoch}',
      );
    await tester.pumpWidget(UstozApp(state: state));
    await tester.pumpAndSettle();
    Future<void> tapText(String text) async {
      final f = find.text(text).last;
      await tester.ensureVisible(f);
      await tester.pumpAndSettle();
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    await tester.tap(find.byKey(const ValueKey('home-workshop')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('workshop-teleprompter')));
    for (
      var i = 0;
      i < 120 && find.byType(SuflyorModes).evaluate().isEmpty;
      i++
    ) {
      await tester.pump(const Duration(milliseconds: 250));
    }
    expect(find.byType(SuflyorModes), findsOneWidget);
    final imageContext = tester.element(find.byType(SuflyorModes));
    await tester.runAsync(() async {
      for (final file in [
        'nutq_01.png',
        'nutq_02.png',
        'nutq_03.png',
        'nutq_04.png',
        'nutq_05.png',
        'nafas_illustratsiya.png',
      ]) {
        await precacheImage(
          ResizeImage(AssetImage('assets/notiqlik/$file'), width: 1080),
          imageContext,
        );
      }
    });
    await binding.convertFlutterSurfaceToImage();
    await tester.pumpAndSettle();
    final dir = Directory(
      '${(await getApplicationDocumentsDirectory()).path}/notiqlik-smoke-screenshots',
    );
    await dir.create(recursive: true);
    Future<void> shot(String name) async {
      await tester.pump(const Duration(seconds: 1));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(seconds: 1)),
      );
      await tester.pump();
      final data = await binding.takeScreenshot(name);
      await File('${dir.path}/$name.png').writeAsBytes(data, flush: true);
      stage('SCREENSHOT:$name');
      await tester.pump(const Duration(seconds: 2));
    }

    await shot('01-suflyor-modes');
    await tapText('Notiqlik — 5 dars');
    final session = tester
        .widget<NotiqlikCourse>(find.byType(NotiqlikCourse))
        .session;
    await shot('02-course');
    final issues = <String>[];
    for (
      var n = 1;
      n <= (const bool.fromEnvironment('NOTIQLIK_AUDIO_ONLY') ? 0 : 5);
      n++
    ) {
      await tapText(
        '$n. ${['Nutq mashqlari', 'To‘g‘ri nafas olish', 'Harflar talaffuzi', 'Ifodali o‘qish', 'Kirib kelgan so‘zlar'][n - 1]}',
      );
      expect(find.byType(NotiqlikLesson), findsOneWidget);
      await shot('0${n + 2}-lesson-$n');
      if (n == 1) {
        for (var i = 0; i < 5; i++) {
          await tapText('Bajardim');
          if (i < 4) await tapText('Keyingi');
        }
      }
      if (n == 2) {
        await tester.ensureVisible(find.text('Boshlash'));
        await tester.tap(find.text('Boshlash'));
        await tester.pump();
        for (var i = 0; i < 64; i++) {
          await tester.pump(const Duration(milliseconds: 250));
        }
        if (find.text('Pauza').evaluate().isNotEmpty) {
          await tester.tap(find.text('Pauza'));
        }
        await tester.pumpAndSettle();
        if (session.controller.data.breath.values.fold(0, (a, b) => a + b) ==
            0) {
          issues.add('Native breathing did not complete a real cycle');
          stage('BREATH_INCOMPLETE_NO_FALSE_CREDIT');
        }
      }
      if (n == 3) {
        for (var i = 0; i < 17; i++) {
          await tapText('Bajardim');
          if (i < 16) await tapText('Keyingi');
        }
      }
      if (n == 4) {
        await tester.ensureVisible(find.text('Boshlash'));
        await tester.tap(find.text('Boshlash'));
        await tester.pump();
        for (var i = 0; i < 14; i++) {
          await tester.pump(const Duration(seconds: 1));
        }
        await tester.pumpAndSettle();
        await tapText('O‘qib mashq qildim');
      }
      if (n == 5) {
        for (var i = 0; i < 22; i++) {
          await tapText('Bajardim');
          if (i < 21) await tapText('Keyingi');
        }
      }
      if (session.controller.ready(n)) {
        await tapText('Darsni yakunlash');
        expect(session.controller.data.lessons, contains(n));
      } else {
        issues.add('Lesson $n not complete');
      }
      await tester.pageBack();
      await tester.pumpAndSettle();
      stage('LESSON_OK:$n');
    }
    if (const bool.fromEnvironment('NOTIQLIK_AUDIO_ONLY')) {
      await session.controller.draft('native-test', 'audio-only');
      stage('AUDIO_ONLY_RERUN');
    }
    final reload = await session.controller.repository.read();
    expect(
      (reload!['lessons'] as List).length,
      session.controller.data.lessons.length,
    );
    stage('PRIVATE_PROGRESS_OK');
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tapText('Birinchi audioimni yozaman');
    await tester.enterText(
      find.byKey(const ValueKey('baseline-script')),
      'Ustoz jurnalist. Yana bir qadam. Bu alohida lokal Notiqlik sinovi.',
    );
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byType(CheckboxListTile));
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pumpAndSettle();
    await tapText('Suflyorda yozish');
    expect(find.byType(PromptScreen), findsOneWidget);
    stage('MIC_REQUEST');
    await tester.tap(find.byKey(const ValueKey('record-toggle')));
    for (
      var i = 0;
      i < 600 && !session.recorder.recording && session.recorder.error == null;
      i++
    ) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    expect(session.recorder.recording, true, reason: session.recorder.error);
    for (var i = 0; i < 24; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
    await shot('08-audio-recording');
    await tester.tap(find.byKey(const ValueKey('record-toggle')));
    for (
      var i = 0;
      i < 120 && (session.recorder.recording || session.recorder.busy);
      i++
    ) {
      await tester.pump(const Duration(milliseconds: 250));
    }
    expect(session.recorder.error, isNull);
    expect(session.recorder.clips, isNotEmpty);
    final clip = session.recorder.clips.first;
    expect(
      clip.format.matches(await session.controller.voiceStore.bytes(clip)),
      true,
    );
    final player = AudioPlayer();
    await player.setSource(DeviceFileSource(clip.path));
    await player.resume();
    await tester.pump(const Duration(seconds: 1));
    expect((await player.getDuration())!.inMilliseconds, greaterThan(0));
    await player.stop();
    await player.dispose();
    stage('REAL_AUDIO_OK:${clip.format.extension}');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tapText('Profilga saqlash');
    expect(find.byType(NotiqlikCourse), findsOneWidget);
    expect(session.controller.data.baseline, isNotNull);
    expect(session.controller.data.finalEligible(DateTime.now()), false);
    await tapText('30 kunlik rejam va audiolarim');
    await shot('09-private-profile');
    stage('NOTIFICATION_PERMISSION');
    await session.controller.configureReminders([
      8 * 60,
      20 * 60,
    ], DateTime.now());
    final pending = await FlutterLocalNotificationsPlugin()
        .pendingNotificationRequests();
    expect(
      pending.where((p) => p.id >= 42000 && p.id < 42060).length,
      inInclusiveRange(1, 60),
    );
    await session.controller.disableReminders();
    stage('REMINDERS_OK');
    stage('SAVE_DIALOG');
    expect(await DeviceClipActions().export(clip, session.recorder), true);
    stage('SAVE_OK');
    stage('SHARE_DIALOG');
    await DeviceClipActions().share(
      clip,
      session.recorder,
      const Rect.fromLTWH(20, 20, 100, 50),
    );
    stage('SHARE_OK');
    await session.controller.erase();
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    expect(issues, isEmpty, reason: issues.join('; '));
    stage('PASS');
  }, timeout: const Timeout(Duration(minutes: 20)));
}
