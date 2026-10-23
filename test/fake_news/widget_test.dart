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
    testWidgets('${role.name}: small screen, complete, replay, exit', (
      t,
    ) async {
      t.view.physicalSize = const Size(640, 1136);
      t.view.devicePixelRatio = 2;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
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
      await tap(t, 'game-next');
      await tap(t, 'check-source');
      await tap(t, 'check-audit');
      await tap(t, role == FakeRole.troll ? 'prepare-vahima' : 'prepare-fake');
      await tap(t, 'game-publish');
      await tap(t, 'investigate-1');
      await tap(t, 'game-court');
      await tap(t, 'vote-1');
      expect(state.soloRecords.length, 1);
      expect(t.takeException(), null);
      await tap(t, 'game-replay');
      expect(find.text('6 ishtirokchi tayyor'), findsOneWidget);
      await t.pageBack();
      await t.pumpAndSettle();
      expect(find.text('Home entry'), findsOneWidget);
    });
  }
  testWidgets('Large screen lobby has no overflow', (t) async {
    t.view.physicalSize = const Size(1200, 1600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(
      MaterialApp(
        theme: appTheme(),
        home: FakeNewsPage(state: DemoState()),
      ),
    );
    await t.pumpAndSettle();
    expect(t.takeException(), null);
  });
}
