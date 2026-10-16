import 'package:ustoz_jurnalist/features/fake_news/scenarios.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ustoz_jurnalist/data/catalog.dart';
import 'package:ustoz_jurnalist/features/learning.dart';
import 'package:ustoz_jurnalist/features/fake_news/engine.dart';
import 'package:ustoz_jurnalist/ui/design.dart';

Future<void> tap(WidgetTester t, String key) async {
  final f = find.byKey(ValueKey(key));
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

void main() {
  for (final role in FakeRole.values) {
    testWidgets('${role.name}: enter, full round, save, replay and home', (
      t,
    ) async {
      final state = DemoState();
      await t.pumpWidget(
        MaterialApp(
          theme: appTheme(),
          home: Builder(
            builder: (ctx) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.push(
                  ctx,
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        FakeNewsPage(state: state, initialScenarioId: 'bridge'),
                  ),
                ),
                child: const Text('Home entry'),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.text('Home entry'));
      await t.pumpAndSettle();
      await tap(t, 'role-${role.name}');
      await tap(t, 'game-start');
      await tap(t, role == FakeRole.troll ? 'tactic-vahima' : 'first-doubt');
      await tap(t, 'game-next');
      if (role != FakeRole.troll) {
        await tap(t, 'check-official');
        if (role == FakeRole.tahlilchi) await tap(t, 'check-date');
      } else {
        expect(find.text('74% shartli qiziqish'), findsOneWidget);
      }
      await tap(t, 'game-next');
      await tap(
        t,
        role == FakeRole.troll ? 'decision-official' : 'decision-fake',
      );
      await tap(t, 'game-finish');
      expect(state.fakeNewsRounds.length, 1);
      expect(state.fakeNewsRounds.single.score, 100);
      expect(find.text('Natija qurilmada saqlandi.'), findsOneWidget);
      await tap(t, 'game-replay');
      expect(
        find.byKey(
          ValueKey(role == FakeRole.troll ? 'tactic-vahima' : 'first-doubt'),
        ),
        findsOneWidget,
      );
      expect(state.fakeNewsRounds.length, 1);
      await t.pageBack();
      await t.pumpAndSettle();
      await t.pageBack();
      await t.pumpAndSettle();
      expect(find.text('Home entry'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
  testWidgets('Nine cases selectable; 320/390/768 and 1.5 text scale fit', (
    t,
  ) async {
    for (final width in [320.0, 390.0, 768.0]) {
      await t.binding.setSurfaceSize(Size(width, 900));
      await t.pumpWidget(
        MaterialApp(
          theme: appTheme(),
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
            child: FakeNewsPage(
              key: ValueKey(width),
              state: DemoState(),
              initialScenarioId: 'bridge',
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      final field = find.byType(DropdownButtonFormField<String>);
      expect(field, findsOneWidget);
      final widget = t.widget<DropdownButton<String>>(
        find.byType(DropdownButton<String>),
      );
      expect(widget.items!.length, 10);
      await tap(t, 'game-start');
      await tap(t, 'first-doubt');
      await tap(t, 'game-next');
      await tap(t, 'check-official');
      await tap(t, 'game-next');
      await tap(t, 'decision-fake');
      await tap(t, 'game-finish');
      expect(t.takeException(), isNull);
    }
    await t.binding.setSurfaceSize(null);
  });
  testWidgets(
    'Every original scenario opens its exact fictional post in Flutter',
    (t) async {
      for (final scenario in ScenarioRepository.scenarios) {
        await t.pumpWidget(
          MaterialApp(
            theme: appTheme(),
            home: FakeNewsPage(
              key: ValueKey(scenario.id),
              state: DemoState(),
              initialScenarioId: scenario.id,
            ),
          ),
        );
        await t.pumpAndSettle();
        await tap(t, 'game-start');
        expect(find.text(scenario.headline), findsOneWidget);
        expect(t.takeException(), isNull);
      }
    },
  );
}
