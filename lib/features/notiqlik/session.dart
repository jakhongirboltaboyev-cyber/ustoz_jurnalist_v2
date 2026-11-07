import 'lesson.dart';
import '../accounts/module_sync.dart';
import '../../core/journey/scope.dart';

import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/catalog.dart';
import '../accounts/service.dart';
import '../teleprompter/recording.dart';
import 'controller.dart';
import 'storage.dart';
import 'model.dart';
import 'content.dart';
import 'reminders.dart';
import 'pages.dart';

String notiqlikAccount(DemoState state, AccountController? account) =>
    account?.hasLocalAccount == true
    ? 'account:${AccountController.base}:${account!.storageUid}'
    : 'guest:${state.userId}';

class NotiqlikSession {
  final NotiqlikController controller;
  final NotiqlikContent content;
  final VoiceRecorder recorder;
  NotiqlikSession(this.controller, this.content)
    : recorder = VoiceRecorder(store: controller.voiceStore);
  void dispose() {
    recorder.dispose();
    controller.dispose();
  }
}

enum NotiqlikEntry { course, suflyor, profile }

class NotiqlikHost extends StatefulWidget {
  final DemoState state;
  final NotiqlikEntry entry;
  final int? initialLesson;
  const NotiqlikHost({
    super.key,
    required this.state,
    this.entry = NotiqlikEntry.course,
    this.initialLesson,
  });
  @override
  State<NotiqlikHost> createState() => _NotiqlikHostState();
}

class _NotiqlikHostState extends State<NotiqlikHost>
    with WidgetsBindingObserver {
  Future<NotiqlikSession>? future;
  NotiqlikSession? session;
  String? account;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final core = JourneyScope.of(context);
    session?.controller.journey = core;
    final key = notiqlikAccount(widget.state, AccountScope.of(context));
    if (key != account) {
      account = key;
      session?.dispose();
      session = null;
      future = _load(key);
    }
  }

  Future<NotiqlikSession> _load(String key) async {
    final scope = privateScope(key);
    final c = NotiqlikController(
      repository: SyncedModuleRepository(
        await openNotiqlikRepository(scope),
        widget.state,
        'notiqlik',
      ),
      voiceStore: notiqlikVoiceStore(scope),
      eraseFiles: () => eraseNotiqlik(scope),
      reminders: DevicePracticeReminders(),
    );
    c.journey = mounted ? JourneyScope.read(context) : null;
    await c.load();
    if (mounted) c.journey = JourneyScope.read(context);
    final s = NotiqlikSession(c, await NotiqlikContent.load());
    await s.recorder.load();
    if (!mounted || key != account) {
      s.dispose();
      throw StateError('Session changed');
    }
    s.recorder.onSaved = (clip) => c.audioSaved(clip);
    session = s;
    unawaited(_refresh());
    return s;
  }

  Future<void> _refresh() async {
    try {
      await session?.controller.refreshReminders(DateTime.now());
    } catch (_) {
      session?.controller.error =
          'Eslatmalar yangilanmadi. Sozlamalarda qayta yoqing.';
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_refresh());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    session?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<NotiqlikSession>(
    future: future,
    builder: (context, s) {
      if (s.hasError) {
        return Scaffold(
          appBar: AppBar(title: const Text('Notiqlik')),
          body: const Center(
            child: Text(
              'Lokal ma’lumotlarni ochib bo‘lmadi. Asl fayllar saqlandi.',
            ),
          ),
        );
      }
      if (!s.hasData) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      return switch (widget.entry) {
        NotiqlikEntry.course =>
          widget.initialLesson == null
              ? NotiqlikCourse(session: s.data!)
              : NotiqlikLesson(session: s.data!, number: widget.initialLesson!),
        NotiqlikEntry.suflyor => SuflyorModes(session: s.data!),
        NotiqlikEntry.profile => NotiqlikProfile(session: s.data!),
      };
    },
  );
}

Future<void> clearNotiqlikForAccount(String key) async {
  await DevicePracticeReminders().cancel();
  await eraseNotiqlik(privateScope(key));
}
