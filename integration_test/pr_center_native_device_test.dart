import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:ustoz_jurnalist/features/workshop.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Release workshop has no PR entry on device', (t) async {
    await t.pumpWidget(const MaterialApp(home: WorkshopFolderOverlay()));
    await t.pumpAndSettle();
    expect(find.text('PR Ustasi'), findsNothing);
    expect(find.text('Tahlilchi'), findsOneWidget);
    expect(find.text('O‘girish'), findsOneWidget);
    expect(find.text('Suflyor'), findsOneWidget);
  });
}
