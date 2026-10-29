/// Local algorithmic personalization; never a public/CV rating score.
enum ActivityKind {
  dailyTest,
  lesson,
  fakeNews,
  course,
  cv,
  media,
  spelling,
  transliteration,
  lego,
}

enum CoreEventType {
  visit,
  started,
  completed,
  opened,
  saved,
  unsaved,
  interest,
}

enum FeedbackKind { accepted, dismissed, completed }

String localDay(DateTime t) =>
    '${t.year}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';
DateTime calendarDay(String day) {
  if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(day)) {
    throw const FormatException('Invalid day');
  }
  final date = DateTime.utc(
    int.parse(day.substring(0, 4)),
    int.parse(day.substring(5, 7)),
    int.parse(day.substring(8, 10)),
  );
  if (localDay(date) != day) {
    throw const FormatException('Invalid calendar day');
  }
  return date;
}

int dayDistance(String earlier, String later) =>
    calendarDay(later).difference(calendarDay(earlier)).inDays;

/// Fixed-choice fictional game data only; never arbitrary input text.
class FictionalGameDetails {
  final String role, scenarioId, decision;
  final String? impression, tactic;
  final List<String> checks, mistakes;
  final int gameScore;
  const FictionalGameDetails({
    required this.role,
    required this.scenarioId,
    required this.decision,
    required this.checks,
    required this.mistakes,
    required this.gameScore,
    this.impression,
    this.tactic,
  });
  Map<String, dynamic> toJson() => {
    'role': role,
    'scenarioId': scenarioId,
    'decision': decision,
    'checks': checks,
    'mistakes': mistakes,
    'gameScore': gameScore,
    'impression': impression,
    'tactic': tactic,
  };
  factory FictionalGameDetails.fromJson(Map<String, dynamic> j) =>
      FictionalGameDetails(
        role: j['role'] as String,
        scenarioId: j['scenarioId'] as String,
        decision: j['decision'] as String,
        checks: List<String>.from(j['checks'] as List),
        mistakes: List<String>.from(j['mistakes'] as List),
        gameScore: j['gameScore'] as int,
        impression: j['impression'] as String?,
        tactic: j['tactic'] as String?,
      );
}

class ActivityEvent {
  final String id, contentId, sessionId, day;
  final DateTime at;
  final CoreEventType type;
  final ActivityKind kind;

  /// Topic IDs and correct/incorrect flags only. Never input text or answers.
  final Map<String, bool> outcomes;
  final FictionalGameDetails? game;
  final String? actor, action;
  final Map<String, int> counters;
  const ActivityEvent({
    required this.id,
    required this.contentId,
    required this.sessionId,
    required this.day,
    required this.at,
    required this.type,
    required this.kind,
    this.outcomes = const {},
    this.game,
    this.actor,
    this.action,
    this.counters = const {},
  });
  Map<String, dynamic> toJson() => {
    'id': id,
    'contentId': contentId,
    'sessionId': sessionId,
    'day': day,
    'at': at.toIso8601String(),
    'type': type.name,
    'kind': kind.name,
    'outcomes': outcomes,
    if (game != null) 'game': game!.toJson(),
    if (actor != null) 'actor': actor,
    if (action != null) 'action': action,
    if (counters.isNotEmpty) 'counters': counters,
  };
  factory ActivityEvent.fromJson(Map<String, dynamic> j) => ActivityEvent(
    id: j['id'] as String,
    contentId: j['contentId'] as String,
    sessionId: j['sessionId'] as String,
    day: j['day'] as String,
    at: DateTime.parse(j['at'] as String),
    type: CoreEventType.values.byName(j['type'] as String),
    kind: ActivityKind.values.byName(j['kind'] as String),
    actor: j['actor'] as String?,
    action: j['action'] as String?,
    counters: Map<String, int>.from(j['counters'] as Map? ?? {}),
    outcomes: Map<String, bool>.from(j['outcomes'] as Map? ?? {}),
    game: j['game'] == null
        ? null
        : FictionalGameDetails.fromJson(
            Map<String, dynamic>.from(j['game'] as Map),
          ),
  );
}

