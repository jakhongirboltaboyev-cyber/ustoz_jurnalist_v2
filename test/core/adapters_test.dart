import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ustoz_jurnalist/data/catalog.dart';
import 'package:ustoz_jurnalist/core/models.dart';
import 'package:ustoz_jurnalist/repositories/local_repository.dart';

void main() {
  test(
    'Session, test, lesson, media and voluntary course interest survive reopen',
    () async {
      final repo = MemoryRepository();
      final s = DemoState(repository: repo);
      s.startCoreSession();
      s.beginCoreActivity('daily-v1');
      s.finishTest([0, 2, 0, 2, 1]);
      s.beginCoreActivity('lesson-facts');
      s.complete('lesson-facts');
      s.beginCoreActivity('course-applicant');
      s.courseInterest('course-applicant');
      s.courseInterest('course-applicant');
      s.toggleSave('Media etikasi va mas’uliyat');
      await s.flush();
      final r = await DemoState.restore(repo);
      final metrics = r.core.metrics(DateTime.now());
      expect(r.readOnly, false);
      expect(metrics['courseOpens'], 1);
      expect(metrics['voluntaryCourseInterest'], 1);
      expect(metrics['freeLessonOpens'], 1);
      expect(
        r.core.events.values.where((e) => e.type == CoreEventType.saved).length,
        1,
      );
      expect(
        r.core.events.values.any((e) => e.outcomes['facts'] == false),
        true,
      );
    },
  );
  test('Unknown destination and text service payload never accepted', () {
    final s = DemoState();
    s.beginCoreActivity('unknown-lesson');
    expect(s.core.events, isEmpty);
    s.beginCoreActivity('service-spelling');
    s.beginCoreActivity('service-script');
    s.updateProfile('Private Name', 'Private Profession', 'Private City');
    final text = jsonEncode(s.core.toJson());
    expect(text, contains('service-spelling'));
    expect(text, contains('service-script'));
    expect(text, isNot(contains('Private')));
  });
  test(
    'Clear preserves CV/progress/rating and scrubs previous core snapshot',
    () async {
      final folder = await Directory.systemTemp.createTemp('core-erase');
      addTearDown(() => folder.delete(recursive: true));
      final file = File('${folder.path}/snapshot.json');
      final repo = FileRepository(file);
      final s = DemoState(repository: repo);
      s.startCoreSession();
      s.complete('lesson-source');
      s.updateProfile('Saved Name', 'Jurnalist', 'Toshkent');
      await s.flush();
      expect(s.core.events, isNotEmpty);
      await s.clearPersonalization();
      final r = await DemoState.restore(repo);
      expect(r.core.events, isEmpty);
      expect(r.core.migrated, true);
      expect(r.name, 'Saved Name');
      expect(r.completed, contains('lesson-source'));
      expect(r.ratingEvents, isNotEmpty);
      final previous =
          jsonDecode(await File('${file.path}.previous').readAsString()) as Map;
      expect((previous['core'] as Map)['events'], isEmpty);
    },
  );
  test(
    'Opt-out records no new data; next session remains disabled after restart',
    () async {
      final repo = MemoryRepository();
      final s = DemoState(repository: repo);
      s.setCoreEnabled(false);
      s.beginCoreActivity('daily-v1');
      s.startCoreSession();
      s.finishTest([1, 2, 0, 2, 1]);
      await s.flush();
      final r = await DemoState.restore(repo);
      expect(r.core.events, isEmpty);
      expect(r.core.preferences.enabled, false);
      expect(r.todayStep, isNull);
      expect(r.attempts.length, 1);
    },
  );
  test(
    'Completion feedback matches real accepted activity without rating points',
    () {
      final s = DemoState();
      s.startCoreSession();
      final d = s.todayStep!;
      s.acceptStep(d);
      s.beginCoreActivity(d.contentId);
      s.finishTest([1, 2, 0, 2, 1]);
      expect(
        s.core.feedback.values.any((f) => f.kind == FeedbackKind.completed),
        true,
      );
      expect(s.ratingEvents.every((e) => e.toJson()['points'] == null), true);
    },
  );
}
