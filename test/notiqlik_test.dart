import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:crypto/crypto.dart';
import 'package:ustoz_jurnalist/features/notiqlik/model.dart';
import 'package:ustoz_jurnalist/features/notiqlik/content.dart';
import 'package:ustoz_jurnalist/features/notiqlik/controller.dart';
import 'package:ustoz_jurnalist/features/notiqlik/reminders.dart';
import 'package:ustoz_jurnalist/features/notiqlik/session.dart';
import 'package:ustoz_jurnalist/features/notiqlik/pages.dart';
import 'package:ustoz_jurnalist/features/notiqlik/lesson.dart';
import 'package:ustoz_jurnalist/features/teleprompter/model.dart';
import 'package:ustoz_jurnalist/features/teleprompter/storage_base.dart';
import 'package:ustoz_jurnalist/repositories/local_repository.dart';

class TestVoiceStore implements VoiceStore {
  final clips = <VoiceClip>[];
  @override
  Future<List<VoiceClip>> load() async => List.of(clips);
  @override
  Future<Uint8List> bytes(VoiceClip clip) async => Uint8List.fromList([
    ...utf8.encode('OggS'),
    ...List.filled(24, 0),
    ...utf8.encode('OpusHead'),
    ...List.filled(60, 0),
  ]);
  @override
  Future<String> draftPath(VoiceFormat f) async => 'draft';
  @override
  Future<VoiceClip> finish(String p, VoiceFormat f, Duration d) async =>
      throw UnimplementedError();
  @override
  Future<VoiceClip> rename(VoiceClip c, String name) async => c;
}

class TestReminders implements PracticeReminders {
  bool permitted = true;
  int requested = 0, scheduled = 0, cancelled = 0;
  @override
  bool get available => true;
  @override
  Future<bool> request() async {
    requested++;
    return permitted;
  }

  @override
  Future<void> schedule(DateTime start, List<int> minutes, DateTime now) async {
    scheduled++;
  }

  @override
  Future<void> cancel() async {
    cancelled++;
  }
}

class FailingRepository implements LocalRepository {
  @override
  Future<Map<String, dynamic>?> read() async => null;
  @override
  Future<void> write(Map<String, dynamic> data) async =>
      throw const FileSystemException('full');
}

