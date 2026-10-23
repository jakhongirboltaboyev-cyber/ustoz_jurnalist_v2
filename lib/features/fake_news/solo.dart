import 'dart:math';

import 'engine.dart';
import 'scenarios.dart';

enum SoloStage { briefing, newsroom, investigation, court, result }

class SoloClue {
  final String id, title, text;
  final int? suspect;
  final List<int> alternatives;
  const SoloClue(
    this.id,
    this.title,
    this.text, [
    this.suspect,
    this.alternatives = const [],
  ]);
  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'text': text,
    'suspect': suspect,
    'alternatives': alternatives,
  };
}

/// A bot receives this view only. No scenario truth or other players' roles.
class BotView {
  final int self;
  final FakeRole ownRole;
  final List<SoloClue> clues;
  final List<int> candidates;
  const BotView(this.self, this.ownRole, this.clues, this.candidates);
}

int botVote(BotView view, Random random, {bool legacy = false}) {
  final scores = <int, int>{
    for (final i in view.candidates)
      if (i != view.self) i: 0,
  };
  for (final c in view.clues) {
    if (!legacy && c.id == 'context') {
      continue; // An anonymous allegation is not evidence.
    }
    for (final target in {
      if (c.suspect != null) c.suspect!,
      ...c.alternatives,
    }) {
      if (scores.containsKey(target)) {
        scores[target] =
            scores[target]! +
            (c.id == 'verified'
                ? 6
                : c.id == 'audit'
                ? 3
                : 1);
      }
    }
  }
  // Troll knows only their own identity and the same observed clues.
  if (scores.isEmpty) throw StateError('No candidates');
  final highest = scores.values.reduce(max);
  final tied = scores.keys.where((i) => scores[i] == highest).toList();
  return tied[random.nextInt(tied.length)];
}

class SoloGame {
  static const names = ['Siz', 'Aziz', 'Madina', 'Kamron', 'Lola', 'Bek'];
  final int seed;
  final String scenarioId;
  final FakeRole role;
  final int rulesVersion;
  String? coreSessionId;
  FakeScenario? _scenarioSnapshot;
  Map<String, dynamic>? _frozenOutcome;
  final List<Map<String, dynamic>> _actions = [];
  late final List<FakeRole> _roles;
  late final List<SoloClue> _clues;
  final Map<int, List<String>> _known = {};
  final Set<String> _published = {};
  final List<String> messages = [];
  final Map<int, int> votes = {};
  SoloStage stage = SoloStage.briefing;
  String? article;
  String? tactic;
  String get publication => role == FakeRole.troll
      ? switch (tactic) {
          'vahima' => 'SHOSHILING! ${scenario.headline.toUpperCase()}',
          'sizdirish' => '«Maxfiy hujjat» da’vosi: ${scenario.headline}',
          _ => 'Kontekstsiz bahs: ${scenario.headline}',
        }
      : '${classifications[article] ?? "Tekshirilmoqda"}: ${scenario.headline}';
  String? checkedPerson;
  int? convicted;
  bool get finished => stage == SoloStage.result;
  int get troll => _roles.indexOf(FakeRole.troll);
  bool get journalistsWon =>
      _frozenOutcome?['journalistsWon'] as bool? ??
      (finished && convicted == troll);
  bool get won =>
      _frozenOutcome?['won'] as bool? ??
      (role == FakeRole.troll ? finished && !journalistsWon : journalistsWon);
  FakeScenario get scenario =>
      _scenarioSnapshot ?? ScenarioRepository.byId(scenarioId);
  List<String> get checked => List.unmodifiable(_known[0]!);
  List<SoloClue> get visibleClues => List.unmodifiable(
    _clues.where((c) => _known[0]!.contains(c.id) || _published.contains(c.id)),
  );
  List<SoloClue> get publicClues =>
      List.unmodifiable(_clues.where((c) => _published.contains(c.id)));
  List<Map<String, dynamic>> get actions => List.unmodifiable(
    _actions.map((a) => Map<String, dynamic>.unmodifiable(a)),
  );
  int get checkLimit => role == FakeRole.tahlilchi ? 3 : 2;
  List<String> get errors => [
    if (role != FakeRole.troll && article != scenario.truth)
      'wrong-classification',
    if (checked.isEmpty) 'unsupported-source',
    if (role != FakeRole.troll &&
        finished &&
        (rulesVersion == 2 ? !journalistsWon : votes[0] != troll))
      'wrong-suspect',
  ];
  int get score {
    if (_frozenOutcome != null) return _frozenOutcome!['score'] as int;
    if (rulesVersion == 2) {
      return ((won ? 60 : 0) +
              min(30, checked.length * 10) +
              (_published.isNotEmpty ? 10 : 0))
          .clamp(0, 100)
          .toInt();
    }
    if (role == FakeRole.troll) {
      return ((won ? 50 : 0) +
              (tactic != null ? 20 : 0) +
              (checked.contains('source') ? 20 : 0) +
              (finished ? 10 : 0))
          .clamp(0, 100)
          .toInt();
    }
    return ((won ? 20 : 0) +
            (article == scenario.truth ? 40 : 0) +
            (finished && votes[0] == troll ? 30 : 0) +
            (checked.contains('source') ? 10 : 0))
        .clamp(0, 100)
        .toInt();
  }

