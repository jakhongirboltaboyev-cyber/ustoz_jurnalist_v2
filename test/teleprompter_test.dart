import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:record/record.dart';
import 'package:ustoz_jurnalist/features/teleprompter/model.dart';
import 'package:ustoz_jurnalist/features/teleprompter/recording.dart';
import 'package:ustoz_jurnalist/features/teleprompter/storage_base.dart';
import 'package:ustoz_jurnalist/features/teleprompter/storage_native.dart';
import 'package:ustoz_jurnalist/features/teleprompter/page.dart';
import 'package:ustoz_jurnalist/features/teleprompter/library.dart';
import 'package:ustoz_jurnalist/ui/design.dart';

class MemoryVoiceStore implements VoiceStore {
  final items = <VoiceClip>[];
  int finished = 0;
  @override
  Future<String> draftPath(VoiceFormat format) async =>
      '/local/nutq.${format.extension}';
  @override
  Future<List<VoiceClip>> load() async => List.of(items);
  @override
  Future<VoiceClip> finish(
    String path,
    VoiceFormat format,
    Duration duration,
  ) async {
    finished++;
    final clip = VoiceClip(
      path: path,
      title: 'Nutq',
      format: format,
      duration: duration,
    );
    items.insert(0, clip);
    return clip;
  }

  @override
  Future<VoiceClip> rename(VoiceClip clip, String name) async {
    final updated = VoiceClip(
      path: clip.path,
      title: recordingName(name, clip.format),
      format: clip.format,
      duration: clip.duration,
    );
    items[items.indexOf(clip)] = updated;
    return updated;
  }

  @override
  Future<Uint8List> bytes(VoiceClip clip) async =>
      Uint8List.fromList('OggS OpusHead synthetic'.codeUnits);
}

class FakeMicrophone implements Microphone {
  int permissions = 0, starts = 0, stops = 0;
  bool granted = true, opus = true, failStop = false;
  String? path;
  AudioEncoder? encoder;
  Completer<bool>? permissionResult;
  void Function()? onStart;
  @override
  Future<bool> permission() async {
    permissions++;
    return permissionResult?.future ?? granted;
  }

  @override
  Future<bool> supports(AudioEncoder encoder) async =>
      encoder == AudioEncoder.opus ? opus : true;
  @override
  Future<void> start(AudioEncoder codec, String path) async {
    starts++;
    encoder = codec;
    this.path = path;
    onStart?.call();
  }

  @override
  Future<String?> stop() async {
    stops++;
    if (failStop) throw StateError('synthetic stop failure');
    return path;
  }

  @override
  Future<void> dispose() async {}
}

class FakeActions implements ClipActions {
  int exports = 0, shares = 0;
  @override
  Future<bool> export(VoiceClip clip, VoiceRecorder recorder) async {
    exports++;
    expect(clip.exportName.endsWith('.ogg'), true);
    return true;
  }

