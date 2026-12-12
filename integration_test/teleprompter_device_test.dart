import 'package:ustoz_jurnalist/features/notiqlik/pages.dart';

import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:ustoz_jurnalist/main.dart';
import 'package:ustoz_jurnalist/data/catalog.dart';
import 'package:ustoz_jurnalist/features/teleprompter/page.dart';
import 'package:ustoz_jurnalist/features/teleprompter/model.dart';
import 'package:ustoz_jurnalist/features/teleprompter/library.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized()
    ..framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  testWidgets(
    'Native offline suflyor motion, microphone, playback, export and share',
    (tester) async {
      await tester.pumpWidget(UstozApp(state: DemoState()));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('home-workshop')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('workshop-teleprompter')));
      await tester.pump(const Duration(milliseconds: 400));
      for (
        var i = 0;
        i < 120 && find.byType(SuflyorModes).evaluate().isEmpty;
        i++
      ) {
        await tester.pump(const Duration(milliseconds: 250));
      }
      await tester.tap(find.text('Shunchaki Suflyordan foydalanaman'));
      await tester.pumpAndSettle();
      expect(find.byType(TeleprompterPage), findsOneWidget);
      const sample =
          'Ustoz jurnalist. Yana bir qadam. Dalil va mas’uliyat. '
          'Bu lokal suflyor sinovi. Matn va ovoz mustaqil ishlaydi. '
          'Bugun yangilikni aniq, tushunarli va ravon yetkazamiz. ';
      await tester.enterText(
        find.byKey(const ValueKey('prompter-input')),
        // Keep enough scroll runway on tall emulator viewports to test pause.
        sample * 11,
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await binding.convertFlutterSurfaceToImage();
      await tester.pumpAndSettle();
      final directory = Directory(
        '${(await getApplicationDocumentsDirectory()).path}/suflyor-test-screenshots',
      );
      await directory.create(recursive: true);
      Future<void> screenshot(String name) async {
        final data = await binding.takeScreenshot(name);
        await File('${directory.path}/$name.png')
            .writeAsBytes(data, flush: true);
        // Only named stages are consumed by the host; never print recorder paths/tokens.
        // ignore: avoid_print
        print('SUFLYOR_DEVICE:SCREENSHOT:$name');
      }

      await screenshot('01-setup');
      for (final direction in PromptDirection.values) {
        await tester.ensureVisible(
          find.byType(DropdownButtonFormField<PromptDirection>),
        );
        await tester.tap(find.byType(DropdownButtonFormField<PromptDirection>));
        await tester.pumpAndSettle();
        await tester.tap(find.text(direction.label).last);
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byKey(const ValueKey('open-prompter')));
        await tester.tap(find.byKey(const ValueKey('open-prompter')));
        await tester.pumpAndSettle();
        final scroll = tester
            .widget<SingleChildScrollView>(
              find.byKey(const ValueKey('prompt-scroll')),
            )
            .controller!;
        final before = scroll.offset;
        expect(await WakelockPlus.enabled, true);
        await tester.tap(find.byTooltip('Boshlash'));
        for (var frame = 0; frame < 20 && scroll.offset == before; frame++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect((scroll.offset - before) * direction.sign, greaterThan(0));
        final pause = find.byTooltip('Pauza');
        expect(
          pause,
          findsOneWidget,
          reason: '${direction.name}: offset=${scroll.offset}, '
              'extent=${scroll.position.maxScrollExtent}',
        );
        await tester.tap(pause);
        await tester.pumpAndSettle();
        final paused = scroll.offset;
        await tester.pump(const Duration(milliseconds: 500));
        expect(scroll.offset, paused);
        await tester.tap(find.byTooltip('Tezlikni oshirish'));
        await tester.pump();
        await tester.tap(find.byTooltip('5 soniya oldinga'));
        await tester.pump();
        expect(scroll.offset, isNot(paused));
        if (direction == PromptDirection.up) await screenshot('02-fullscreen');
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.byType(TeleprompterPage), findsOneWidget);
        expect(await WakelockPlus.enabled, false);
        // ignore: avoid_print
        print('SUFLYOR_DEVICE:DIRECTION_OK:${direction.name}');
      }
      await tester.ensureVisible(find.byKey(const ValueKey('open-prompter')));
      await tester.tap(find.byKey(const ValueKey('open-prompter')));
      await tester.pumpAndSettle();
      final recorder = tester
          .widget<PromptScreen>(find.byType(PromptScreen))
          .recorder;
      expect(recorder.recording, false);
      // This is the first permission request; host taps the native Android prompt.
      // ignore: avoid_print
      print('SUFLYOR_DEVICE:MIC_PERMISSION_BUTTON');
      await tester.tap(find.byKey(const ValueKey('record-toggle')));
      for (
        var i = 0;
        i < 180 && !recorder.recording && recorder.error == null;
        i++
      ) {
        await tester.pump(const Duration(milliseconds: 500));
      }
      expect(recorder.recording, true, reason: recorder.error);
      await tester.tap(find.byTooltip('Boshlash'));
      await tester.pump(const Duration(seconds: 2));
      await tester.tap(find.byTooltip('Tezlikni oshirish'));
      await tester.pump(const Duration(seconds: 1));
      expect(recorder.recording, true);
      await tester.tap(find.byTooltip('Pauza'));
      await tester.pump(const Duration(seconds: 1));
      await screenshot('03-recording');
      await tester.tap(find.byKey(const ValueKey('record-toggle')));
      for (var i = 0; i < 120 && (recorder.recording || recorder.busy); i++) {
        await tester.pump(const Duration(milliseconds: 250));
      }
      expect(recorder.recording, false);
      expect(recorder.error, isNull);
      expect(recorder.clips, isNotEmpty);
      var clip = recorder.clips.first;
      final bytes = await recorder.store.bytes(clip);
      expect(clip.format.matches(bytes), true);
      expect(bytes.length, greaterThan(64));
      final player = AudioPlayer();
      await player.setSource(DeviceFileSource(clip.path));
      await player.resume();
      await tester.pump(const Duration(milliseconds: 500));
      expect(player.state, PlayerState.playing);
      final duration = await player.getDuration();
      expect(duration, isNotNull);
      expect(duration!.inMilliseconds, greaterThan(0));
      await player.stop();
      await player.dispose();
      final reopened = await recorder.store.load();
      expect(reopened.any((item) => item.path == clip.path), true);
      // ignore: avoid_print
      print(
        'SUFLYOR_DEVICE:REAL_AUDIO_OK:${clip.format.extension}:${bytes.length}',
      );
      await recorder.store.rename(clip, 'nutq_suflyor_test.ogg');
      await recorder.load();
      clip = recorder.clips.first;
      await tester.tap(find.byTooltip('Lokal yozuvlar'));
      await tester.pumpAndSettle();
      expect(find.byType(VoiceLibrary), findsOneWidget);
      await screenshot('04-local-recordings');
      // Native save and share are user-mediated system dialogs. No recipient is selected.
      // ignore: avoid_print
      print('SUFLYOR_DEVICE:SAVE_DIALOG');
      final saved = await DeviceClipActions().export(clip, recorder);
      expect(saved, true);
      // ignore: avoid_print
      print('SUFLYOR_DEVICE:SAVE_OK');
      // ignore: avoid_print
      print('SUFLYOR_DEVICE:SHARE_DIALOG');
      await DeviceClipActions().share(
        clip,
        recorder,
        const Rect.fromLTWH(20, 20, 100, 50),
      );
      // ignore: avoid_print
      print('SUFLYOR_DEVICE:SHARE_SHEET_RETURNED');
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      // ignore: avoid_print
      print('SUFLYOR_DEVICE:PASS');
    },
    timeout: const Timeout(Duration(minutes: 10)),
  );
}