  SoloGame({
    required this.seed,
    required this.role,
    required this.scenarioId,
    this.rulesVersion = 3,
  }) {
    if (![2, 3].contains(rulesVersion)) {
      throw const FormatException('Unknown SOLO rules');
    }
    ScenarioRepository.byId(scenarioId);
    final other = [
      FakeRole.muhbir,
      FakeRole.muhbir,
      FakeRole.muhbir,
      FakeRole.tahlilchi,
      FakeRole.tahlilchi,
      FakeRole.troll,
    ]..remove(role);
    other.shuffle(Random(seed));
    _roles = [role, ...other];
    final auditPair = [troll, (troll + 2) % 6]..shuffle(Random(seed + 947));
    final rumorTarget = rulesVersion == 2
        ? (troll + 1) % 6
        : Random(seed + 431).nextInt(6);
    _clues = [
      SoloClue('source', 'Manba', scenario.check(scenario.primaryCheck).detail),
      SoloClue(
        'photo',
        'Qo‘shimcha manba',
        scenario.evidence
            .firstWhere((e) => e.id != scenario.primaryCheck)
            .detail,
      ),
      SoloClue(
        'audit',
        'Tahrir izi',
        rulesVersion == 2
            ? '${names[troll]} xabar sarlavhasini tasdiqlanmagan shaklga o‘zgartirdi. Imzolangan lokal jurnal.'
            : 'Tahrir ikki kirishdan birida amalga oshgan: ${names[auditPair[0]]} yoki ${names[auditPair[1]]}. Muallifni qo‘shimcha tergov bilan tekshiring.',
        rulesVersion == 2 ? troll : auditPair[0],
        rulesVersion == 2 ? const [] : [auditPair[1]],
      ),
      SoloClue(
        'context',
        'Ikkinchi guvoh',
        'Anonim izoh ${names[rumorTarget]}ni ayblaydi. Tasdiqlanmagan gumon; imzolangan tahrir izi bilan solishtiring.',
        rumorTarget,
      ),
    ];
    for (var i = 0; i < 6; i++) {
      _known[i] = [];
    }
  }
  BotView viewFor(int i) => BotView(
    i,
    _roles[i],
    _clues
        .where((c) => _known[i]!.contains(c.id) || _published.contains(c.id))
        .toList(),
    List.generate(6, (i) => i),
  );
  List<String> get clueIds => _clues.map((c) => c.id).toList();
  String clueTitle(String id) => _clues.firstWhere((c) => c.id == id).title;
  FakeRole revealedRole(int i) {
    if (!finished && i != 0) throw StateError('Hidden role');
    return _roles[i];
  }

