import '../../core/journey/controller.dart';
import '../../core/journey/catalog.dart';

import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';

import '../../repositories/local_repository.dart';
import '../teleprompter/model.dart';
import '../teleprompter/storage_base.dart';
import 'model.dart';
import 'reminders.dart';

class NotiqlikController extends ChangeNotifier {
  final LocalRepository repository;
  final VoiceStore voiceStore;
  final PracticeReminders reminders;
  final Future<void> Function() eraseFiles;
  JourneyController? journey;
  void audioSaved(VoiceClip clip) {
    journey?.capture(
      JourneyAction.audioSaved,
      'teleprompter',
      identity: clip.path,
      counters: {'durationMs': clip.duration.inMilliseconds},
    );
  }

  NotiqlikData data = NotiqlikData();
  bool readOnly = false;
  bool _closed = false;
  void changed() {
    if (!_closed) notifyListeners();
  }

  @override
  void dispose() {
    _closed = true;
    super.dispose();
  }

  String? error;
  Future<void> _pending = Future.value();
  NotiqlikController({
    required this.repository,
    required this.voiceStore,
    required this.eraseFiles,
    PracticeReminders? reminders,
  }) : reminders = reminders ?? NoPracticeReminders();
  Future<void> load() async {
    try {
      final j = await repository.read();
      if (j != null) data = NotiqlikData.fromJson(j);
    } catch (_) {
      readOnly = true;
      error =
          'Notiqlik xotirasi ochilmadi. Asl fayl saqlandi; yozish bloklandi.';
    }
    if (!readOnly && journey != null) {
      try {
        await journey!.reconcileNotiqlik(
          data.lessons,
          data.exercises,
          data.breath.values.fold(0, (a, b) => a + b),
        );
      } catch (_) {
        /* Module data is already safe independently. */
      }
    }
    changed();
  }

  Future<void> update(void Function(NotiqlikData) change) {
    final result = _pending.then((_) async {
      if (readOnly) throw StateError('Read only');
      final next = NotiqlikData.fromJson(
        jsonDecode(jsonEncode(data.toJson())) as Map<String, dynamic>,
      );
      change(next);
      try {
        await repository.write(next.toJson());
        data = next;
        error = null;
        changed();
      } catch (_) {
        error = 'Lokal saqlash bajarilmadi. Qayta urinib ko‘ring.';
        changed();
        rethrow;
      }
    });
    _pending = result.catchError((Object _) {});
    return result;
  }

  Future<void> markExercise(int lesson, String id) async {
    final added = !data.exercises.contains('$lesson:$id');
    await update((d) {
      d.exercises.add('$lesson:$id');
    });
    if (added) {
      journey?.capture(
        lesson == 3
            ? JourneyAction.pronunciationCompleted
            : JourneyAction.practiceCompleted,
        'notiqlik:$lesson',
        identity: 'exercise:$lesson:$id',
        counters: {'exercise': int.tryParse(id) ?? 0},
      );
    }
  }

  bool ready(int lesson) => switch (lesson) {
    1 => List.generate(5, (i) => '1:$i').every(data.exercises.contains),
    2 => data.breath.values.fold(0, (a, b) => a + b) > 0,
    3 => List.generate(17, (i) => '3:${i + 1}').every(data.exercises.contains),
    4 => data.exercises.contains('4:reading'),
    5 => List.generate(22, (i) => '5:$i').every(data.exercises.contains),
    _ => false,
  };
  Future<void> complete(int lesson) async {
    await update((d) {
      if (!ready(lesson)) throw StateError('Exercises incomplete');
      d.lessons.add(lesson);
    });
    journey?.capture(
      JourneyAction.lessonCompleted,
      'notiqlik:$lesson',
      identity: 'lesson:$lesson',
    );
  }

  Future<void> breathCycles(int count, DateTime now) async {
    if (count < 1) return;
    await update((d) {
      final day = localDay(now);
      d.breath[day] = (d.breath[day] ?? 0) + count;
    });
    journey?.capture(
      JourneyAction.breathingCompleted,
      'notiqlik:2',
      identity: 'breath:${localDay(now)}:${data.breath[localDay(now)]}',
      counters: {'cycles': count},
    );
  }

  Future<void> practice(DateTime now, String slot) async {
    final added = !data.practice.contains('${localDay(now)}:$slot');
    await update((d) {
      if (slot != (now.hour < 12 ? 'am' : 'pm')) {
        throw ArgumentError('Current time slot only');
      }
      d.practice.add('${localDay(now)}:$slot');
    });
    if (added) {
      journey?.capture(
        JourneyAction.practiceCompleted,
        'notiqlik',
        identity: 'practice:${localDay(now)}:$slot',
      );
    }
  }

  Future<void> draft(String key, String text) => update((d) {
    d.drafts[key] = text;
  });
  Future<void> attach(
    VoiceClip clip,
    String script, {
    required bool finalRecording,
    required DateTime now,
  }) async {
    if (script.trim().isEmpty ||
        script.characters.length > 2000 ||
        clip.recovered ||
        clip.duration <= Duration.zero ||
        clip.duration > const Duration(minutes: 10, seconds: 1)) {
      throw StateError('Invalid recording');
    }
    final owned = (await voiceStore.load()).any(
      (c) => c.path == clip.path && !c.recovered,
    );
    if (!owned || !clip.format.matches(await voiceStore.bytes(clip))) {
      throw StateError('Invalid local audio');
    }
    await update((d) {
      if (finalRecording) {
        if (!d.finalEligible(now) ||
            d.finalAudio != null ||
            d.baseline?['path'] == clip.path) {
          throw StateError('Final not eligible');
        }
      } else if (d.baseline != null) {
        throw StateError('Baseline already exists');
      }
      final ref = <String, dynamic>{
        'path': clip.path,
        'title': clip.title,
        'format': clip.format.name,
        'durationMs': clip.duration.inMilliseconds,
        'createdAt': now.toIso8601String(),
        'script': script,
        'consentVersion': 1,
        'kind': finalRecording ? 'final' : 'baseline',
      };
      if (finalRecording) {
        d.finalAudio = ref;
      } else {
        d.baseline = ref;
        d.started = now;
      }
    });
    journey?.capture(
      finalRecording
          ? JourneyAction.finalAudioSaved
          : JourneyAction.baselineSaved,
      'teleprompter',
      identity: clip.path,
      counters: {'durationMs': clip.duration.inMilliseconds},
    );
  }

  Future<void> configureReminders(List<int> minutes, DateTime now) async {
    if (data.started == null) throw StateError('Baseline required');
    if (!await reminders.request()) {
      throw StateError(
        'Bildirishnoma ruxsati berilmadi. Mashqlar eslatmasiz ham ishlaydi.',
      );
    }
    try {
      await reminders.schedule(data.started!, minutes, now);
      await update((d) {
        d.reminders = minutes;
        d.reminderEnabled = true;
      });
    } catch (_) {
      await reminders.cancel();
      rethrow;
    }
  }

  Future<void> disableReminders() async {
    await reminders.cancel();
    await update((d) {
      d.reminderEnabled = false;
    });
  }

  Future<void> refreshReminders(DateTime now) async {
    if (data.reminderEnabled &&
        data.started != null &&
        data.reminders != null) {
      await reminders.schedule(data.started!, data.reminders!, now);
    }
  }

  Future<void> erase() async {
    await _pending;
    await reminders.cancel();
    await eraseFiles();
    data = NotiqlikData();
    readOnly = false;
    await repository.write(data.toJson());
    changed();
  }
}
