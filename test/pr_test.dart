import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ustoz_jurnalist/features/workshop.dart';

void main() {
  testWidgets('Workshop exposes only retained tools', (t) async {
    await t.pumpWidget(const MaterialApp(home: WorkshopFolderOverlay()));
    expect(find.text('Tahlilchi'), findsOneWidget);
    expect(find.text('O‘girish'), findsOneWidget);
    expect(find.text('Suflyor'), findsOneWidget);
    expect(find.text('PR Ustasi'), findsNothing);
    expect(WorkshopService.values.length, 3);
  });
}