  @override
  Future<void> share(
    VoiceClip clip,
    VoiceRecorder recorder,
    Rect origin,
  ) async {
    shares++;
    expect(origin.width, greaterThan(0));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final direction in PromptDirection.values) {
    test(
      '${direction.label}: movement and seeking respect direction and limits',
      () {
        final next = advancePrompt(
          500,
          1000,
          50,
          direction,
          const Duration(milliseconds: 100),
        );
        expect(next, 500 + direction.sign * 5);
        expect(
          seekPrompt(500, 1000, 50, direction, 5),
          500 + direction.sign * 250,
        );
        expect(
          seekPrompt(500, 1000, 50, direction, -5),
          500 - direction.sign * 250,
        );
        expect(
          advancePrompt(0, 0, 50, direction, const Duration(seconds: 1)),
          0,
        );
        expect(
          seekPrompt(50, 100, 240, direction, 100),
          direction.sign > 0 ? 100 : 0,
        );
      },
    );
  }
  test('Frame-rate independence and long-frame jump protection', () {
    double at60 = 0, at120 = 0;
    for (var i = 0; i < 60; i++) {
      at60 = advancePrompt(
        at60,
        10000,
        60,
        PromptDirection.up,
        const Duration(microseconds: 16667),
      );
    }
    for (var i = 0; i < 120; i++) {
      at120 = advancePrompt(
        at120,
        10000,
        60,
        PromptDirection.up,
        const Duration(microseconds: 8333),
      );
    }
    expect((at60 - at120).abs(), lessThan(.01));
    expect(
      advancePrompt(
        0,
        10000,
        60,
        PromptDirection.up,
        const Duration(seconds: 30),
      ),
      6,
    );
  });
  test('Names cannot traverse paths or fake a codec extension', () {
    expect(recordingName('nutq1.ogg', VoiceFormat.m4a), 'nutq1.m4a');
    expect(
      recordingName('../../nutq1.wav', VoiceFormat.ogg).contains('/'),
      false,
    );
    expect(recordingName('', VoiceFormat.ogg), 'nutq.ogg');
    expect(
      VoiceFormat.ogg.matches(Uint8List.fromList('RIFF----WAVE'.codeUnits)),
      false,
    );
    expect(
      VoiceFormat.m4a.matches(Uint8List.fromList('0000ftypM4A '.codeUnits)),
      true,
    );
  });
  for (final entry in [
    (TargetPlatform.android, true, AudioEncoder.opus, VoiceFormat.ogg),
    (TargetPlatform.android, false, AudioEncoder.aacLc, VoiceFormat.m4a),
    (TargetPlatform.iOS, true, AudioEncoder.aacLc, VoiceFormat.m4a),
  ]) {
    test('Codec selection ${entry.$1}, opus=${entry.$2}', () async {
      final mic = FakeMicrophone()..opus = entry.$2;
      final store = MemoryVoiceStore();
      final recorder = VoiceRecorder(
        store: store,
        microphone: mic,
        platform: entry.$1,
        available: true,
      );
      addTearDown(recorder.dispose);
      await recorder.load();
      expect(mic.permissions, 0);
      await recorder.start();
      expect(mic.encoder, entry.$3);
      expect(mic.path!.endsWith('.${entry.$4.extension}'), true);
      await recorder.stop();
      expect(store.finished, 1);
    });
  }
  test(
    'Denied permission never starts a microphone or creates a recording',
    () async {
      final mic = FakeMicrophone()..granted = false;
      final store = MemoryVoiceStore();
      final recorder = VoiceRecorder(
        store: store,
        microphone: mic,
        available: true,
      );
      addTearDown(recorder.dispose);
      await recorder.start();
      expect(mic.starts, 0);
      expect(recorder.recording, false);
      expect(store.items, isEmpty);
      expect(recorder.error, isNotNull);
    },
  );
  test('Permission dialog inactive event does not immediately stop a new recording', () async {
    final mic = FakeMicrophone()..permissionResult = Completer<bool>();
    final recorder = VoiceRecorder(
      store: MemoryVoiceStore(),
      microphone: mic,
      available: true,
    );
    addTearDown(recorder.dispose);
    final starting = recorder.start();
    recorder.didChangeAppLifecycleState(AppLifecycleState.inactive);
    mic.permissionResult!.complete(true);
    await starting;
    expect(recorder.recording, true);
    expect(mic.stops, 0);
    await recorder.stop();
  });
  test(
    'Ten-minute limit stops once and persists a clip without real-time waiting',
    () async {
      var now = Duration.zero;
      final mic = FakeMicrophone();
      final store = MemoryVoiceStore();
      final recorder = VoiceRecorder(
        store: store,
        microphone: mic,
        available: true,
        now: () => now,
      );
      addTearDown(recorder.dispose);
      await recorder.start();
      now = const Duration(minutes: 9, seconds: 59);
      recorder.checkLimit();
      expect(recorder.recording, true);
      now = const Duration(minutes: 10);
      recorder.checkLimit();
      await recorder.stop();
      expect(mic.stops, 1);
      expect(recorder.recording, false);
      expect(store.items.single.duration, VoiceRecorder.limit);
    },
  );
  test(
    'App background stops and persists; failed stop remains retryable',
    () async {
      final mic = FakeMicrophone()..failStop = true;
      final store = MemoryVoiceStore();
      final recorder = VoiceRecorder(
        store: store,
        microphone: mic,
        available: true,
      );
      addTearDown(recorder.dispose);
      await recorder.start();
      await recorder.stop();
      expect(recorder.recording, true);
      expect(store.items, isEmpty);
      mic.failStop = false;
      recorder.didChangeAppLifecycleState(AppLifecycleState.paused);
      await recorder.stop();
      expect(recorder.recording, false);
      expect(store.finished, 1);
    },
  );
  test(
    'Native storage persists, reopens, renames and recovers orphan files',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'suflyor-store-test-',
      );
      addTearDown(() => directory.delete(recursive: true));
      final store = DeviceVoiceStore(directory: () async => directory);
      final path = await store.draftPath(VoiceFormat.ogg);
      await File(path)
          .writeAsBytes('OggS OpusHead synthetic local fixture'.codeUnits);
      final clip = await store.finish(
        path,
        VoiceFormat.ogg,
        const Duration(seconds: 4),
      );
      await store.rename(clip, 'nutq1.m4a');
      final reopened = DeviceVoiceStore(directory: () async => directory);
      final items = await reopened.load();
      expect(items.single.exportName, 'nutq1.ogg');
      expect(items.single.recovered, false);
      final orphan = File('${directory.path}/orphan.m4a');
      await orphan.writeAsBytes('0000ftypM4A '.codeUnits);
      expect((await reopened.load()).where((c) => c.recovered), hasLength(1));
      final bad = await store.draftPath(VoiceFormat.m4a);
      await File(bad).writeAsString('OggS wrong container');
      await expectLater(
        store.finish(bad, VoiceFormat.m4a, Duration.zero),
        throwsFormatException,
      );
      expect(await File(bad).exists(), true);
    },
  );
  testWidgets(
    'Editor limits text, counts characters and enables open only for actual text',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(600, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final mic = FakeMicrophone();
      final recorder = VoiceRecorder(
        store: MemoryVoiceStore(),
        microphone: mic,
        available: true,
      );
      addTearDown(recorder.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: appTheme(),
          home: TeleprompterPage(recorder: recorder),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('0 / 2000'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(find.byKey(const ValueKey('open-prompter')))
            .onPressed,
        isNull,
      );
      await tester.enterText(
        find.byKey(const ValueKey('prompter-input')),
        'a' * 2100,
      );
      await tester.pump();
      expect(find.text('2000 / 2000'), findsOneWidget);
      expect(mic.permissions, 0);
      await tester.ensureVisible(find.text('Tozalash'));
      await tester.tap(find.text('Tozalash'));
      await tester.pump();
      expect(find.text('0 / 2000'), findsOneWidget);
    },
  );
  for (final direction in PromptDirection.values) {
    testWidgets(
      'Live ${direction.name}: play pause seek drag and audio stay independent',
      (tester) async {
        final mic = FakeMicrophone();
        final recorder = VoiceRecorder(
          store: MemoryVoiceStore(),
          microphone: mic,
          available: true,
        );
        addTearDown(recorder.dispose);
        await tester.pumpWidget(
          MaterialApp(
            home: PromptScreen(
              text: List.filled(60, 'Yana bir qadam.').join(' '),
              settings: PromptSettings(direction: direction),
              recorder: recorder,
              keepAwake: (_) async {},
            ),
          ),
        );
        await tester.pumpAndSettle();
        final scroller = tester.widget<SingleChildScrollView>(
          find.byKey(const ValueKey('prompt-scroll')),
        );
        final control = scroller.controller!;
        final before = control.offset;
        await tester.tap(find.byTooltip('Boshlash'));
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pump(const Duration(milliseconds: 100));
        expect((control.offset - before) * direction.sign, greaterThan(0));
        await tester.tap(find.byTooltip('Pauza'));
        await tester.pump();
        final paused = control.offset;
        await tester.pump(const Duration(seconds: 1));
        expect(control.offset, paused);
        await tester.tap(find.byKey(const ValueKey('record-toggle')));
        await tester.pumpAndSettle();
        expect(recorder.recording, true);
        await tester.tap(find.byTooltip('Tezlikni oshirish'));
        await tester.pump();
        expect(recorder.recording, true);
        await tester.tap(find.byTooltip('5 soniya oldinga'));
        await tester.pump();
        expect(control.offset, isNot(paused));
        final moved = control.offset;
        await tester.drag(
          find.byKey(const ValueKey('prompt-scroll')),
          direction.axis == Axis.vertical
              ? const Offset(0, 120)
              : const Offset(120, 0),
        );
        await tester.pumpAndSettle();
        expect(control.offset, isNot(moved));
        expect(recorder.recording, true);
        await recorder.stop();
        expect(mic.stops, 1);
        expect(tester.takeException(), isNull);
      },
    );
  }
  testWidgets(
    'Library uses real-format export names and explicit share actions',
    (tester) async {
      final store = MemoryVoiceStore();
      await store.finish(
        '/local/nutq.ogg',
        VoiceFormat.ogg,
        const Duration(seconds: 3),
      );
      final recorder = VoiceRecorder(
        store: store,
        microphone: FakeMicrophone(),
        available: true,
      );
      addTearDown(recorder.dispose);
      await recorder.load();
      final actions = FakeActions();
      await tester.pumpWidget(
        MaterialApp(
          theme: appTheme(),
          home: Scaffold(
            body: VoiceLibrary(recorder: recorder, actions: actions),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Faylga saqlash'));
      await tester.pumpAndSettle();
      expect(actions.exports, 1);
      expect(actions.shares, 0);
      await tester.tap(find.text('Ulashish'));
      await tester.pumpAndSettle();
      expect(actions.shares, 1);
      await tester.tap(find.text('Nomlash'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Nutq2.m4a');
      await tester.tap(find.text('Saqlash'));
      await tester.pumpAndSettle();
      expect(recorder.clips.single.exportName, 'Nutq2.ogg');
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'Exit during recording confirms, saves and returns to the editor',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(600, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final microphone = FakeMicrophone();
      final store = MemoryVoiceStore();
      final recorder = VoiceRecorder(
        store: store,
        microphone: microphone,
        available: true,
      );
      addTearDown(recorder.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: appTheme(),
          home: TeleprompterPage(recorder: recorder),
        ),
      );
      await tester.enterText(
        find.byKey(const ValueKey('prompter-input')),
        'Nutq matni',
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('open-prompter')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('record-toggle')));
      await tester.pumpAndSettle();
      expect(recorder.recording, true);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Yozuv davom etmoqda'), findsOneWidget);
      await tester.tap(find.text('Davom etish'));
      await tester.pumpAndSettle();
      expect(recorder.recording, true);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.text('To‘xtatib chiqish'));
      await tester.pumpAndSettle();
      expect(find.byType(PromptScreen), findsNothing);
      expect(store.finished, 1);
      expect(find.byType(TeleprompterPage), findsOneWidget);
      expect(recorder.recording, false);
    },
  );
  for (final size in [
    const Size(320, 700),
    const Size(390, 844),
    const Size(768, 1024),
    const Size(844, 390),
  ]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('Prompt fits $size / text $scale and releases wake lock', (
        tester,
      ) async {
        await tester.binding.setSurfaceSize(size);
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final awake = <bool>[];
        final recorder = VoiceRecorder(
          store: MemoryVoiceStore(),
          microphone: FakeMicrophone(),
          available: true,
        );
        addTearDown(recorder.dispose);
        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: PromptScreen(
              text: 'Yana bir qadam. ' * 50,
              settings: const PromptSettings(fontSize: 240),
              recorder: recorder,
              keepAwake: (value) async {
                awake.add(value);
              },
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(awake, contains(true));
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
        expect(awake.last, false);
      });
    }
  }
  testWidgets(
    'Active audio cannot be played or exported as an unfinished library clip',
    (tester) async {
      final recorder = VoiceRecorder(
        store: MemoryVoiceStore(),
        microphone: FakeMicrophone(),
        available: true,
      );
      addTearDown(recorder.dispose);
      await recorder.start();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showVoiceLibrary(context, recorder),
                child: const Text('Yozuvlar'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Yozuvlar'));
      await tester.pumpAndSettle();
      expect(find.text('Avval ovoz yozishni to‘xtating.'), findsOneWidget);
      expect(find.byType(VoiceLibrary), findsNothing);
      expect(recorder.recording, true);
      await recorder.stop();
    },
  );
}
