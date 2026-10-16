import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ustoz_jurnalist/data/catalog.dart';
import 'package:ustoz_jurnalist/features/core_step.dart';
import 'package:ustoz_jurnalist/core/models.dart';

void main() {
  testWidgets('Step opens actual page, records feedback, skip changes it', (
    tester,
  ) async {
    final state = DemoState()..startCoreSession();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(child: TodayStep(state: state)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('BUGUNGI QADAM'), findsOneWidget);
    final first = state.todayStep!.id;
    await tester.tap(find.text('O‘tkazib yuborish'));
    await tester.pumpAndSettle();
    expect(state.todayStep?.id, isNot(first));
    expect(
      state.core.feedback.values.any((f) => f.kind == FeedbackKind.dismissed),
      true,
    );
    await tester.tap(
      find.text(
        state.recommendationCatalog
            .firstWhere((c) => c.id == state.todayStep!.contentId)
            .title,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(AppBar), findsOneWidget);
    expect(
      state.core.feedback.values.any((f) => f.kind == FeedbackKind.accepted),
      true,
    );
  });
  testWidgets('History opt-out and erasure preserve private profile', (
    tester,
  ) async {
    final state = DemoState()..startCoreSession();
    state.complete('lesson-source');
    await tester.pumpWidget(MaterialApp(home: CoreHistoryPage(state: state)));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(state.core.preferences.enabled, false);
    final button = find.text('Shaxsiylashtirish tarixini tozalash');
    await tester.scrollUntilVisible(button, 400);
    await tester.tap(button);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tozalash'));
    await tester.pumpAndSettle();
    expect(state.core.events, isEmpty);
    expect(state.completed, contains('lesson-source'));
  });
  testWidgets('Step fits narrow, tablet and enlarged text', (tester) async {
    for (final width in [320.0, 390.0, 768.0]) {
      await tester.binding.setSurfaceSize(Size(width, 900));
      final state = DemoState()..startCoreSession();
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
            child: Scaffold(
              body: SingleChildScrollView(child: TodayStep(state: state)),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
    await tester.binding.setSurfaceSize(null);
  });
}