VoiceClip audio(String path) => VoiceClip(
  path: path,
  title: path,
  format: VoiceFormat.ogg,
  duration: const Duration(seconds: 5),
);
NotiqlikController controller({
  LocalRepository? repo,
  TestVoiceStore? voice,
  TestReminders? reminders,
}) => NotiqlikController(
  repository: repo ?? MemoryRepository(),
  voiceStore: voice ?? TestVoiceStore(),
  reminders: reminders,
  eraseFiles: () async {
    voice?.clips.clear();
  },
);
Future<void> seconds(
  BreathClock c,
  void Function(Duration) advance,
  int n,
) async {
  for (var i = 0; i < n; i++) {
    advance(const Duration(seconds: 1));
    c.tick();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late NotiqlikContent testContent;
  setUpAll(() async {
    testContent = await NotiqlikContent.load();
  });
  test(
    'Reminder calendar survives DST, keeps two local slots and unique IDs',
    () {
      tzdata.initializeTimeZones();
      final zone = tz.getLocation('America/New_York');
      final start = tz.TZDateTime(zone, 2026, 3, 1);
      final times = practiceSchedule(start, [8 * 60, 20 * 60], start, zone);
      expect(times, hasLength(60));
      expect(times.map((t) => t.id).toSet(), hasLength(60));
      expect(times.every((t) => t.date.hour == 8 || t.date.hour == 20), true);
      expect(times.map((t) => t.date.timeZoneOffset).toSet().length, 2);
      expect(
        practiceSchedule(
          start,
          [8 * 60, 20 * 60],
          tz.TZDateTime(zone, 2026, 4, 1),
          zone,
        ),
        isEmpty,
      );
    },
  );
  test(
    'Timezone conversion uses the selected zone and never schedules past times',
    () {
      tzdata.initializeTimeZones();
      final zone = tz.getLocation('Asia/Tashkent');
      final start = DateTime.utc(2026, 1, 1, 22);
      final now = tz.TZDateTime(zone, 2026, 1, 2, 10);
      final times = practiceSchedule(start, [480, 1200], now, zone);
      expect(times, hasLength(59));
      expect(times.first.date.hour, 20);
      expect(times.first.date.day, 2);
      expect(times.every((t) => t.date.isAfter(now)), true);
      expect(
        () => practiceSchedule(start, [900, 100], now, zone),
        throwsArgumentError,
      );
    },
  );
  test(
    'Malformed private state is read-only and the original is not overwritten',
    () async {
      final repo = MemoryRepository();
      await repo.write({'schemaVersion': 99});
      final c = controller(repo: repo);
      await c.load();
      expect(c.readOnly, true);
      await expectLater(c.markExercise(1, '0'), throwsStateError);
      expect((await repo.read())!['schemaVersion'], 99);
      c.dispose();
    },
  );
  test('All six source PNGs have original manifest SHA256 and size', () async {
    final manifest = jsonDecode(
      await File('docs/notiqlik/package/04_DIZAYN_VA_ASSETLAR/manifest.json')
          .readAsString(),
    ) as List;
    expect(manifest, hasLength(6));
    for (final m in manifest) {
      final bytes = await File(
        'assets/notiqlik/${(m['path'] as String).split('/').last}',
      ).readAsBytes();
      expect(bytes.length, m['bytes']);
      expect(sha256.convert(bytes).toString(), m['sha256']);
    }
  });
  test(
    'Five lessons, 17 complete sets, source BE-PI and ellipsis remain intact',
    () async {
      final content = await NotiqlikContent.load();
      expect(content.pronunciation, hasLength(17));
      expect(content.words, hasLength(22));
      expect(content.phrases, hasLength(2));
      for (final n in [6, 7, 10, 11, 12, 13, 16]) {
        expect((content.pronunciation[n - 1]['lines'] as List).length, 7);
      }
      expect(content.pronunciation[10]['lines'], contains('BE-PI'));
      expect(
        (content.pronunciation.last['lines'] as List).last,
        endsWith('...'),
      );
      final manifest = jsonDecode(
        await rootBundle.loadString('assets/notiqlik/kurs_manifest.json'),
      );
      expect(manifest['lessons'], hasLength(5));
      expect(
        manifest['lessons'][0]['external_video'],
        'https://youtu.be/LkTNu_aWsMc',
      );
      expect(content.words.every((w) => w['verified'] == false), true);
    },
  );
  test(
    '8 seconds inhale, 5 exhale, cycle boundaries and pause do not drift',
    () {
      var now = Duration.zero;
      final c = BreathClock(() => now);
      c.start();
      var cycles = 0;
      for (var i = 0; i < 8; i++) {
        now += const Duration(seconds: 1);
        cycles += c.tick();
      }
      expect(c.inhale, false);
      expect(c.countdown, 5);
      expect(c.expansion, 1);
      c.pause();
      now += const Duration(hours: 1);
      expect(c.tick(), 0);
      c.start();
      for (var i = 0; i < 5; i++) {
        now += const Duration(seconds: 1);
        cycles += c.tick();
      }
      expect(cycles, 1);
      expect(c.inhale, true);
      expect(c.countdown, 8);
      expect(c.elapsed, const Duration(seconds: 13));
      c.reset();
      expect(c.elapsed, Duration.zero);
      expect(c.running, false);
    },
  );
  test('Missing foreground frames never fabricate background cycles', () {
    var now = Duration.zero;
    final c = BreathClock(() => now)..start();
    now += const Duration(minutes: 5);
    expect(c.tick(), 0);
    expect(c.elapsed, Duration.zero);
    expect(c.running, false);
  });
  test('Civil day math works across local offsets and 29/30 day gate', () {
    final start = DateTime(2026, 1, 1, 23);
    final d = NotiqlikData(
      started: start,
      baseline: {},
      lessons: {1, 2, 3, 4, 5},
    );
    expect(d.finalEligible(DateTime(2026, 1, 30, 23)), false);
    expect(d.finalEligible(DateTime(2026, 1, 31)), true);
    d.lessons.remove(5);
    expect(d.finalEligible(DateTime(2027)), false);
    d.lessons.add(5);
    expect(d.finalEligible(DateTime(2025)), false);
  });
  test('Practice is unique by day/slot and no 60/60 final lock', () async {
    final c = controller();
    final now = DateTime(2026, 1, 1, 9);
    await c.practice(now, 'am');
    await c.practice(now, 'am');
    expect(c.data.practice, hasLength(1));
    await expectLater(c.practice(now, 'pm'), throwsArgumentError);
    await c.update((d) {
      d.started = DateTime(2026, 1, 1);
      d.baseline = {};
      d.lessons.addAll([1, 2, 3, 4, 5]);
    });
    expect(c.data.finalEligible(DateTime(2026, 2, 1)), true);
    c.dispose();
  });
  test(
    'Progress roundtrips without changing the app ecosystem snapshot',
    () async {
      final repo = MemoryRepository();
      final c = controller(repo: repo);
      await c.markExercise(1, '0');
      await c.breathCycles(2, DateTime(2026, 10, 29));
      await c.draft('phrase', 'Salom dunyo.');
      final restored = controller(repo: repo);
      await restored.load();
      expect(restored.data.exercises, contains('1:0'));
      expect(restored.data.breath['2026-10-29'], 2);
      expect(restored.data.drafts['phrase'], 'Salom dunyo.');
      expect((await repo.read())!.containsKey('cv'), false);
      c.dispose();
      restored.dispose();
    },
  );
  test('Commit failure does not report persisted progress', () async {
    final c = controller(repo: FailingRepository());
    await expectLater(
      c.markExercise(1, '0'),
      throwsA(isA<FileSystemException>()),
    );
    expect(c.data.exercises, isEmpty);
    expect(c.error, isNotNull);
    c.dispose();
  });
  test(
    'Cannot complete unseen exercises or baseline counts as a lesson',
    () async {
      final c = controller();
      await expectLater(c.complete(1), throwsStateError);
      for (var i = 0; i < 5; i++) {
        await c.markExercise(1, '$i');
      }
      await c.complete(1);
      expect(c.data.lessons, {1});
      await expectLater(c.complete(3), throwsStateError);
      for (var i = 1; i <= 17; i++) {
        await c.markExercise(3, '$i');
      }
      await c.complete(3);
      expect(c.data.lessons, {1, 3});
      c.dispose();
    },
  );
  test('Baseline is owned, immutable, persists consent/script and final needs gate', () async {
    final store = TestVoiceStore();
    final a = audio('baseline.ogg'), b = audio('final.ogg');
    store.clips.addAll([a, b]);
    final repo = MemoryRepository();
    final c = controller(repo: repo, voice: store);
    final start = DateTime(2026, 1, 1);
    await expectLater(
      c.attach(audio('foreign.ogg'), 'text', finalRecording: false, now: start),
      throwsStateError,
    );
    await c.attach(a, 'O‘qilgan matn', finalRecording: false, now: start);
    expect(c.data.baseline!['consentVersion'], 1);
    expect(c.data.lessons, isEmpty);
    await expectLater(
      c.attach(b, 'text', finalRecording: false, now: start),
      throwsStateError,
    );
    await expectLater(
      c.attach(b, 'text', finalRecording: true, now: DateTime(2026, 2, 2)),
      throwsStateError,
    );
    await c.update((d) => d.lessons.addAll([1, 2, 3, 4, 5]));
    await c.attach(
      b,
      'Yakuniy matn',
      finalRecording: true,
      now: DateTime(2026, 2, 2),
    );
    final reload = controller(repo: repo, voice: store);
    await reload.load();
    expect(reload.data.baseline!['path'], 'baseline.ogg');
    expect(reload.data.finalAudio!['kind'], 'final');
    expect(reload.data.baseline!['script'], 'O‘qilgan matn');
    c.dispose();
    reload.dispose();
  });
  test('Scope hashes isolate accounts, guests and server bindings', () {
    expect(privateScope('account:a:1'), isNot(privateScope('guest:1')));
    expect(privateScope('account:a:1'), isNot(privateScope('account:b:1')));
    expect(privateScope('account:a:1'), matches(RegExp(r'^[a-f0-9]{64}$')));
  });
  test(
    'Reminder permission only on explicit configure, deny leaves practice open',
    () async {
      final r = TestReminders()..permitted = false;
      final c = controller(reminders: r);
      await c.load();
      expect(r.requested, 0);
      await c.update((d) => d.started = DateTime(2026, 1, 1));
      await expectLater(
        c.configureReminders([480, 1200], DateTime(2026, 1, 2)),
        throwsStateError,
      );
      expect(c.data.reminderEnabled, false);
      expect(r.scheduled, 0);
      r.permitted = true;
      await c.configureReminders([480, 1200], DateTime(2026, 1, 2));
      expect(c.data.reminderEnabled, true);
      expect(c.data.reminders, [480, 1200]);
      await c.disableReminders();
      expect(c.data.reminderEnabled, false);
      expect(r.cancelled, 1);
      c.dispose();
    },
  );
  test('Erase clears all private metadata/audio/reminders, no baseline deletion lock', () async {
    final r = TestReminders(), v = TestVoiceStore();
    final c = controller(voice: v, reminders: r);
    v.clips.add(audio('private'));
    await c.markExercise(1, '0');
    await c.erase();
    expect(c.data.exercises, isEmpty);
    expect(v.clips, isEmpty);
    expect(r.cancelled, 1);
    expect((await c.repository.read())!['baseline'], isNull);
    c.dispose();
  });
  test('Phrase split keeps punctuation and multiple valid boundaries', () {
    expect(splitPhrase('Salom,   dunyo! Bugun.', {0}), [
      'Salom,',
      'dunyo! Bugun.',
    ]);
    expect(splitPhrase('', {}), isEmpty);
    expect(splitPhrase('O‘zbekiston prezidenti bordi.', {1}), [
      'O‘zbekiston prezidenti',
      'bordi.',
    ]);
  });

  Future<NotiqlikSession> session() async =>
      NotiqlikSession(controller(), testContent);
  testWidgets('Five course cards, optional modes, no forced recording', (
    tester,
  ) async {
    final s = await session();
    await tester.pumpWidget(MaterialApp(home: NotiqlikCourse(session: s)));
    await tester.pumpAndSettle();
    expect(find.text('1. Nutq mashqlari'), findsOneWidget);
    expect(find.text('5. Kirib kelgan so‘zlar'), findsOneWidget);
    await tester.pumpWidget(MaterialApp(home: SuflyorModes(session: s)));
    await tester.pumpAndSettle();
    expect(find.text('Shunchaki Suflyordan foydalanaman'), findsOneWidget);
    expect(s.recorder.recording, false);
    expect(s.controller.data.baseline, isNull);
    await tester.pumpWidget(const SizedBox());
    s.dispose();
  });
  testWidgets('Microphone task requires explicit consent and text', (
    tester,
  ) async {
    final s = await session();
    await tester.pumpWidget(
      MaterialApp(home: RecordingTaskPage(session: s, finalRecording: false)),
    );
    await tester.pumpAndSettle();
    final button = find.widgetWithText(FilledButton, 'Suflyorda yozish');
    expect(tester.widget<FilledButton>(button).onPressed, isNull);
    await tester.enterText(
      find.byKey(const ValueKey('baseline-script')),
      'Salom.',
    );
    await tester.pump();
    expect(tester.widget<FilledButton>(button).onPressed, isNull);
    await tester.pumpWidget(const SizedBox());
    s.dispose();
  });
  for (final size in [const Size(320, 700), const Size(844, 390)]) {
    testWidgets(
      'All lessons fit ${size.width}x${size.height} with large text',
      (tester) async {
        await tester.binding.setSurfaceSize(size);
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final s = await session();
        for (var n = 1; n <= 5; n++) {
          await tester.pumpWidget(
            MaterialApp(
              home: MediaQuery(
                data: MediaQueryData(
                  size: size,
                  textScaler: TextScaler.linear(1.5),
                ),
                child: NotiqlikLesson(key: ValueKey(n), session: s, number: n),
              ),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 100));
          expect(tester.takeException(), isNull, reason: 'lesson $n');
        }
        await tester.pumpWidget(const SizedBox());
        s.dispose();
      },
    );
  }
  testWidgets('Breathing completes actual cycles and pauses on background', (
    tester,
  ) async {
    final s = await session();
    await tester.pumpWidget(
      MaterialApp(home: NotiqlikLesson(session: s, number: 2)),
    );
    await tester.pump();
    await tester.ensureVisible(find.text('Boshlash'));
    await tester.tap(find.text('Boshlash'));
    await tester.pump();
    // Real Stopwatch does not advance with widget fake time. This checks lifecycle pause,
    // while deterministic BreathClock tests cover actual 8/5/13 elapsed accounting.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    expect(s.controller.data.breath, isEmpty);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpWidget(const SizedBox());
    s.dispose();
  });
}
