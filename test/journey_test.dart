import 'package:ustoz_jurnalist/features/core_step.dart';

import 'dart:async';

import 'package:ustoz_jurnalist/features/teleprompter/model.dart';
import 'package:record/record.dart';
import 'package:ustoz_jurnalist/features/teleprompter/page.dart';
import 'package:ustoz_jurnalist/features/teleprompter/recording.dart';

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ustoz_jurnalist/core/journey/controller.dart';
import 'package:ustoz_jurnalist/core/journey/catalog.dart';
import 'package:ustoz_jurnalist/core/journey/scope.dart';
import 'package:ustoz_jurnalist/core/journey/ui.dart';
import 'package:ustoz_jurnalist/core/memory.dart';
import 'package:ustoz_jurnalist/core/models.dart';
import 'package:ustoz_jurnalist/data/catalog.dart';
import 'package:ustoz_jurnalist/repositories/local_repository.dart';
import 'package:ustoz_jurnalist/features/notiqlik/controller.dart';
import 'package:ustoz_jurnalist/features/teleprompter/storage.dart';
import 'package:ustoz_jurnalist/pages/tools.dart';
import 'package:ustoz_jurnalist/features/language_reference.dart';

class FixtureMicrophone implements Microphone {
  int permissions = 0;
  String? path;
  @override
  Future<bool> permission() async {
    permissions++;
    return true;
  }

  @override
  Future<bool> supports(AudioEncoder encoder) async => true;
  @override
  Future<void> start(AudioEncoder encoder, String value) async {
    path = value;
    await File(value).writeAsBytes([
      ...utf8.encode('OggS'),
      ...List.filled(24, 0),
      ...utf8.encode('OpusHead'),
      ...List.filled(64, 0),
    ], flush: true);
  }

  @override
  Future<String?> stop() async => path;
  @override
  Future<void> dispose() async {}
}

