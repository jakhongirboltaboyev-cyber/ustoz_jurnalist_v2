import 'package:ustoz_jurnalist/features/maqola/model.dart';
import 'package:ustoz_jurnalist/features/reportaj/registry.dart';
import 'package:ustoz_jurnalist/features/lesson_one/model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ustoz_jurnalist/core/models.dart';
import 'package:ustoz_jurnalist/core/memory.dart';
import 'package:ustoz_jurnalist/core/engine.dart';
import 'package:ustoz_jurnalist/core/content_catalog.dart';
import 'package:ustoz_jurnalist/core/analysis.dart';
import 'package:ustoz_jurnalist/data/catalog.dart';
import 'package:ustoz_jurnalist/domain/ecosystem.dart';

import 'memory_test.dart' show event;

final now = DateTime(2026, 10, 16, 12);
void outcome(CoreMemory m, String id, DateTime at, Map<String, bool> result) {
  m.record(
    ActivityEvent(
      id: id,
      contentId: 'daily-v1',
      sessionId: id,
      day: localDay(at),
      at: at,
      type: CoreEventType.completed,
      kind: ActivityKind.dailyTest,
      outcomes: result,
    ),
  );
}

void main() {
  test('1 cold start is useful free test, deterministic without internet', () {
    final m = CoreMemory();
    final e = RecommendationEngine(m);
    expect(e.rank(coreCatalog(), now).first.content.id, 'daily-v1');
    expect(e.rank(coreCatalog(), now).first.evidence, isEmpty);
    expect(
      e.rank(coreCatalog(), now).first.score,
      e.rank(coreCatalog(), now).first.score,
    );
  });
  test('Unanswered recommendation does not rotate on harmless rebuild', () {
    final m = CoreMemory();
    final engine = RecommendationEngine(m);
    final first = engine.decide(coreCatalog(), now)!;
    for (var i = 0; i < 10; i++) {
      expect(engine.decide(coreCatalog(), now)!.id, first.id);
    }
    expect(m.decisions.length, 1);
  });
  test(
    '2 wrong topic points to real matching free lesson and traceable evidence',
    () {
      final m = CoreMemory();
      outcome(m, 'bad', now, {'source': false});
      final c = RecommendationEngine(m).rank(coreCatalog(), now).first;
      expect(c.content.id, 'lesson-source');
      expect(c.evidence, contains('bad'));
      expect(c.reason, contains('javob'));
      expect(c.factors['need'], greaterThan(0));
    },
  );
  test(
    '3 perfect result offers uncompleted existing challenge, not same daily',
    () {
      final m = CoreMemory();
      outcome(m, 'good', now, {for (final t in demoTopics) t.id: true});
      final c = RecommendationEngine(m).rank(coreCatalog(), now).first;
      expect(c.content.kind, ActivityKind.fakeNews);
      expect(c.content.id, startsWith('fake-news:'));
      expect(c.content.title, contains('Fake News'));
    },
  );
  test('4 game interest increases source interest; completed one-case game not advertised as new', () {
    final m = CoreMemory();
    m.record(
      ActivityEvent(
        id: 'round',
        contentId: 'source-v1',
        sessionId: 'round',
        day: localDay(now),
        at: now,
        type: CoreEventType.completed,
        kind: ActivityKind.fakeNews,
        outcomes: {'source': false},
      ),
    );
    final a = CoreAnalysis(m, coreCatalog());
    expect(a.interest('source').evidenceCount, 1);
    expect(a.interest('source').confidence, lessThan(.5));
    expect(
      RecommendationEngine(m).rank(coreCatalog(), now).first.content.id,
      'lesson-source',
    );
    expect(
      RecommendationEngine(m)
          .rank(coreCatalog(), now)
          .any((x) => x.content.id == 'source-v1'),
      false,
    );
  });
  test('5 paid eligibility needs free prerequisite and repeated distinct days/sessions', () {
    final m = CoreMemory();
    final e = RecommendationEngine(m);
    expect(e.rank(coreCatalog(), now).any((c) => !c.content.free), false);
    m.record(
      event(
        'lesson',
        now,
        type: CoreEventType.completed,
        content: 'lesson-facts',
      ),
    );
    for (var i = 0; i < 3; i++) {
      outcome(m, 'facts$i', now.subtract(Duration(days: i)), {'facts': true});
    }
    expect(
      e.rank(coreCatalog(), now).any((c) => c.content.id == 'course-applicant'),
      true,
    );
    expect(
      e.rank(coreCatalog(), now).any((c) => c.content.id == 'course-media'),
      false,
    );
  });
  test('6 dismissed course suppressed for 14 calendar days', () {
    final m = CoreMemory();
    m.record(
      event(
        'lesson',
        now,
        type: CoreEventType.completed,
        content: 'lesson-facts',
      ),
    );
    for (var i = 0; i < 3; i++) {
      outcome(m, 'facts$i', now.subtract(Duration(days: i)), {'facts': true});
    }
    final e = RecommendationEngine(m);
    final candidate = e
        .rank(coreCatalog(), now)
        .firstWhere((x) => x.content.id == 'course-applicant');
    final d = RecommendationDecision(
      id: 'd',
      contentId: candidate.content.id,
      day: localDay(now),
      reason: candidate.reason,
      score: candidate.score,
      evidence: candidate.evidence,
      factors: candidate.factors,
    );
    m.decisions[d.id] = d;
    m.respond(d, FeedbackKind.dismissed, now);
    expect(
      e
          .rank(coreCatalog(), now.add(const Duration(days: 7)))
          .any((x) => x.content.id == 'course-applicant'),
      false,
    );
  });
  test('7 all declined never forces a task; shown limits bound repeat', () {
    final m = CoreMemory();
    final e = RecommendationEngine(m);
    final catalog = coreCatalog();
    final seen = <String>{};
    for (var i = 0; i < catalog.length; i++) {
      final d = e.decide(catalog, now);
      if (d == null) break;
      expect(seen.add(d.contentId), true);
      m.respond(d, FeedbackKind.dismissed, now);
    }
    expect(e.decide(catalog, now), isNull);
  });
  test('8 week away resumes useful unfinished activity without penalty', () {
    final m = CoreMemory();
    m.record(
      ActivityEvent(
        id: 'begin',
        contentId: 'lesson-ethics',
        sessionId: 's',
        day: '2026-10-09',
        at: DateTime(2026, 10, 9),
        type: CoreEventType.started,
        kind: ActivityKind.lesson,
      ),
    );
    final c = RecommendationEngine(m).rank(coreCatalog(), now).first;
    expect(c.content.id, 'lesson-ethics');
    expect(c.reason, contains('yakunlanmagan'));
  });
  test(
    '9 empty, unavailable and missing catalog content never routes phantom IDs',
    () {
      final e = RecommendationEngine(CoreMemory());
      expect(e.decide([], now), isNull);
      expect(
        e.rank([
          const ContentMetadata(
            id: 'missing',
            title: 'Unavailable',
            kind: ActivityKind.lesson,
            available: false,
          ),
        ], now),
        isEmpty,
      );
      final actual = coreCatalog();
      expect(
        actual
            .where((x) => x.kind == ActivityKind.lesson && x.available)
            .every(
              (x) =>
                  x.id == firstJournalismLessonId ||
                  reportajLesson(x.id) != null ||
                  maqolaLesson(x.id) != null ||
                  miniLessons.any((l) => l.id == x.id),
            ),
        true,
      );
      expect(
        actual
            .where((x) => x.kind == ActivityKind.course)
            .every((x) => courses.any((l) => l.id == x.id)),
        true,
      );
    },
  );
  test(
    '10 feedback completion is idempotent and excludes contradictory response',
    () {
      final m = CoreMemory();
      final d = RecommendationEngine(m).decide(coreCatalog(), now)!;
      expect(m.respond(d, FeedbackKind.accepted, now), true);
      expect(m.respond(d, FeedbackKind.accepted, now), false);
      expect(m.respond(d, FeedbackKind.dismissed, now), false);
      final end = event(
        'end',
        now,
        type: CoreEventType.completed,
        content: d.contentId,
      );
      m.record(end);
      m.record(end);
      expect(
        m.feedback.values.where((f) => f.kind == FeedbackKind.completed).length,
        1,
      );
    },
  );
  test(
    '11 improvement requires multiple observations; no one-action certainty',
    () {
      final m = CoreMemory();
      outcome(m, 'a', now, {'facts': false});
      final a = CoreAnalysis(m, coreCatalog());
      expect(a.progress('facts').improvement, 0);
      for (var i = 1; i <= 3; i++) {
        outcome(m, 'a$i', now.add(Duration(minutes: i)), {'facts': true});
      }
      expect(a.progress('facts').improvement, greaterThan(0));
    },
  );
  test(
    '12 completed lesson not re-recommended; date transition restores daily',
    () {
      final m = CoreMemory();
      m.record(
        event(
          'lesson',
          now,
          type: CoreEventType.completed,
          content: 'lesson-source',
        ),
      );
      outcome(m, 'test', now, {'source': false});
      final e = RecommendationEngine(m);
      expect(
        e.rank(coreCatalog(), now).any((c) => c.content.id == 'lesson-source'),
        false,
      );
      expect(
        e
            .rank(coreCatalog(), now.add(const Duration(days: 1)))
            .any((c) => c.content.id == 'daily-v1'),
        true,
      );
    },
  );
}
