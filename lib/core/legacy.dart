import '../domain/ecosystem.dart';
import 'memory.dart';
import 'models.dart';

/// Additive migration: original v1 fields remain owned by DemoState.
CoreMemory migrateLegacyCore(Map<String, dynamic> snapshot) {
  final m = CoreMemory()..migrated = true;
  void add(
    String id,
    String content,
    ActivityKind kind,
    String at, {
    Map<String, bool> outcomes = const {},
  }) {
    final time = DateTime.parse(at).toLocal();
    m.record(
      ActivityEvent(
        id: 'legacy:$id',
        contentId: content,
        sessionId: 'legacy:$id',
        day: localDay(time),
        at: time,
        type: CoreEventType.completed,
        kind: kind,
        outcomes: outcomes,
      ),
    );
  }

  for (final x in snapshot['attempts'] as List? ?? []) {
    final a = TestAttempt.fromJson(Map<String, dynamic>.from(x as Map));
    final results = <String, bool>{};
    for (var i = 0; i < a.questionIds.length && i < a.answers.length; i++) {
      final qs = dailyQuestions.where((q) => q.id == a.questionIds[i]);
      if (qs.isNotEmpty) {
        results[qs.first.topicId] = a.answers[i] == qs.first.correct;
      }
    }
    add(
      a.id,
      'daily-v1',
      ActivityKind.dailyTest,
      a.completedAt,
      outcomes: results,
    );
  }
  for (final x in snapshot['progress'] as List? ?? []) {
    add(
      'lesson:${x['lessonId']}',
      x['lessonId'] as String,
      ActivityKind.lesson,
      x['completedAt'] as String,
    );
  }
  var i = 0;
  for (final x in snapshot['simulations'] as List? ?? []) {
    add(
      'fake:${i++}',
      'source-v1',
      ActivityKind.fakeNews,
      x['completedAt'] as String,
      outcomes: {'source': x['correct'] == true},
    );
  }
  return m;
}
