import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ustoz_jurnalist/features/workshop.dart';

void main() {
  for (final width in [320.0, 390.0]) {
    testWidgets('Workshop remains usable without PR at $width', (t) async {
      t.view.physicalSize = Size(width, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(const MaterialApp(home: WorkshopFolderOverlay()));
      expect(find.byType(WorkshopServiceTile), findsNWidgets(3));
      expect(t.takeException(), isNull);
    });
  }
}
