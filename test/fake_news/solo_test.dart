import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:ustoz_jurnalist/features/fake_news/engine.dart';
import 'package:ustoz_jurnalist/features/fake_news/solo.dart';
import 'package:ustoz_jurnalist/features/fake_news/scenarios.dart';
import 'package:ustoz_jurnalist/data/catalog.dart';
import 'package:ustoz_jurnalist/repositories/local_repository.dart';

SoloGame fullGame(FakeRole role, String scenario, int seed, {int? target}) {
  final g = SoloGame(seed: seed, role: role, scenarioId: scenario);
  g.act('start');
  g.act('inspect', 'source');
  g.act('inspect', target == null ? 'audit' : 'photo');
  if (role == FakeRole.tahlilchi) g.act('inspect', 'context');
  g.act('prepare', role == FakeRole.troll ? 'vahima' : g.scenario.truth);
  g.act('publish', target == null ? 'audit' : 'source');
  g.act('investigate', '1');
  g.act('court');
  g.act('vote', '${target ?? (g.troll == 0 ? 1 : g.troll)}');
  return g;
}

void main() {
  for (final role in FakeRole.values) {
    for (final scenario in ScenarioRepository.scenarios) {
      test(
        '${role.name}/${scenario.id}: six participants, full match, replayable state',
        () {
          final g = fullGame(role, scenario.id, 42);
          expect(g.finished, true);
          expect(g.votes.length, 6);
          expect(
            List.generate(
              6,
              g.revealedRole,
            ).where((r) => r == FakeRole.troll).length,
            1,
          );
          expect(
            List.generate(
              6,
              g.revealedRole,
            ).where((r) => r == FakeRole.tahlilchi).length,
            2,
          );
          final restored = SoloGame.fromJson(g.toJson());
          expect(restored.votes, g.votes);
          expect(restored.won, g.won);
          expect(restored.score, g.score);
        },
      );
    }
  }
  test('Bot decisions depend only on own role and observed evidence', () {
    final view = BotView(1, FakeRole.muhbir, [], [0, 1, 2, 3, 4, 5]);
    final initial = botVote(view, Random(12));
    // Hidden changes cannot be supplied: API contains no hidden role table/truth.
    expect(botVote(view, Random(12)), initial);
    final informed = BotView(
      1,
      FakeRole.muhbir,
      [const SoloClue('a', 'audit', 'signed', 4)],
      [0, 1, 2, 3, 4, 5],
    );
    expect(botVote(informed, Random(12)), 4);
    expect(
      botVote(
        BotView(4, FakeRole.troll, informed.clues, [0, 1, 2, 3, 4, 5]),
        Random(1),
      ),
      isNot(4),
    );
  });
  test('Illegal actions and hidden role reads rejected', () {
    final g = SoloGame(seed: 0, role: FakeRole.muhbir, scenarioId: 'bridge');
    expect(() => g.revealedRole(1), throwsStateError);
    expect(() => g.act('vote', '1'), throwsStateError);
    g.act('start');
    expect(() => g.act('publish'), throwsStateError);
    expect(() => g.act('inspect', 'made-up'), throwsStateError);
    g.act('inspect', 'source');
    expect(() => g.act('inspect', 'source'), throwsStateError);
    g.act('inspect', 'photo');
    expect(() => g.act('inspect', 'audit'), throwsStateError);
  });
  test(
    'Strict majority rule, wins and losses are reachable without oracle votes',
    () {
      final outcomes = <bool>{};
      for (var seed = 0; seed < 100; seed++) {
        final g = fullGame(FakeRole.muhbir, 'bridge', seed, target: 1);
        outcomes.add(g.won);
        final tally = <int, int>{};
        for (final v in g.votes.values) {
          tally[v] = (tally[v] ?? 0) + 1;
        }
        if (g.convicted != null) {
          expect(tally[g.convicted], greaterThanOrEqualTo(4));
        }
      }
      expect(outcomes, {true, false});
    },
  );
  test('Interrupted game, completed history, core feedback and CV preserve across restart', () async {
    final repo = MemoryRepository();
    final state = DemoState(repository: repo);
    final prior = state.cv.toJson();
    final ratings = state.ratingEvents.length;
    final g = SoloGame(seed: 8, role: FakeRole.tahlilchi, scenarioId: 'bridge');
    g.act('start');
    g.act('inspect', 'source');
    state.saveSoloSession(g);
    await state.flush();
    final restored = await DemoState.restore(repo);
    expect(restored.readOnly, false);
    expect(restored.soloSession!.checked, ['source']);
    final finished = fullGame(FakeRole.tahlilchi, 'bridge', 8);
    final record = SoloRecord(
      'one',
      DateTime(2026, 10, 22).toIso8601String(),
      finished,
    );
    restored.saveSoloRecord(record);
    restored.saveSoloRecord(record);
    await restored.flush();
    final last = await DemoState.restore(repo);
    expect(last.soloSession, null);
    expect(last.soloRecords.length, 1);
    expect(last.ratingEvents.length, ratings);
    expect(last.cv.toJson(), prior);
    expect(last.core.events.values.where((e) => e.game != null).length, 1);
    expect(last.soloRecords.single.game.actions, finished.actions);
  });
}