  void act(String kind, [String? value]) {
    if (finished) throw StateError('Match finished');
    switch (kind) {
      case 'start':
        if (stage != SoloStage.briefing) throw StateError('Not briefing');
        stage = SoloStage.newsroom;
      case 'inspect':
        if (stage != SoloStage.newsroom ||
            checked.length >= checkLimit ||
            !clueIds.contains(value) ||
            checked.contains(value)) {
          throw StateError('Invalid check');
        }
        _known[0]!.add(value!);
      case 'prepare':
        if (stage != SoloStage.newsroom ||
            !(role == FakeRole.troll
                ? tactics.containsKey(value)
                : classifications.containsKey(value))) {
          throw StateError('Invalid article');
        }
        if (role == FakeRole.troll) {
          tactic = value;
        } else {
          article = value;
        }
      case 'publish':
        if (stage != SoloStage.newsroom ||
            checked.isEmpty ||
            (role == FakeRole.troll ? tactic == null : article == null)) {
          throw StateError('Prepare and check first');
        }
        if (value != null && !checked.contains(value)) {
          throw StateError('Unseen evidence');
        }
        final manipulation = role == FakeRole.troll
            ? tactic!
            : tactics.keys.elementAt(seed % tactics.length);
        if (value != null &&
            !(role == FakeRole.troll && manipulation == 'janjal')) {
          _published.add(value);
        }
        if (manipulation == 'sizdirish') {
          _published.add('context');
          messages.add(
            'Maydonga «maxfiy hujjat» niqobidagi tasdiqlanmagan gumon chiqarildi.',
          );
        } else if (manipulation == 'janjal') {
          messages.add('Bahs tufayli Troll o‘z dalilini jamoaga bermadi.');
        } else {
          messages.add(
            'Vahimali sarlavha bitta Muhbirni faqat qo‘shimcha manbaga chalg‘itdi.',
          );
        }
        var distracted = false;
        messages.add(
          role == FakeRole.troll
              ? 'Siz: xayoliy xabarga manipulyatsiya qo‘lladingiz.'
              : 'Siz: ${classifications[article]} xulosa e’lon qildingiz.',
        );
        // Each bot independently checks a limited sample. Nobody reads hidden roles.
        for (var i = 1; i < 6; i++) {
          final pool = clueIds..shuffle(Random(seed + i * 71));
          if (manipulation == 'vahima' &&
              !distracted &&
              _roles[i] == FakeRole.muhbir) {
            pool.remove('photo');
            pool.insert(0, 'photo');
            distracted = true;
          }
          _known[i]!.addAll(pool.take(_roles[i] == FakeRole.tahlilchi ? 2 : 1));
          if (rulesVersion == 2) {
            if (_roles[i] == FakeRole.troll) {
              messages.add(
                '${names[i]}: sarlavhani darhol ulashishni taklif qildi.',
              );
            } else {
              final visible = viewFor(i).clues;
              final useful = visible.where((c) => c.suspect != null).toList();
              final c = useful.isNotEmpty ? useful.first : visible.first;
              _published.add(c.id);
              messages.add(
                '${names[i]}: «${c.title}» dalilini ochiq e’lon qildi.',
              );
            }
          } else {
            final visible = viewFor(i).clues;
            final shareable = visible
                .where(
                  (c) =>
                      c.id != 'context' &&
                      !(_roles[i] == FakeRole.troll &&
                          (c.suspect == i || c.alternatives.contains(i))),
                )
                .toList();
            if (shareable.isNotEmpty) {
              final c =
                  shareable[Random(seed + i * 19).nextInt(shareable.length)];
              _published.add(c.id);
              messages.add('${names[i]}: «${c.title}» dalilini solishtiring.');
            } else {
              messages.add(
                '${names[i]}: Hozircha xulosa uchun dalilim yetarli emas.',
              );
            }
          }
        }
        stage = SoloStage.investigation;
      case 'investigate':
        if (stage != SoloStage.investigation || checkedPerson != null) {
          throw StateError('One investigation');
        }
        final i = int.parse(value!);
        if (i < 1 || i > 5) throw StateError('Invalid player');
        checkedPerson = value;
        // A witnessed signed action, not an oracle role reveal.
        final trace = _clues[2];
        if (i == (rulesVersion == 2 ? trace.suspect : troll)) {
          if (rulesVersion == 2) {
            _published.add(trace.id);
          } else {
            _clues.add(
              SoloClue(
                'verified',
                'Tasdiqlangan tahrir',
                '${names[i]}ning o‘zgartirish imzosi manba jurnali bilan tasdiqlandi.',
                i,
              ),
            );
            _published.add('verified');
          }
          messages.add(
            'Tergov: ${names[i]}ning imzolangan tahrir izi topildi.',
          );
        } else {
          messages.add(
            'Tergov: ${names[i]}ga qarshi yangi dalil topilmadi. Bu aybsizlik kafolati emas.',
          );
        }
      case 'court':
        if (stage != SoloStage.investigation || checkedPerson == null) {
          throw StateError('Investigate first');
        }
        stage = SoloStage.court;
      case 'vote':
        if (stage != SoloStage.court) throw StateError('Not court');
        final target = int.parse(value!);
        if (target < 1 || target > 5) throw StateError('Invalid vote');
        votes[0] = target;
        for (var i = 1; i < 6; i++) {
          votes[i] = botVote(
            viewFor(i),
            Random(seed + i * 173),
            legacy: rulesVersion == 2,
          );
        }
        final tally = <int, int>{};
        for (final v in votes.values) {
          tally[v] = (tally[v] ?? 0) + 1;
        }
        final high = tally.values.reduce(max);
        final leaders = tally.keys.where((i) => tally[i] == high).toList();
        // A unique candidate needs a strict majority: no tie-breaking oracle.
        convicted = leaders.length == 1 && high >= 4 ? leaders.single : null;
        stage = SoloStage.result;
      default:
        throw ArgumentError('Unknown action');
    }
    if (kind == 'prepare' &&
        _actions.isNotEmpty &&
        _actions.last['kind'] == 'prepare') {
      _actions[_actions.length - 1] = {'kind': kind, 'value': ?value};
    } else {
      _actions.add({'kind': kind, 'value': ?value});
    }
  }

