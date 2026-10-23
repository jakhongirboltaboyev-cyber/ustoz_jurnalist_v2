import 'dart:math';

import 'engine.dart';
import 'scenarios.dart';

enum SoloStage { briefing, newsroom, investigation, court, result }

class SoloClue {
  final String id, title, text;
  final int? suspect;
  const SoloClue(this.id, this.title, this.text, [this.suspect]);
  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'text': text,
    'suspect': suspect,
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

int botVote(BotView view, Random random) {
  final scores = <int, int>{
    for (final i in view.candidates)
      if (i != view.self) i: 0,
  };
  for (final c in view.clues) {
    if (scores.containsKey(c.suspect)) {
      scores[c.suspect!] = scores[c.suspect!]! + (c.id == 'audit' ? 3 : 1);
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
  bool get journalistsWon => finished && convicted == troll;
  bool get won =>
      role == FakeRole.troll ? finished && !journalistsWon : journalistsWon;
  FakeScenario get scenario => ScenarioRepository.byId(scenarioId);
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
    if (role != FakeRole.troll && !journalistsWon && finished) 'wrong-suspect',
  ];
  int get score =>
      ((won ? 60 : 0) +
              min(30, checked.length * 10) +
              (_published.isNotEmpty ? 10 : 0))
          .clamp(0, 100)
          .toInt();
  SoloGame({required this.seed, required this.role, required this.scenarioId}) {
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
        '${names[troll]} xabar sarlavhasini tasdiqlanmagan shaklga o‘zgartirdi. Imzolangan lokal jurnal.',
        troll,
      ),
      SoloClue(
        'context',
        'Ikkinchi guvoh',
        'Anonim izoh ${names[(troll + 1) % 6]}ni ayblaydi. Tasdiqlanmagan gumon; imzolangan tahrir izi bilan solishtiring.',
        (troll + 1) % 6,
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
        if (i == trace.suspect) {
          _published.add(trace.id);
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
          votes[i] = botVote(viewFor(i), Random(seed + i * 173));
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
    _actions.add({'kind': kind, 'value': ?value});
  }

  Map<String, dynamic> toJson() => {
    'version': 2,
    'seed': seed,
    'role': role.name,
    'scenarioId': scenarioId,
    'actions': _actions,
  };
  factory SoloGame.fromJson(Map<String, dynamic> j) {
    if (j['version'] != 2) throw const FormatException('Unknown SOLO version');
    final g = SoloGame(
      seed: j['seed'] as int,
      role: FakeRole.values.byName(j['role'] as String),
      scenarioId: j['scenarioId'] as String,
    );
    final actions = j['actions'] as List;
    if (actions.length > 20) throw const FormatException('Too many actions');
    for (final a in actions) {
      g.act(a['kind'] as String, a['value'] as String?);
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
