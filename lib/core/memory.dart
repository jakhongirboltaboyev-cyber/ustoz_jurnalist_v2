import 'models.dart';

/// Deliberately contains IDs and numeric outcomes, never free-form user text.
class CoreMemory implements CoreEventSink {
  final Map<String, ActivityEvent> events = {};
  final Map<String, RecommendationDecision> decisions = {};
  final Map<String, RecommendationFeedback> feedback = {};
  CorePreferences preferences = CorePreferences();
  int sequence = 0;
  String? currentDecisionId, clearedAt;
  bool migrated = false;
  String nextId(String prefix) => '$prefix:${++sequence}';
  RecommendationDecision? get current => decisions[currentDecisionId];
  @override
  bool record(ActivityEvent e) {
    if (!preferences.enabled || events.containsKey(e.id)) return false;
    calendarDay(e.day); // Fail closed for malformed calendar dates.
    events[e.id] = e;
    if (e.type == CoreEventType.completed) {
      final eligible = decisions.values
          .where(
            (d) =>
                d.contentId == e.contentId &&
                feedback.containsKey('${d.id}:accepted'),
          )
          .toList();
      if (eligible.isNotEmpty) {
        final d = eligible.last;
        final key = '${d.id}:completed';
        feedback.putIfAbsent(
          key,
          () =>
              RecommendationFeedback(key, d.id, e.day, FeedbackKind.completed),
        );
      }
    }
    return true;
  }

  bool respond(RecommendationDecision d, FeedbackKind kind, DateTime now) {
    if (!preferences.enabled || !decisions.containsKey(d.id)) return false;
    final other = kind == FeedbackKind.accepted
        ? FeedbackKind.dismissed
        : FeedbackKind.accepted;
    if (kind != FeedbackKind.completed &&
        feedback.containsKey('${d.id}:${other.name}')) {
      return false;
    }
    final id = '${d.id}:${kind.name}';
    if (feedback.containsKey(id)) return false;
    feedback[id] = RecommendationFeedback(id, d.id, localDay(now), kind);
    return true;
  }

  bool hasResponse(String id) => feedback.values.any((f) => f.decisionId == id);
  bool completed(String id) => events.values.any(
    (e) => e.contentId == id && e.type == CoreEventType.completed,
  );
  List<ActivityEvent> get unfinishedStarts {
    final ended = events.values
        .where((e) => e.type == CoreEventType.completed)
        .map((e) => '${e.sessionId}:${e.contentId}')
        .toSet();
    return events.values
        .where(
          (e) =>
              e.type == CoreEventType.started &&
              !ended.contains('${e.sessionId}:${e.contentId}') &&
              !events.values.any(
                (done) =>
                    done.type == CoreEventType.completed &&
                    done.sessionId.startsWith('direct:') &&
                    done.contentId == e.contentId &&
                    !done.at.isBefore(e.at),
              ),
        )
        .toList();
  }

  List<ActivityEvent> get pending {
    final latest = <String, ActivityEvent>{};
    for (final e in events.values.where(
      (e) => e.type == CoreEventType.started,
    )) {
      if (!latest.containsKey(e.contentId) ||
          latest[e.contentId]!.at.isBefore(e.at)) {
        latest[e.contentId] = e;
      }
    }
    final ends = <String, DateTime>{};
    for (final e in events.values.where(
      (e) => e.type == CoreEventType.completed,
    )) {
      if (!ends.containsKey(e.contentId) || ends[e.contentId]!.isBefore(e.at)) {
        ends[e.contentId] = e.at;
      }
    }
    return latest.values
        .where(
          (e) => ends[e.contentId] == null || ends[e.contentId]!.isBefore(e.at),
        )
        .toList();
  }

  void prune(DateTime now) {
    final today = localDay(now);
    events.removeWhere((_, e) => dayDistance(e.day, today) > 90);
    decisions.removeWhere((_, d) => dayDistance(d.day, today) > 90);
    feedback.removeWhere((_, f) => !decisions.containsKey(f.decisionId));
    if (!decisions.containsKey(currentDecisionId)) currentDecisionId = null;
  }

  /// Erasure includes imported evidence; a marker prevents legacy re-import.
  void clear(DateTime now) {
    events.clear();
    decisions.clear();
    feedback.clear();
    currentDecisionId = null;
    clearedAt = now.toIso8601String();
    migrated = true;
  }

