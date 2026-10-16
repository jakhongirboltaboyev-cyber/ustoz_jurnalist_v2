import 'dart:math';

enum FakeRole { muhbir, tahlilchi, troll }

enum RoundStage { situation, evidence, decision, result }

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
  String get instruction => switch (this) {
    FakeRole.muhbir =>
      '1 manbani tekshiring, mas’uliyatli nashr qarorini qiling.',
    FakeRole.tahlilchi => '2 manbagacha solishtiring, xabarni tasniflang.',
    FakeRole.troll =>
      'Xayoliy usulni sinang, uni fosh qiladigan dalilni toping.',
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

class FakeRound {
  final FakeRole role;
  final FakeScenario scenario;
  RoundStage _stage = RoundStage.situation;
  String? _impression, _tactic, _decision;
  final List<String> _checks = [];
  FakeRoundResult? _result;
  FakeRound(this.role, this.scenario) {
    if (!scenario.supports(role)) {
      throw ArgumentError('Troll uses only fictional deceptive cases');
    }
  }
  RoundStage get stage => _stage;
  String? get impression => _impression;
  String? get tactic => _tactic;
  String? get decision => _decision;
  List<String> get selectedChecks => List.unmodifiable(_checks);
  int get audienceReaction => _tactic == scenario.kind ? 74 : 48;
  bool get canContinue => switch (_stage) {
    RoundStage.situation =>
      role == FakeRole.troll ? _tactic != null : _impression != null,
    RoundStage.evidence => role == FakeRole.troll || _checks.isNotEmpty,
    RoundStage.decision => _decision != null,
    RoundStage.result => false,
  };
  void chooseImpression(String value) {
    if (_stage != RoundStage.situation ||
        role == FakeRole.troll ||
        !['trust', 'doubt'].contains(value)) {
      throw StateError('Invalid impression');
    }
    _impression = value;
  }

  void chooseTactic(String value) {
    if (_stage != RoundStage.situation ||
        role != FakeRole.troll ||
        !tactics.containsKey(value)) {
      throw StateError('Invalid tactic');
    }
    _tactic = value;
  }

  bool inspect(String id) {
    if (_stage != RoundStage.evidence || role == FakeRole.troll) {
      throw StateError('Not an evidence turn');
    }
    scenario.check(id);
    if (_checks.contains(id) || _checks.length >= role.checkLimit) return false;
    _checks.add(id);
    return true;
  }

  void chooseDecision(String value) {
    if (_stage != RoundStage.decision ||
        !(role == FakeRole.troll
            ? scenario.evidence.any((e) => e.id == value)
            : classifications.containsKey(value))) {
      throw StateError('Invalid decision');
    }
    _decision = value;
  }

  void next() {
    if (!canContinue || _stage == RoundStage.decision) {
      throw StateError('Finish decisions separately');
    }
    _stage = RoundStage.values[_stage.index + 1];
  }

  FakeRoundResult finish(String id, DateTime now) {
    if (_result != null) return _result!;
    if (_stage != RoundStage.decision || !canContinue) {
      throw StateError('Incomplete round');
    }
    final correct = role == FakeRole.troll
        ? scenario.check(_decision!).strength == 2
        : _decision == scenario.truth;
    final quality = _checks.fold<int>(
      0,
      (s, id) => s + scenario.check(id).strength,
    );
    final raw = role == FakeRole.troll
        ? (_tactic == scenario.kind ? 55 : 25) + (correct ? 45 : 0)
        : (correct ? (role == FakeRole.muhbir ? 70 : 60) : 0) +
              min(role == FakeRole.muhbir ? 20 : 30, quality * 10) +
              (_impression == 'doubt' ? 10 : 0);
    final errors = <String>[];
    if (!correct) {
      errors.add(
        role == FakeRole.troll
            ? 'missed-debunk-source'
            : 'wrong-classification',
      );
    }
    if (role != FakeRole.troll && quality == 0) {
      errors.add('unsupported-source');
    }
    if (role != FakeRole.troll &&
        _impression == 'trust' &&
        scenario.truth != 'real') {
      errors.add('initial-unverified-trust');
    }
    if (role == FakeRole.troll && _tactic != scenario.kind) {
      errors.add('tactic-mismatch');
    }
    _result = FakeRoundResult(
      id,
      role,
      scenario.id,
      _impression,
      _tactic,
      List.unmodifiable(_checks),
      _decision!,
      raw.clamp(0, 100).toInt(),
      correct,
      List.unmodifiable(errors),
      now.toIso8601String(),
    );
    _stage = RoundStage.result;
    return _result!;
  }
}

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

FakeScenario chooseScenario(
  List<FakeScenario> scenarios,
  FakeRole role,
  List<String> recent,
  Random random,
) {
  final eligible = scenarios.where((s) => s.supports(role)).toList();
  if (eligible.isEmpty) throw StateError('No scenario');
  final recentFour = recent.skip(max(0, recent.length - 4)).toSet();
  final fresh = eligible.where((s) => !recentFour.contains(s.id)).toList();
  final pool = fresh.isEmpty ? eligible : fresh;
  return pool[random.nextInt(pool.length)];
}

/// Recompute stored/adapter input: local game points are not trusted as CV points.
void validateResult(FakeRoundResult r, FakeScenario s) {
  final g = FakeRound(r.role, s);
  if (r.role == FakeRole.troll) {
    g.chooseTactic(r.tactic!);
  } else {
    g.chooseImpression(r.impression!);
  }
  g.next();
  for (final check in r.checks) {
    if (!g.inspect(check)) {
      throw const FormatException('Invalid checked evidence');
    }
  }
  g.next();
  g.chooseDecision(r.decision);
  final expected = g.finish(r.id, DateTime.parse(r.completedAt));
  if (expected.score != r.score ||
      expected.correct != r.correct ||
      expected.errors.join('|') != r.errors.join('|')) {
    throw const FormatException('Game result mismatch');
  }
}
