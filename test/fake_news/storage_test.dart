import 'package:flutter_test/flutter_test.dart';
import 'package:ustoz_jurnalist/data/catalog.dart';
import 'package:ustoz_jurnalist/core/models.dart';
import 'package:ustoz_jurnalist/core/engine.dart';
import 'package:ustoz_jurnalist/repositories/local_repository.dart';
import 'package:ustoz_jurnalist/features/fake_news/engine.dart';
import 'package:ustoz_jurnalist/features/fake_news/scenarios.dart';

FakeRoundResult play(FakeRole role, String id, {bool wrong = false}) {
  final s = ScenarioRepository.byId('bridge');
  final g = FakeRound(role, s);
  if (role == FakeRole.troll) {
    g.chooseTactic('vahima');
  } else {
    g.chooseImpression('doubt');
  }
  g.next();
  if (role != FakeRole.troll) {
    g.inspect(wrong ? 'social' : 'official');
    if (role == FakeRole.tahlilchi && !wrong) g.inspect('date');
  }
  g.next();
  g.chooseDecision(
    role == FakeRole.troll
        ? (wrong ? 'social' : 'official')
        : (wrong ? 'real' : 'fake'),
  );
  return g.finish(id, DateTime(2026, 10, 17, 12));
}

void main() {
  test('All three roles persist exact decisions and core details without CV points', () async {
    final repo = MemoryRepository();
    final s = DemoState(repository: repo);
    s.recordSimulation(true);
    final old = s.ratingEvents.length;
    for (final role in FakeRole.values) {
      s.beginCoreActivity('fake-news:bridge');
      final r = play(role, role.name);
      expect(s.saveFakeNewsRound(r), true);
      expect(s.saveFakeNewsRound(r), false);
    }
    await s.flush();
    final restored = await DemoState.restore(repo);
    expect(restored.readOnly, false);
    expect(restored.fakeNewsRounds.length, 3);
    expect(restored.simulations.length, 1);
    expect(restored.ratingEvents.length, old);
    final events = restored.core.events.values
        .where((e) => e.type == CoreEventType.completed && e.game != null)
        .toList();
    expect(events.length, 3);
    expect(events.map((e) => e.game!.role).toSet(), {
      'muhbir',
      'tahlilchi',
      'troll',
    });
    expect(
      events.every(
        (e) =>
            e.game!.scenarioId == 'bridge' &&
            e.game!.decision.isNotEmpty &&
            e.game!.gameScore == 100,
      ),
      true,
    );
  });
  test(
    'Incorrect checking informs a real free lesson, other cases stay available',
    () {
      final s = DemoState();
      s.saveFakeNewsRound(play(FakeRole.muhbir, 'bad', wrong: true));
      final result = s.fakeNewsRounds.single;
      expect(result.errors, contains('unsupported-source'));
      expect(s.core.events.values.single.outcomes['source'], false);
      expect(
        RecommendationEngine(s.core)
            .rank(s.recommendationCatalog, DateTime(2026, 10, 17, 12))
            .first
            .content
            .id,
        'lesson-source',
      );
      expect(
        s.recommendationCatalog
            .where((c) => c.id.startsWith('fake-news:'))
            .length,
        9,
      );
    },
  );
  test('Old schema without game data remains readable; opt-out keeps only game history', () async {
    final repo = MemoryRepository();
    final old = DemoState().toJson()..remove('fakeNewsRounds');
    await repo.write(old);
    final s = await DemoState.restore(repo);
    expect(s.readOnly, false);
    s.setCoreEnabled(false);
    s.saveFakeNewsRound(play(FakeRole.troll, 'local'));
    await s.flush();
    final r = await DemoState.restore(repo);
    expect(r.fakeNewsRounds.length, 1);
    expect(r.core.events, isEmpty);
  });
  test('Tampered score cannot be saved or restored as verified result', () {
    final s = DemoState();
    final j = play(FakeRole.muhbir, 'bad').toJson();
    j['score'] = 1;
    final forged = FakeRoundResult.fromJson(j);
    expect(() => s.saveFakeNewsRound(forged), throwsFormatException);
    expect(s.fakeNewsRounds, isEmpty);
  });
}
