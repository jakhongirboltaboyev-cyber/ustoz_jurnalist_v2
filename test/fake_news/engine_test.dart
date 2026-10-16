import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:ustoz_jurnalist/features/fake_news/engine.dart';
import 'package:ustoz_jurnalist/features/fake_news/scenarios.dart';

void main() {
  test('Nine original fictional cases and role availability are preserved', () {
    final cases = ScenarioRepository.scenarios;
    expect(cases.length, 9);
    expect(cases.map((x) => x.id).toSet().length, 9);
    expect(cases.every((s) => s.place.startsWith('Xayoliy')), true);
    expect(cases.where((s) => s.supports(FakeRole.troll)).length, 6);
  });
  test(
    'All 540 original JS finish vectors produce exactly the same Dart scores',
    () {
      final rows = jsonDecode(
        File('test/fixtures/fake_news_js_parity.json').readAsStringSync(),
      ) as List;
      expect(rows.length, 540);
      for (final row in rows) {
        final r = FakeRound(
          FakeRole.values.byName(row['role'] as String),
          ScenarioRepository.byId(row['scenario'] as String),
        );
        if (r.role == FakeRole.troll) {
          r.chooseTactic(row['tactic'] as String);
        } else {
          r.chooseImpression(row['first'] as String);
        }
        r.next();
        for (final id in row['checks'] as List) {
          expect(r.inspect(id as String), true);
        }
        r.next();
        r.chooseDecision(row['decision'] as String);
        final result = r.finish('vector', DateTime(2026, 10, 16));
        expect(result.score, row['score'], reason: row.toString());
        expect(r.finish('again', DateTime.now()), same(result));
      }
    },
  );
  test('Budgets, duplicate evidence and stage transitions are enforced', () {
    final reporter = FakeRound(
      FakeRole.muhbir,
      ScenarioRepository.byId('bridge'),
    );
    expect(() => reporter.next(), throwsStateError);
    expect(() => reporter.finish('early', DateTime.now()), throwsStateError);
    reporter.chooseImpression('doubt');
    reporter.next();
    expect(reporter.inspect('social'), true);
    expect(reporter.inspect('social'), false);
    expect(reporter.inspect('official'), false);
    reporter.next();
    expect(() => reporter.inspect('date'), throwsStateError);
    final analyst = FakeRound(
      FakeRole.tahlilchi,
      ScenarioRepository.byId('bridge'),
    );
    analyst.chooseImpression('doubt');
    analyst.next();
    expect(analyst.inspect('official'), true);
    expect(analyst.inspect('date'), true);
    expect(analyst.inspect('social'), false);
  });
  test(
    'Troll has a distinct tactic, simulated reaction and debunk decision',
    () {
      final troll = FakeRound(
        FakeRole.troll,
        ScenarioRepository.byId('concert'),
      );
      expect(() => troll.chooseImpression('trust'), throwsStateError);
      troll.chooseTactic('janjal');
      expect(troll.audienceReaction, 74);
      troll.next();
      expect(() => troll.inspect('video'), throwsStateError);
      troll.next();
      troll.chooseDecision('video');
      final r = troll.finish('t', DateTime.now());
      expect(r.score, 100);
      expect(r.correct, true);
      expect(r.checks, isEmpty);
      expect(
        () => FakeRound(FakeRole.troll, ScenarioRepository.byId('library')),
        throwsArgumentError,
      );
    },
  );
  test(
    'Each of 24 allowed role/scenario combinations completes and roundtrips',
    () {
      var total = 0;
      for (final role in FakeRole.values) {
        for (final s in ScenarioRepository.scenarios.where(
          (s) => s.supports(role),
        )) {
          final g = FakeRound(role, s);
          if (role == FakeRole.troll) {
            g.chooseTactic(s.kind);
          } else {
            g.chooseImpression('doubt');
          }
          g.next();
          if (role != FakeRole.troll) {
            for (final e
                in s.evidence
                    .where((e) => e.strength == 2)
                    .take(role.checkLimit)) {
              g.inspect(e.id);
            }
          }
          g.next();
          g.chooseDecision(
            role == FakeRole.troll
                ? s.evidence.firstWhere((e) => e.strength == 2).id
                : s.truth,
          );
          final r = g.finish('round${total++}', DateTime(2026, 10, 16));
          expect(r.score, 100);
          expect(FakeRoundResult.fromJson(r.toJson()).toJson(), r.toJson());
        }
      }
      expect(total, 24);
    },
  );
  test(
    'Replay avoids the last four eligible cases, malformed results fail',
    () {
      final s = chooseScenario(ScenarioRepository.scenarios, FakeRole.muhbir, [
        'bridge',
        'concert',
        'library',
        'exam',
      ], Random(1));
      expect(['bridge', 'concert', 'library', 'exam'], isNot(contains(s.id)));
      expect(
        () => chooseScenario([], FakeRole.muhbir, [], Random(1)),
        throwsStateError,
      );
      expect(
        () => FakeRoundResult.fromJson({'version': 99}),
        throwsFormatException,
      );
    },
  );
}