  Map<String, dynamic> _outcome() => {
    'score': score,
    'won': won,
    'journalistsWon': journalistsWon,
    'votes': {for (final e in votes.entries) e.key.toString(): e.value},
    'convicted': convicted,
  };
  Map<String, dynamic> toJson() => {
    'version': 3,
    'rulesVersion': rulesVersion,
    'seed': seed,
    'role': role.name,
    'scenarioId': scenarioId,
    'coreSessionId': coreSessionId,
    'roles': _roles.map((r) => r.name).toList(),
    'scenario': scenario.toJson(),
    'clues': _clues
        .where((c) => c.id != 'verified')
        .map((c) => c.toJson())
        .toList(),
    'actions': _actions.map((a) => Map<String, dynamic>.from(a)).toList(),
    if (finished) 'outcome': _outcome(),
  };
  factory SoloGame.fromJson(Map<String, dynamic> j) {
    if (![2, 3].contains(j['version'])) {
      throw const FormatException('Unknown SOLO version');
    }
    final g = SoloGame(
      seed: j['seed'] as int,
      role: FakeRole.values.byName(j['role'] as String),
      scenarioId: j['scenarioId'] as String,
      rulesVersion: j['version'] == 2 ? 2 : j['rulesVersion'] as int,
    );
    g.coreSessionId = j['coreSessionId'] as String?;
    if (j['version'] == 3) {
      final roles = (j['roles'] as List)
          .map((r) => FakeRole.values.byName(r as String))
          .toList();
      if (roles.length != 6 ||
          roles[0] != g.role ||
          roles.where((r) => r == FakeRole.troll).length != 1 ||
          roles.where((r) => r == FakeRole.tahlilchi).length != 2) {
        throw const FormatException('Invalid roles');
      }
      g._roles
        ..clear()
        ..addAll(roles);
      g._scenarioSnapshot = FakeScenario.fromJson(
        Map<String, dynamic>.from(j['scenario'] as Map),
      );
      if (g.scenario.id != g.scenarioId) {
        throw const FormatException('Scenario mismatch');
      }
      final clues = (j['clues'] as List)
          .map(
            (x) => SoloClue(
              x['id'] as String,
              x['title'] as String,
              x['text'] as String,
              x['suspect'] as int?,
              List<int>.from(x['alternatives'] as List? ?? []),
            ),
          )
          .toList();
      if (clues.length != 4 ||
          clues.map((c) => c.id).toSet().length != 4 ||
          !clues.map((c) => c.id).toSet().containsAll([
            'source',
            'photo',
            'audit',
            'context',
          ]) ||
          clues.any(
            (c) => [
              if (c.suspect != null) c.suspect!,
              ...c.alternatives,
            ].any((i) => i < 0 || i > 5),
          )) {
        throw const FormatException('Invalid clues');
      }
      g._clues
        ..clear()
        ..addAll(clues);
    }
    final actions = j['actions'] as List;
    if (actions.length > 20000) {
      throw const FormatException('Oversized legacy history');
    }
    for (final a in actions) {
      g.act(a['kind'] as String, a['value'] as String?);
    }
    if (j['outcome'] != null) {
      if (!g.finished) throw const FormatException('Premature outcome');
      final o = Map<String, dynamic>.from(j['outcome'] as Map);
      final savedVotes = Map<String, dynamic>.from(o['votes'] as Map);
      final expectedVotes = Map<String, dynamic>.from(
        g._outcome()['votes'] as Map,
      );
      if (o['score'] != g.score ||
          o['won'] != g.won ||
          o['journalistsWon'] != g.journalistsWon ||
          o['convicted'] != g.convicted ||
          savedVotes.length != expectedVotes.length ||
          !expectedVotes.entries.every((e) => savedVotes[e.key] == e.value)) {
        throw const FormatException('Outcome mismatch');
      }
      g._frozenOutcome = Map.unmodifiable(o);
    }
    return g;
  }
}

class SoloRecord {
  final String id, completedAt;
  final SoloGame game;
  SoloRecord(this.id, this.completedAt, this.game) {
    if (id.isEmpty || !game.finished) {
      throw const FormatException('Incomplete SOLO result');
    }
    DateTime.parse(completedAt);
  }
  Map<String, dynamic> toJson() => {
    'id': id,
    'completedAt': completedAt,
    'game': game.toJson(),
  };
  factory SoloRecord.fromJson(Map<String, dynamic> j) => SoloRecord(
    j['id'] as String,
    j['completedAt'] as String,
    SoloGame.fromJson(Map<String, dynamic>.from(j['game'] as Map)),
  );
}
