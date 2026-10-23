import 'package:flutter_test/flutter_test.dart';
import 'package:ustoz_jurnalist/data/catalog.dart';
import 'package:ustoz_jurnalist/repositories/local_repository.dart';
import 'package:ustoz_jurnalist/features/fake_news/engine.dart';
import 'package:ustoz_jurnalist/features/fake_news/scenarios.dart';

FakeRoundResult play(FakeRole role, String id, {bool wrong = false}) {
  final s = ScenarioRepository.byId('bridge');
  final troll = role == FakeRole.troll;
  return FakeRoundResult(
    id,
    role,
    s.id,
    troll ? null : 'doubt',
    troll ? 'vahima' : null,
    troll
        ? []
        : (wrong
              ? ['social']
              : (role == FakeRole.tahlilchi
                    ? ['official', 'date']
                    : ['official'])),
    troll ? (wrong ? 'social' : 'official') : (wrong ? 'real' : 'fake'),
    wrong ? (troll ? 55 : 10) : 100,
    !wrong,
    wrong
        ? [
            troll ? 'missed-debunk-source' : 'wrong-classification',
            if (!troll) 'unsupported-source',
          ]
        : [],
    DateTime(2026, 10, 17, 12).toIso8601String(),
  );
}

void main() {
  test(
    'Historical results survive upgrade with SOLO records and no CV award',
    () async {
      final repo = MemoryRepository();
      final original = DemoState().toJson();
      original['fakeNewsRounds'] = [
        for (final role in FakeRole.values) play(role, role.name).toJson(),
      ];
      await repo.write(original);
      final state = await DemoState.restore(repo);
      expect(state.readOnly, false);
      expect(state.fakeNewsRounds.length, 3);
      expect(state.soloRecords, isEmpty);
      state.saveSoloSession(null);
      await state.flush();
      final restored = await DemoState.restore(repo);
      expect(
        restored.fakeNewsRounds.map((r) => r.toJson()).toList(),
        original['fakeNewsRounds'],
      );
      expect(restored.ratingEvents, isEmpty);
    },
  );
  test('Old schema without either game field remains readable', () async {
    final repo = MemoryRepository();
    final old = DemoState().toJson()
      ..remove('fakeNewsRounds')
      ..remove('soloRecords')
      ..remove('soloSession');
    await repo.write(old);
    final state = await DemoState.restore(repo);
    expect(state.readOnly, false);
    expect(state.soloRecords, isEmpty);
  });
  test(
    'Invalid historical scores are quarantined without blocking the profile',
    () async {
      final repo = MemoryRepository();
      final old = DemoState().toJson();
      final forged = play(FakeRole.muhbir, 'bad').toJson()..['score'] = 1;
      old['fakeNewsRounds'] = [forged];
      await repo.write(old);
      final state = await DemoState.restore(repo);
      expect(state.readOnly, false);
      expect(state.fakeNewsRounds, isEmpty);
      expect(state.quarantined['fakeNewsRounds:0'], forged);
      expect(state.recoveryNotice, isNotNull);
      expect((await repo.read())!['fakeNewsRounds'], [forged]);
    },
  );
}
