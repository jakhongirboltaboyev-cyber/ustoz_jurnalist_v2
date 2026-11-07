import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ustoz_jurnalist/main.dart';
import 'package:ustoz_jurnalist/data/catalog.dart';

void main() {
  testWidgets(
    'Storage stall renders a first frame then a read-only fallback without overwriting data',
    (tester) async {
      final pending = Completer<DemoState>();
      await tester.pumpWidget(
        StartupBootstrap(
          load: () => pending.future,
          timeout: const Duration(seconds: 1),
        ),
      );
      expect(find.text('Ilova ochilmoqda…'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      await tester.pump();
      final ready = tester.widget<UstozApp>(find.byType(UstozApp));
      expect(ready.state!.readOnly, isTrue);
      expect(ready.state!.saveError, isNotNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    },
  );
  testWidgets(
    'Successful startup uses the exact restored state rather than a new guest snapshot',
    (tester) async {
      final local = DemoState();
      await tester.pumpWidget(StartupBootstrap(load: () async => local));
      await tester.pump();
      expect(tester.widget<UstozApp>(find.byType(UstozApp)).state, same(local));
      expect(local.readOnly, isFalse);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    },
  );
}
