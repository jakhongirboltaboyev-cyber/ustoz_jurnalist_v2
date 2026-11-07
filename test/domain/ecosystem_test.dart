import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ustoz_jurnalist/data/catalog.dart';
import 'package:ustoz_jurnalist/domain/ecosystem.dart';
import 'package:ustoz_jurnalist/repositories/local_repository.dart';

void main() {
  test('Five questions reference valid free lessons, topics and courses', () {
    expect(dailyQuestions.length, 5);
    expect(dailyQuestions.map((q) => q.id).toSet().length, 5);
    for (final q in dailyQuestions) {
      final l = miniLessons.singleWhere((l) => l.id == q.lessonId);
      expect(l.free, true);
      expect(l.topicId, q.topicId);
      expect(demoTopics.any((t) => t.id == q.topicId), true);
      expect(q.correct, inInclusiveRange(0, q.options.length - 1));
    }
  });
  test('Daily record and rating source are idempotent; practice never gives points', () {
    final s = DemoState();
    final day = DateTime(2026, 10, 15);
    final a = s.finishTest([1, 2, 0, 2, 1], now: day);
    expect(a.correct, 5);
    expect(a.primary, true);
    final b = s.finishTest([0, 0, 0, 0, 0], now: day);
    expect(b.primary, false);
    s.finishTest([1, 2, 0, 2, 1], now: day, kind: 'practice');
    expect(s.ratingEvents.length, 1);
    expect(s.ratingPolicy.approved, false);
    expect(s.ratingEvents.single.toJson()['points'], null);
    s.finishTest([1, 2, 0, 2, 1], now: DateTime(2026, 10, 16));
    expect(s.ratingEvents.length, 2);
  });
  test('Partial and invalid attempts are rejected', () {
    final s = DemoState();
    expect(() => s.finishTest([0]), throwsArgumentError);
    expect(() => s.finishTest([9, 0, 0, 0, 0]), throwsArgumentError);
    expect(s.attempts, isEmpty);
  });
  test('Lesson and simulation events do not duplicate', () {
    final s = DemoState();
    s.complete('lesson-source');
    s.complete('lesson-source');
    s.recordSimulation(false);
    s.recordSimulation(true);
    expect(s.ratingEvents.length, 2);
    expect(s.progress.length, 1);
    expect(s.simulations.length, 2);
  });
  test(
    'CV, preferences, LEGO and progress survive repository restore',
    () async {
      final r = MemoryRepository();
      final s = DemoState(repository: r);
      s.updateProfile('Aziza', 'Muxbir', 'Samarqand');
      s.cv.email = 'private@example.test';
      s.cv.template = 6;
      s.updateLego('Tahlil', 'Reportaj', 'Sport');
      s.visibility(true);
      s.setNickname('my_nick');
      s.complete('lesson-source');
      s.finishTest([1, 2, 0, 2, 1]);
      s.changed();
      await s.flush();
      final restored = await DemoState.restore(r);
      expect(restored.cv.email, 'private@example.test');
      expect(restored.cv.template, 6);
      expect(restored.lego.actions, 'Reportaj');
      expect(restored.completed, contains('lesson-source'));
      expect(restored.userId, restored.cv.userId);
      expect(restored.attempts.length, 1);
      expect(restored.preferences.publicRanking, true);
    },
  );
  test('Public DTO excludes private data; visibility defaults off', () {
    final s = DemoState();
    s.updateProfile('Private Full Name', 'Jurnalist', 'Toshkent');
    s.cv.email = 'private@example.test';
    s.cv.phone = '12345';
    s.updateLego('skill', 'action', 'interest');
    expect(s.ownPublicProfile, isNull);
    s.visibility(true);
    final p = s.ownPublicProfile!.toJson();
    expect(p.keys.toSet(), {
      'nickname',
      'rank',
      'score',
      'level',
      'serverVerified',
    });
    expect(p.values, isNot(contains(s.name)));
    s.visibility(false);
    expect(s.ownPublicProfile, isNull);
    expect(s.setNickname('qalam_01'), true);
    expect(s.setNickname('two words'), false);
  });
  test('Rating levels respect bounds', () {
    expect(RatingSummary.level(39), 'O‘rganuvchi');
    expect(RatingSummary.level(40), 'Xabardor');
    expect(RatingSummary.level(70), 'Jurnalist');
    expect(() => RatingSummary.level(101), throwsRangeError);
  });
  test('File snapshot is atomic and previous data is retained', () async {
    final dir = await Directory.systemTemp.createTemp('ustoz-repository-');
    addTearDown(() => dir.delete(recursive: true));
    final r = FileRepository(File('${dir.path}/state.json'));
    final s = DemoState(repository: r);
    s.updateProfile('Sinov', 'Muxbir', 'Toshkent');
    await s.flush();
    s.cv.about = 'Updated';
    s.changed();
    await s.flush();
    expect(await File('${r.file.path}.previous').exists(), true);
    final copy = await DemoState.restore(r);
    expect(copy.cv.about, 'Updated');
    await r.file.writeAsString('{broken');
    final broken = await DemoState.restore(r);
    expect(broken.readOnly, false);
    expect(broken.name, 'Sinov');
    expect(broken.recoveryNotice, isNotNull);
    expect(await r.file.readAsString(), '{broken');
    broken.changed();
    await broken.flush();
    expect((await DemoState.restore(r)).name, 'Sinov');
    expect(dir.listSync().any((f) => f.path.contains('.recovery-')), true);
  });
}