class ContentMetadata {
  final String id, title;
  final ActivityKind kind;
  final Set<String> topics;
  final int minutes;
  final bool free, available, demo;

  /// Only explicitly reviewed matching free lessons may unlock a paid offer.
  final Set<String> prerequisiteLessonIds;
  const ContentMetadata({
    required this.id,
    required this.title,
    required this.kind,
    this.topics = const {},
    this.minutes = 3,
    this.free = true,
    this.available = true,
    this.demo = true,
    this.prerequisiteLessonIds = const {},
  });
}

class TopicProgress {
  final String topicId;
  int observations = 0, correct = 0, recentCorrect = 0, recentCount = 0;
  TopicProgress(this.topicId);
  double get need => observations == 0
      ? 0
      : (1 - correct / observations) * (observations / (observations + 2));
  double get improvement => observations < 2 || recentCount == observations
      ? 0
      : recentCorrect / recentCount -
            (correct - recentCorrect) / (observations - recentCount);
}

class UserInterest {
  final String topicId;
  final double confidence;
  final int evidenceCount;
  const UserInterest(this.topicId, this.confidence, this.evidenceCount);
}

class CourseInterest {
  final String courseId;
  final int opens, voluntaryInterests;
  const CourseInterest(this.courseId, this.opens, this.voluntaryInterests);
}

class DailySummary {
  final String day;
  final int visits, started, completed;
  const DailySummary(this.day, this.visits, this.started, this.completed);
}

class CorePreferences {
  bool enabled;
  final int maxMinutes;
  CorePreferences({this.enabled = true, this.maxMinutes = 10});
  Map<String, dynamic> toJson() => {
    'enabled': enabled,
    'maxMinutes': maxMinutes,
  };
}

class RecommendationCandidate {
  final ContentMetadata content;
  final double score;
  final String reason;
  final List<String> evidence;
  final Map<String, double> factors;
  const RecommendationCandidate(
    this.content,
    this.score,
    this.reason,
    this.evidence,
    this.factors,
  );
}

class RecommendationDecision {
  final String id, contentId, day, reason, ruleVersion;
  final double score;
  final List<String> evidence;
  final Map<String, double> factors;
  const RecommendationDecision({
    required this.id,
    required this.contentId,
    required this.day,
    required this.reason,
    required this.score,
    required this.evidence,
    required this.factors,
    this.ruleVersion = 'rules-1',
  });
  Map<String, dynamic> toJson() => {
    'id': id,
    'contentId': contentId,
    'day': day,
    'reason': reason,
    'score': score,
    'evidence': evidence,
    'factors': factors,
    'ruleVersion': ruleVersion,
  };
  factory RecommendationDecision.fromJson(Map<String, dynamic> j) =>
      RecommendationDecision(
        id: j['id'] as String,
        contentId: j['contentId'] as String,
        day: j['day'] as String,
        reason: j['reason'] as String,
        score: (j['score'] as num).toDouble(),
        evidence: List<String>.from(j['evidence'] as List),
        factors: (j['factors'] as Map).map(
          (k, v) => MapEntry(k as String, (v as num).toDouble()),
        ),
        ruleVersion: j['ruleVersion'] as String,
      );
}

class RecommendationFeedback {
  final String id, decisionId, day;
  final FeedbackKind kind;
  const RecommendationFeedback(this.id, this.decisionId, this.day, this.kind);
  Map<String, dynamic> toJson() => {
    'id': id,
    'decisionId': decisionId,
    'day': day,
    'kind': kind.name,
  };
  factory RecommendationFeedback.fromJson(Map<String, dynamic> j) =>
      RecommendationFeedback(
        j['id'] as String,
        j['decisionId'] as String,
        j['day'] as String,
        FeedbackKind.values.byName(j['kind'] as String),
      );
}

/// Existing DemoState.User remains the single identity. No duplicate PII model.
abstract interface class CoreEventSink {
  bool record(ActivityEvent event);
}

abstract interface class LocalRecommendationStrategy {
  List<RecommendationCandidate> rank(
    List<ContentMetadata> catalog,
    DateTime now,
  );
}