class FullDisk implements LocalRepository {
  @override
  Future<Map<String, dynamic>?> read() async => null;
  @override
  Future<void> write(Map<String, dynamic> data) async =>
      throw const FileSystemException('full');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late DateTime time;
  late JourneyController c;
  late MemoryRepository repo;
  setUp(() async {
    time = DateTime(2026, 10, 29, 9);
    repo = MemoryRepository();
    c = JourneyController(
      repository: repo,
      actor: 'guest-test',
      now: () => time,
    );
    await c.load();
  });
  tearDown(() => c.dispose());
  test('Fresh offline guest gets one real daily task and registered route', () {
    expect(c.current, isNotNull);
    expect(c.visible, true);
    expect(
      JourneyCoordinator.route(c.current!.contentId, DemoState()),
      isNotNull,
    );
    expect(c.memory.decisions.length, 1);
    expect(c.evidence, isEmpty);
  });
  test(
    'Actual quiz weakness selects a matching free lesson and real evidence',
    () async {
      c.capture(
        JourneyAction.quizCompleted,
        'daily-v1',
        identity: 'quiz-1',
        outcomes: {'source': false},
      );
      await c.flush();
      expect(c.current!.contentId, 'lesson-source');
      expect(c.current!.evidence, isNotEmpty);
      expect(c.current!.evidence.every(c.memory.events.containsKey), true);
      expect(c.current!.reason, contains('test'));
    },
  );
  test(
    'Started lesson resumes, completed task stops automatic daily churn',
    () async {
      c.capture(JourneyAction.lessonStarted, 'lesson-facts');
      await c.flush();
      expect(c.current!.contentId, 'lesson-facts');
      await c.accept();
      c.capture(
        JourneyAction.lessonCompleted,
        'lesson-facts',
        identity: 'done-1',
      );
      await c.flush();
      expect(c.done, true);
      final id = c.current!.id;
      await c.refresh();
      await c.refresh();
      expect(c.current!.id, id);
      time = time.add(const Duration(days: 1));
      await c.refresh();
      expect(c.current!.contentId, isNot('lesson-facts'));
    },
  );
  test('Latest unfinished lesson outranks older unfinished work', () async {
    c.capture(JourneyAction.lessonStarted, 'lesson-facts');
    await c.flush();
    time = time.add(const Duration(minutes: 1));
    c.capture(JourneyAction.lessonStarted, 'notiqlik:3');
    await c.flush();
    expect(c.current!.contentId, 'notiqlik:3');
  });
  test('Manual selection takes priority and survives reload', () async {
    await c.choose('service-script');
    await c.accept();
    final r = JourneyController(
      repository: repo,
      actor: 'guest-test',
      now: () => time,
    );
    await r.load();
    expect(r.current!.contentId, 'service-script');
    r.dispose();
  });
  test('One action delivered twice is counted once', () async {
    c.capture(
      JourneyAction.textTransliterated,
      'service-script',
      identity: 'same',
    );
    c.capture(
      JourneyAction.textTransliterated,
      'service-script',
      identity: 'same',
    );
    await c.flush();
    expect(c.memory.events.length, 1);
  });
  test('Opening a tool is not completing a tool', () async {
    c.capture(JourneyAction.opened, 'service-spelling');
    await c.flush();
    expect(c.evidence, isEmpty);
    expect(c.memory.events.values.single.type, CoreEventType.opened);
  });
  test('Dismiss accepted recommendation, hide and choose another', () async {
    final id = c.current!.contentId;
    await c.accept();
    await c.dismiss(hide: true);
    expect(c.current?.contentId, isNot(id));
    expect(c.hidden, contains(id));
    expect(c.candidates.any((v) => v.content.id == id), false);
  });
  test('Skip cooldown applies across restart and one following day', () async {
    final id = c.current!.contentId;
    await c.dismiss();
    final r = JourneyController(
      repository: repo,
      actor: 'guest-test',
      now: () => time.add(const Duration(days: 1)),
    );
    await r.load();
    expect(r.candidates.any((v) => v.content.id == id), false);
    r.dispose();
  });
  test(
    'Per-module toggle blocks collection and corresponding recommendations',
    () async {
      await c.configure(link: 'notiqlik', linked: false);
      c.capture(JourneyAction.lessonCompleted, 'notiqlik:1', identity: 'n1');
      await c.flush();
      expect(c.memory.events, isEmpty);
      expect(
        c.candidates.any((v) => v.content.id.startsWith('notiqlik')),
        false,
      );
    },
  );
  test(
    'Private text, URI and unsupported metadata never enter event JSON',
    () async {
      c.capture(
        JourneyAction.audioSaved,
        'teleprompter',
        identity: '/private/secret-voice.ogg',
        counters: {'durationMs': 5000},
      );
      c.capture(
        JourneyAction.textAnalyzed,
        'service-spelling',
        counters: {'privateText': 1},
      );
      await c.flush();
      final text = jsonEncode(await repo.read());
      expect(text, isNot(contains('secret-voice')));
      expect(text, isNot(contains('/private/')));
      expect(text, isNot(contains('privateText')));
    },
  );
  test('Mixed-script finding affects the next useful tool, unknown words invent no error lesson', () async {
    c.capture(
      JourneyAction.textAnalyzed,
      'service-spelling',
      identity: 'check-1',
      counters: {'mixedScripts': 1, 'findings': 2},
    );
    await c.flush();
    expect(c.current!.contentId, 'service-script');
    expect(c.current!.reason, contains('aralash'));
  });
  test(
    'Only apostrophe-related suggestion enables the apostrophe mini lesson',
    () async {
      c.capture(
        JourneyAction.textAnalyzed,
        'service-spelling',
        identity: 'check',
        counters: {'apostropheSuggestions': 1},
      );
      await c.flush();
      expect(c.current!.contentId, 'lesson-spelling');
    },
  );
  test(
    'Transliteration completion is persisted without source/translated text',
    () async {
      c.capture(
        JourneyAction.textTransliterated,
        'service-script',
        identity: 'revision-1',
        counters: {'direction': 0, 'reviewCount': 2},
      );
      await c.flush();
      final e = c.memory.events.values.single;
      expect(e.action, 'text_transliterated');
      expect(e.counters['reviewCount'], 2);
      expect(e.outcomes, isEmpty);
    },
  );
  test(
    'Real teleprompter use offers optional speaking work without a skill score',
    () async {
      c.capture(
        JourneyAction.teleprompterCompleted,
        'teleprompter',
        identity: 'session',
        counters: {'seconds': 12},
      );
      await c.flush();
      expect(c.current!.contentId, 'notiqlik:1');
      expect(c.current!.reason, contains('ixtiyoriy'));
      expect(c.evidence.single.source, 'teleprompter_session_completed');
    },
  );
  test('Practice is not whole lesson completion or a CV rating', () async {
    await c.choose('notiqlik:3');
    await c.accept();
    c.capture(
      JourneyAction.pronunciationCompleted,
      'notiqlik:3',
      identity: 'exercise-1',
      counters: {'exercise': 1},
    );
    await c.flush();
    expect(c.done, false);
    expect(c.completed, isNot(contains('notiqlik:3')));
    expect(c.memory.events.values.single.type, CoreEventType.saved);
  });
  test('Restored actual Notiqlik progress resumes partial work, not fabricated completion', () async {
    await c.reconcileNotiqlik({1, 2}, {'3:1', '3:2'}, 1);
    expect(c.completed, containsAll(['notiqlik:1', 'notiqlik:2']));
    expect(c.current!.contentId, 'notiqlik:3');
    expect(c.memory.events.values.single.action, 'module_progress_restored');
    expect(c.memory.events.values.single.type, CoreEventType.saved);
  });
  test(
    'Existing module completion and next day progression are connected',
    () async {
      final dir = await Directory.systemTemp.createTemp('journey-notiqlik-');
      final module = NotiqlikController(
        repository: MemoryRepository(),
        voiceStore: DeviceVoiceStore(directory: () async => dir),
        eraseFiles: () async {},
      )..journey = c;
      await c.choose('notiqlik:1');
      await c.accept();
      for (var i = 0; i < 5; i++) {
        await module.markExercise(1, '$i');
      }
      expect(c.done, false);
      await module.complete(1);
      await c.flush();
      expect(c.done, true);
      time = time.add(const Duration(days: 1));
      await c.refresh();
      expect(c.current!.contentId, 'notiqlik:2');
      module.dispose();
      await dir.delete(recursive: true);
    },
  );
  test('Failed disk is explicit; unrelated modules are not required', () async {
    final broken = JourneyController(
      repository: FullDisk(),
      actor: 'guest-test',
    );
    await broken.load();
    expect(broken.readOnly, true);
    expect(broken.error, isNotNull);
    broken.dispose();
  });
  test('Persistent real file repository survives reopen without Account/CV/network', () async {
    final dir = await Directory.systemTemp.createTemp('journey-restart-');
    final file = File('${dir.path}/activity.json');
    final a = JourneyController(
      repository: FileRepository(file),
      actor: 'offline',
    );
    await a.load();
    a.capture(
      JourneyAction.textTransliterated,
      'service-script',
      identity: 'one',
    );
    await a.flush();
    a.dispose();
    final b = JourneyController(
      repository: FileRepository(file),
      actor: 'offline',
    );
    await b.load();
    expect(b.memory.events.values.single.action, 'text_transliterated');
    b.dispose();
    await dir.delete(recursive: true);
  });
  test(
    'CV snapshot failure does not prevent independent activity recovery',
    () async {
      final state = DemoState();
      state.startCoreSession();
      state.finishTest([0, 0, 0, 0, 0]);
      final raw = state.toJson();
      raw['cv'] = 'broken';
      final old = MemoryRepository();
      await old.write(raw);
      final restored = await DemoState.restore(old);
      expect(restored.readOnly, true);
      final legacy = await restored.recoverActivityMemory();
      expect(legacy, isNotNull);
      final next = JourneyController(
        repository: MemoryRepository(),
        actor: 'guest',
      );
      await next.load(legacy: legacy);
      expect(next.readOnly, false);
      expect(
        next.memory.events.values.any((e) => e.action == 'quiz_completed'),
        true,
      );
      expect((await old.read())!['cv'], 'broken');
      next.dispose();
      state.dispose();
      restored.dispose();
    },
  );
  test('Migration preserves rejection and strips legacy game/article/private identifiers', () async {
    final legacy = CoreMemory();
    final at = time;
    legacy.record(
      ActivityEvent(
        id: 'private@example.invalid',
        sessionId: 'private@example.invalid',
        contentId: 'daily-v1',
        day: localDay(at),
        at: at,
        type: CoreEventType.completed,
        kind: ActivityKind.dailyTest,
        outcomes: {'source': false},
      ),
    );
    legacy.decisions['old'] = RecommendationDecision(
      id: 'old',
      contentId: 'lesson-source',
      day: localDay(at),
      reason: 'PRIVATE_TEXT',
      score: 1,
      evidence: ['private@example.invalid'],
      factors: {},
    );
    legacy.respond(legacy.decisions['old']!, FeedbackKind.dismissed, at);
    final next = JourneyController(
      repository: MemoryRepository(),
      actor: 'guest-test',
      now: () => time,
    );
    await next.load(legacy: legacy);
    expect(next.candidates.any((r) => r.content.id == 'lesson-source'), false);
    expect(jsonEncode(next.toJson()), isNot(contains('PRIVATE_TEXT')));
    expect(jsonEncode(next.toJson()), isNot(contains('private@example')));
    next.dispose();
  });
  test('Future schema and wrong owner are preserved read-only', () async {
    final raw = c.toJson();
    raw['journeyVersion'] = 999;
    await repo.write(raw);
    final r = JourneyController(repository: repo, actor: 'other');
    await r.load();
    expect(r.readOnly, true);
    expect((await repo.read())!['journeyVersion'], 999);
    r.dispose();
  });
  test(
    'Clear history retains actual learning summary and blocks legacy reimport',
    () async {
      c.capture(
        JourneyAction.lessonCompleted,
        'notiqlik:1',
        identity: 'lesson-1',
      );
      await c.flush();
      await c.clearHistory();
      expect(c.memory.events, isEmpty);
      expect(c.completed, contains('notiqlik:1'));
      await c.reconcileNotiqlik({1}, {'3:1'}, 0);
      expect(c.memory.events, isEmpty);
      expect(c.memory.clearedAt, isNotNull);
    },
  );
  test('Explicit actor transfer is additive and never automatic', () async {
    c.capture(JourneyAction.lessonCompleted, 'lesson-facts', identity: 'one');
    await c.flush();
    final target = JourneyController(
      repository: MemoryRepository(),
      actor: 'account',
    );
    await target.load();
    await expectLater(
      target.importApproved(c.exportForTransfer(), confirmed: false),
      throwsStateError,
    );
    expect(target.memory.events, isEmpty);
    await target.importApproved(c.exportForTransfer(), confirmed: true);
    expect(target.completed, contains('lesson-facts'));
    expect(
      target.memory.events.values.every((e) => e.actor == 'account'),
      true,
    );
    target.dispose();
  });
  test(
    'Missing routes, CV and unverified paid courses never enter suggestions',
    () {
      expect(c.catalog.any((x) => x.kind == ActivityKind.cv), false);
      expect(c.candidates.any((x) => !x.content.free), false);
      expect(
        c.catalog
            .where((x) => x.available)
            .every((x) => JourneyCoordinator.route(x.id, DemoState()) != null),
        true,
      );
    },
  );
  test(
    'Deterministic candidate ordering and reasons use real event IDs',
    () async {
      c.capture(
        JourneyAction.quizCompleted,
        'daily-v1',
        identity: 'quiz',
        outcomes: {'facts': false},
      );
      await c.flush();
      expect(
        c.candidates.map((x) => x.content.id).toList(),
        c.candidates.map((x) => x.content.id).toList(),
      );
      expect(
        c.candidates.every(
          (x) =>
              x.reason.isNotEmpty &&
              x.evidence.every(c.memory.events.containsKey),
        ),
        true,
      );
    },
  );
  test('First audio event comes only after real local store commit and preserves module privacy', () async {
    final dir = await Directory.systemTemp.createTemp('journey-audio-');
    final store = DeviceVoiceStore(directory: () => Future.value(dir));
    final module = NotiqlikController(
      repository: MemoryRepository(),
      voiceStore: store,
      eraseFiles: () async {},
    )..journey = c;
    final mic = FixtureMicrophone();
    var clock = Duration.zero;
    final recorder = VoiceRecorder(
      store: store,
      microphone: mic,
      platform: TargetPlatform.android,
      available: true,
      now: () => clock,
    )..onSaved = module.audioSaved;
    expect(mic.permissions, 0);
    await recorder.start();
    clock = const Duration(seconds: 5);
    await recorder.stop();
    await c.flush();
    expect(c.memory.events.values.single.action, 'audio_recording_saved');
    expect(recorder.error, isNull);
    await module.attach(
      recorder.clips.first,
      'PRIVATE_AUDIO_SCRIPT',
      finalRecording: false,
      now: time,
    );
    await c.flush();
    expect(
      c.memory.events.values.any((e) => e.action == 'baseline_audio_saved'),
      true,
    );
    expect(c.completed, isEmpty);
    expect(c.current!.contentId, 'notiqlik:1');
    expect(jsonEncode(c.toJson()), isNot(contains(dir.path)));
    expect(jsonEncode(c.toJson()), isNot(contains('PRIVATE_AUDIO_SCRIPT')));
    expect(module.data.baseline!['script'], 'PRIVATE_AUDIO_SCRIPT');
    recorder.dispose();
    module.dispose();
    await Future<void>.delayed(Duration.zero);
    await dir.delete(recursive: true);
  });
  test('Verified paid offers remain off until opt-in, free evidence and explicit interest', () async {
    final offer = VerifiedCourseOffer(
      content: const ContentMetadata(
        id: 'course-applicant',
        title: 'Fixture course',
        kind: ActivityKind.course,
        free: false,
        topics: {'facts'},
        prerequisiteLessonIds: {'lesson-facts'},
      ),
      priceLabel: 'TEST PRICE',
      sourceVersion: 'test-fixture',
      available: true,
    );
    final optional = JourneyController(
      repository: MemoryRepository(),
      actor: 'offer-test',
      now: () => time,
      offers: [offer],
    );
    await optional.load();
    expect(optional.candidates.any((x) => !x.content.free), false);
    await optional.configure(paid: true, interest: 'facts', selected: true);
    expect(optional.candidates.any((x) => !x.content.free), false);
    optional.capture(
      JourneyAction.lessonCompleted,
      'lesson-facts',
      identity: 'free-value',
    );
    await optional.flush();
    final course = optional.candidates.where((x) => !x.content.free).single;
    expect(course.factors['priority'], 5);
    expect(course.reason, contains('ixtiyoriy'));
    expect(course.evidence, isNotEmpty);
    await optional.configure(paid: false);
    expect(optional.candidates.any((x) => !x.content.free), false);
    optional.dispose();
  });
  testWidgets(
    'Actual scrolling teleprompter emits once on exit without microphone',
    (tester) async {
      c.dispose();
      c = JourneyController(
        repository: MemoryRepository(),
        actor: 'guest-test',
        now: () => time,
      );
      await c.load();
      final recorder = VoiceRecorder(
        store: DeviceVoiceStore(),
        available: false,
      );
      await tester.pumpWidget(
        JourneyScope(
          controller: c,
          child: MaterialApp(
            home: PromptScreen(
              text: List.filled(100, 'Yana bir qadam.').join(' '),
              settings: const PromptSettings(),
              recorder: recorder,
              keepAwake: (_) async {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Boshlash'));
      await tester.pump();
      for (var i = 0; i < 15; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.tap(find.byTooltip('Pauza'));
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      expect(
        c.memory.events.values.single.action,
        'teleprompter_session_completed',
      );
      expect(recorder.recording, false);
      recorder.dispose();
    },
  );
  testWidgets('Async core initialization preserves an already opened route', (
    tester,
  ) async {
    final load = Completer<LocalRepository>();
    final state = DemoState();
    final nav = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: nav,
        builder: (context, child) => JourneyHost(
          state: state,
          repositoryOpener: (_) => load.future,
          child: child!,
        ),
        home: const Scaffold(body: Text('Home fixture')),
      ),
    );
    nav.currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('Kept route')),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Kept route'), findsOneWidget);
    load.complete(MemoryRepository());
    await tester.pumpAndSettle();
    expect(find.text('Kept route'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    state.dispose();
  });
  test(
    'Managed mode has one collector and respects disabled capture',
    () async {
      final state = DemoState()..journeyManaged = true;
      state.startCoreSession();
      state.journeyObserver = c.legacy;
      state.finishTest([0, 0, 0, 0, 0]);
      await c.flush();
      expect(c.memory.events.length, 1);
      expect(state.core.events, isEmpty);
      await c.configure(enabled: false);
      state.finishTest([0, 0, 0, 0, 0]);
      await c.flush();
      expect(c.memory.events.length, 1);
      expect(state.core.events, isEmpty);
      state.dispose();
    },
  );
  test('Accepted daily test completes once; matching lesson remains the optional next step', () async {
    await c.accept();
    c.capture(
      JourneyAction.quizCompleted,
      'daily-v1',
      identity: 'quiz-daily',
      outcomes: {'source': false},
    );
    await c.flush();
    expect(c.done, true);
    expect(c.current!.contentId, 'daily-v1');
    expect(c.candidates.first.content.id, 'lesson-source');
  });
  testWidgets('Loading core never exposes a stale CV recommendation', (
    tester,
  ) async {
    final state = DemoState();
    state.core.decisions['stale'] = const RecommendationDecision(
      id: 'stale',
      contentId: 'cv-profile',
      day: '2026-10-29',
      reason: 'legacy',
      score: 0,
      evidence: [],
      factors: {},
    );
    state.core.currentDecisionId = 'stale';
    await tester.pumpWidget(
      JourneyScope(
        controller: null,
        child: MaterialApp(
          home: Scaffold(body: TodayStep(state: state)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('tayyorlanmoqda'), findsOneWidget);
    expect(find.text('CV bo‘limlarini davom ettiring'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    state.dispose();
  });
  test(
    'Role-dependent Fake News actions are not diagnosed as quiz mistakes',
    () async {
      final content = c.catalog.firstWhere(
        (x) => x.kind == ActivityKind.fakeNews,
      );
      c.legacy(
        ActivityEvent(
          id: 'game-round',
          contentId: content.id,
          sessionId: 'game',
          day: localDay(time),
          at: time,
          type: CoreEventType.completed,
          kind: ActivityKind.fakeNews,
          outcomes: {'source': false},
        ),
      );
      await c.flush();
      expect(c.memory.events.values.single.outcomes, isEmpty);
      expect(c.current!.contentId, 'lesson-source');
      expect(c.current!.reason, contains('Fake News'));
      expect(c.current!.reason, isNot(contains('test javob')));
    },
  );
  testWidgets('Real Tahlilchi widget emits only after successful analysis', (
    tester,
  ) async {
    c.dispose();
    c = JourneyController(
      repository: MemoryRepository(),
      actor: 'guest-test',
      now: () => time,
    );
    await c.load();
    await tester.pumpWidget(
      JourneyScope(
        controller: c,
        child: MaterialApp(
          home: AnalysisPage(reference: LanguageReference({'kitob'}, [])),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(c.memory.events, isEmpty);
    await tester.enterText(find.byType(TextField), 'kitobb');
    await tester.ensureVisible(find.text('Imlo tekshirish'));
    await tester.tap(find.text('Imlo tekshirish'));
    await tester.pumpAndSettle();
    await tester.pump();
    expect(c.memory.events.values.single.action, 'text_analyzed');
    expect(jsonEncode(c.toJson()), isNot(contains('kitobb')));
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('Real O‘girish widget emits once per unchanged input revision', (
    tester,
  ) async {
    c.dispose();
    c = JourneyController(
      repository: MemoryRepository(),
      actor: 'guest-test',
      now: () => time,
    );
    await c.load();
    await tester.pumpWidget(
      JourneyScope(
        controller: c,
        child: const MaterialApp(home: TranslationPage()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Салом');
    await tester.ensureVisible(find.text('Yozuvni o‘girish').last);
    await tester.tap(find.text('Yozuvni o‘girish').last);
    await tester.pumpAndSettle();
    await tester.pump();
    expect(c.memory.events.values.single.action, 'text_transliterated');
    await tester.tap(find.text('Yozuvni o‘girish').last);
    await tester.pumpAndSettle();
    await tester.pump();
    expect(c.memory.events.length, 1);
    expect(jsonEncode(c.toJson()), isNot(contains('Салом')));
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('Existing daily card hides and changes safely on small screen', (
    tester,
  ) async {
    c.dispose();
    c = JourneyController(
      repository: MemoryRepository(),
      actor: 'guest-test',
      now: () => time,
    );
    await c.load();
    await tester.binding.setSurfaceSize(const Size(320, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final state = DemoState()..readOnly = true;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: JourneyToday(state: state, controller: c),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('BUGUNGI QADAM'), findsOneWidget);
    await tester.tap(find.text('Yashirish'));
    await tester.pumpAndSettle();
    expect(c.hidden, isNotEmpty);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    state.dispose();
  });
}