  List<DailySummary> get dailySummaries {
    final days = events.values.map((e) => e.day).toSet().toList()..sort();
    return days.map((d) {
      final es = events.values.where((e) => e.day == d);
      return DailySummary(
        d,
        es.where((e) => e.type == CoreEventType.visit).length,
        es.where((e) => e.type == CoreEventType.started).length,
        es.where((e) => e.type == CoreEventType.completed).length,
      );
    }).toList();
  }

  Map<String, Object> metrics(DateTime now) {
    final today = localDay(now);
    final visits = events.values
        .where((e) => e.type == CoreEventType.visit)
        .map((e) => e.day)
        .toSet();
    final recent = visits
        .where((d) => dayDistance(d, today) >= 0 && dayDistance(d, today) < 7)
        .length;
    var streak = 0;
    var cursor = calendarDay(today);
    if (!visits.contains(today)) {
      cursor = cursor.subtract(const Duration(days: 1));
    }
    while (visits.contains(localDay(cursor))) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    int count(CoreEventType t) =>
        events.values.where((e) => e.type == t).length;
    return {
      'activeDays': visits.length,
      'streak': streak,
      'activeDaysLast7': recent,
      'returnedWithin7Days': recent >= 2,
      'started': count(CoreEventType.started),
      'completed': count(CoreEventType.completed),
      'accepted': feedback.values
          .where((f) => f.kind == FeedbackKind.accepted)
          .length,
      'dismissed': feedback.values
          .where((f) => f.kind == FeedbackKind.dismissed)
          .length,
      'freeLessonOpens': events.values
          .where(
            (e) =>
                e.kind == ActivityKind.lesson &&
                e.type == CoreEventType.started,
          )
          .length,
      'courseOpens': events.values
          .where(
            (e) =>
                e.kind == ActivityKind.course && e.type == CoreEventType.opened,
          )
          .length,
      'voluntaryCourseInterest': count(CoreEventType.interest),
      'recommendations': decisions.length,
    };
  }

  List<CourseInterest> get courseInterests => events.values
      .where((e) => e.kind == ActivityKind.course)
      .map((e) => e.contentId)
      .toSet()
      .map(
        (id) => CourseInterest(
          id,
          events.values
              .where((e) => e.contentId == id && e.type == CoreEventType.opened)
              .length,
          events.values
              .where(
                (e) => e.contentId == id && e.type == CoreEventType.interest,
              )
              .length,
        ),
      )
      .toList();
  Map<String, dynamic> toJson() => {
    'coreVersion': 1,
    'sequence': sequence,
    'migrated': migrated,
    'clearedAt': clearedAt,
    'preferences': preferences.toJson(),
    'currentDecisionId': currentDecisionId,
    'events': events.values.map((e) => e.toJson()).toList(),
    'decisions': decisions.values.map((e) => e.toJson()).toList(),
    'feedback': feedback.values.map((e) => e.toJson()).toList(),
  };
  factory CoreMemory.fromJson(Map<String, dynamic> j) {
    if (j['coreVersion'] != 1) {
      throw const FormatException('Unsupported core version');
    }
    final m = CoreMemory();
    m.sequence = j['sequence'] as int;
    m.migrated = j['migrated'] as bool;
    m.clearedAt = j['clearedAt'] as String?;
    final p = j['preferences'] as Map;
    m.preferences = CorePreferences(
      enabled: p['enabled'] as bool,
      maxMinutes: p['maxMinutes'] as int,
    );
    m.currentDecisionId = j['currentDecisionId'] as String?;
    for (final x in j['events'] as List) {
      final e = ActivityEvent.fromJson(Map<String, dynamic>.from(x as Map));
      calendarDay(e.day);
      if (m.events.containsKey(e.id)) {
        throw const FormatException('Duplicate event');
      }
      m.events[e.id] = e;
    }
    for (final x in j['decisions'] as List) {
      final d = RecommendationDecision.fromJson(
        Map<String, dynamic>.from(x as Map),
      );
      calendarDay(d.day);
      m.decisions[d.id] = d;
    }
    for (final x in j['feedback'] as List) {
      final f = RecommendationFeedback.fromJson(
        Map<String, dynamic>.from(x as Map),
      );
      if (!m.decisions.containsKey(f.decisionId)) {
        throw const FormatException('Orphan feedback');
      }
      m.feedback[f.id] = f;
    }
    return m;
  }
  CoreMemory();
}
