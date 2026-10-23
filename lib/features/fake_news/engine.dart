import 'dart:math';

enum FakeRole { muhbir, tahlilchi, troll }

extension RoleInfo on FakeRole {
  String get label => switch (this) {
    FakeRole.muhbir => 'Muhbir',
    FakeRole.tahlilchi => 'Tahlilchi',
    FakeRole.troll => 'Troll',
  };
  String get emoji => switch (this) {
    FakeRole.muhbir => '🎙️',
    FakeRole.tahlilchi => '🔎',
    FakeRole.troll => '🎭',
  };
  int get checkLimit => this == FakeRole.muhbir
      ? 1
      : this == FakeRole.tahlilchi
      ? 2
      : 0;
}

class FakeEvidence {
  final String id, icon, label, description, detail;
  final int strength;
  const FakeEvidence(
    this.id,
    this.icon,
    this.label,
    this.description,
    this.detail,
    this.strength,
  );
  factory FakeEvidence.fromJson(Map<String, dynamic> j) => FakeEvidence(
    j['id'] as String,
    j['icon'] as String,
    j['label'] as String,
    j['desc'] as String,
    j['detail'] as String,
    j['strength'] as int,
  );
}

class FakeScenario {
  final String id,
      icon,
      place,
      kind,
      topic,
      channel,
      headline,
      caption,
      truth,
      primaryCheck,
      explanation;
  final List<FakeEvidence> evidence;
  const FakeScenario(
    this.id,
    this.icon,
    this.place,
    this.kind,
    this.topic,
    this.channel,
    this.headline,
    this.caption,
    this.truth,
    this.primaryCheck,
    this.explanation,
    this.evidence,
  );
  factory FakeScenario.fromJson(Map<String, dynamic> j) => FakeScenario(
    j['id'] as String,
    j['icon'] as String,
    j['place'] as String,
    j['kind'] as String,
    j['topic'] as String,
    j['channel'] as String,
    j['headline'] as String,
    j['caption'] as String,
    j['truth'] as String,
    j['check'] as String,
    j['explain'] as String,
    List.unmodifiable(
      (j['checks'] as List).map(
        (x) => FakeEvidence.fromJson(Map<String, dynamic>.from(x as Map)),
      ),
    ),
  );
  Map<String, dynamic> toJson() => {
    'id': id,
    'icon': icon,
    'place': place,
    'kind': kind,
    'topic': topic,
    'channel': channel,
    'headline': headline,
    'caption': caption,
    'truth': truth,
    'check': primaryCheck,
    'explain': explanation,
    'checks': [
      for (final e in evidence)
        {
          'id': e.id,
          'icon': e.icon,
          'label': e.label,
          'desc': e.description,
          'detail': e.detail,
          'strength': e.strength,
        },
    ],
  };
  FakeEvidence check(String id) => evidence.firstWhere((e) => e.id == id);
  bool supports(FakeRole role) => role != FakeRole.troll || truth != 'real';
}

const tactics = {
  'vahima': '🚨 Vahima',
  'sizdirish': '📄 Soxta sizdirish',
  'janjal': '🎭 Janjal',
};
const classifications = {
  'real': 'Haqiqiy',
  'fake': 'Soxta',
  'misleading': 'Chalg‘ituvchi',
};

class FakeRoundResult {
  final String id, scenarioId, decision, completedAt;
  final FakeRole role;
  final String? impression, tactic;
  final List<String> checks, errors;
  final int score;
  final bool correct;
  const FakeRoundResult(
    this.id,
    this.role,
    this.scenarioId,
    this.impression,
    this.tactic,
    this.checks,
    this.decision,
    this.score,
    this.correct,
    this.errors,
    this.completedAt,
  );
  Map<String, dynamic> toJson() => {
    'version': 1,
    'id': id,
    'role': role.name,
    'scenarioId': scenarioId,
    'impression': impression,
    'tactic': tactic,
    'checks': checks,
    'decision': decision,
    'score': score,
    'correct': correct,
    'errors': errors,
    'completedAt': completedAt,
  };
  factory FakeRoundResult.fromJson(Map<String, dynamic> j) {
    if (j['version'] != 1) throw const FormatException('Unknown game result');
    final r = FakeRoundResult(
      j['id'] as String,
      FakeRole.values.byName(j['role'] as String),
      j['scenarioId'] as String,
      j['impression'] as String?,
      j['tactic'] as String?,
      List<String>.from(j['checks'] as List),
      j['decision'] as String,
      j['score'] as int,
      j['correct'] as bool,
      List<String>.from(j['errors'] as List),
      j['completedAt'] as String,
    );
    if (r.id.isEmpty || r.score < 0 || r.score > 100) {
      throw const FormatException('Invalid game result');
    }
    DateTime.parse(r.completedAt);
    return r;
  }
}

/// Historical v1 data remains readable; there is no playable v1 engine.
void validateResult(FakeRoundResult r, FakeScenario s) {
  if (!s.supports(r.role) ||
      r.checks.toSet().length != r.checks.length ||
      r.checks.length > r.role.checkLimit) {
    throw const FormatException('Invalid historical checks');
  }
  final troll = r.role == FakeRole.troll;
  if (troll
      ? !tactics.containsKey(r.tactic)
      : !['trust', 'doubt'].contains(r.impression)) {
    throw const FormatException('Invalid historical action');
  }
  if (!troll &&
      (r.checks.isEmpty || !classifications.containsKey(r.decision))) {
    throw const FormatException('Invalid historical decision');
  }
  final quality = r.checks.fold<int>(
    0,
    (sum, id) => sum + s.check(id).strength,
  );
  final correct = troll
      ? s.check(r.decision).strength == 2
      : r.decision == s.truth;
  final raw = troll
      ? (r.tactic == s.kind ? 55 : 25) + (correct ? 45 : 0)
      : (correct ? (r.role == FakeRole.muhbir ? 70 : 60) : 0) +
            min(r.role == FakeRole.muhbir ? 20 : 30, quality * 10) +
            (r.impression == 'doubt' ? 10 : 0);
  final errors = <String>[
    if (!correct) troll ? 'missed-debunk-source' : 'wrong-classification',
    if (!troll && quality == 0) 'unsupported-source',
    if (!troll && r.impression == 'trust' && s.truth != 'real')
      'initial-unverified-trust',
    if (troll && r.tactic != s.kind) 'tactic-mismatch',
  ];
  if (r.score != raw.clamp(0, 100) ||
      r.correct != correct ||
      r.errors.join('|') != errors.join('|')) {
    throw const FormatException('Historical result mismatch');
  }
}
