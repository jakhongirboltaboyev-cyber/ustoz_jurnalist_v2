import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ustoz_jurnalist/data/catalog.dart';
import 'package:ustoz_jurnalist/features/pr/page.dart';
import 'package:ustoz_jurnalist/features/workshop.dart';
import 'package:ustoz_jurnalist/product/config.dart';
import 'package:ustoz_jurnalist/product/shell.dart';
import 'package:ustoz_jurnalist/ui/design.dart';

void main() {
  testWidgets('PrPage renders all 6 PR tools and script switchers', (tester) async {
    final state = DemoState();
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme(),
        home: PrPage(state: state),
      ),
    );
    await tester.pumpAndSettle();

    // Verify title and status pill
    expect(find.text('PR Ustasi'), findsOneWidget);
    expect(find.text('Mock Preview'), findsWidgets);

    // Verify all 6 PR task chips
    expect(find.text('Press-reliz'), findsOneWidget);
    expect(find.text('Rasmiy bayonot / Raddiya'), findsOneWidget);
    expect(find.text('Inqirozli xabar'), findsOneWidget);
    expect(find.text('Media pitch'), findsOneWidget);
    expect(find.text('Savol-javob (Q&A)'), findsOneWidget);
    expect(find.text('PR tahlil'), findsOneWidget);

    // Verify script segment buttons
    expect(find.text('Lotin'), findsOneWidget);
    expect(find.text('Кирилл'), findsOneWidget);

    // Verify generate button
    expect(find.text('Material Loyihasini Yaratish'), findsOneWidget);

    state.dispose();
  });

  testWidgets('PrPage generates fallback draft on submit and allows editing', (tester) async {
    final state = DemoState();
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme(),
        home: PrPage(state: state),
      ),
    );
    await tester.pumpAndSettle();

    // Enter facts
    await tester.enterText(
      find.byType(TextField).first,
      'Yangi media markaz ochilishi bo‘yicha 200 ta yangi ish o‘rni.',
    );
    await tester.pumpAndSettle();

    // Tap generate
    final generateBtn = find.text('Material Loyihasini Yaratish');
    await tester.ensureVisible(generateBtn);
    await tester.pumpAndSettle();
    await tester.tap(generateBtn);
    await tester.pumpAndSettle();

    // Verify generated text appears
    expect(find.text('Tayyorlangan Matn'), findsOneWidget);
    expect(find.textContaining('PRESS-RELIZ'), findsWidgets);
    expect(find.textContaining('Yangi media markaz'), findsWidgets);

    // Verify Copy and Clear buttons exist
    expect(find.byIcon(Icons.copy_rounded), findsWidgets);
    expect(find.byIcon(Icons.clear_rounded), findsOneWidget);

    // Test copy to clipboard
    final copyBtn = find.byIcon(Icons.copy_rounded).first;
    await tester.ensureVisible(copyBtn);
    await tester.pumpAndSettle();
    await tester.tap(copyBtn);
    await tester.pumpAndSettle();
    expect(find.text('Nusxa olindi!'), findsOneWidget);

    state.dispose();
  });

  testWidgets('LimitedShell opens PR Ustasi from Workshop tiles', (tester) async {
    final state = DemoState();
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme(),
        home: ProductScope(limited: true, child: LimitedShell(state: state)),
      ),
    );
    await tester.pumpAndSettle();

    // Verify 4 workshop services exist in LimitedShell
    expect(find.text('Tahlilchi'), findsOneWidget);
    expect(find.text('O‘girish'), findsOneWidget);
    expect(find.text('Suflyor'), findsOneWidget);
    expect(find.text('PR Ustasi'), findsOneWidget);

    // Tap PR Ustasi
    final prTile = find.text('PR Ustasi');
    await tester.ensureVisible(prTile);
    await tester.pumpAndSettle();
    await tester.tap(prTile);
    await tester.pumpAndSettle();

    // Verify PrPage opened
    expect(find.byType(PrPage), findsOneWidget);
    expect(find.text('PR Ustasi'), findsOneWidget);

    state.dispose();
  });
}
