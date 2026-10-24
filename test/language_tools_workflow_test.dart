import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ustoz_jurnalist/pages/tools.dart';
import 'package:ustoz_jurnalist/ui/design.dart';

void main() {
  testWidgets('Three independent offline directions give real converted text', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(theme: appTheme(), home: const TranslationPage()),
    );
    await tester.pumpAndSettle();
    Future<void> run(String input, String output) async {
      await tester.enterText(find.byType(TextField), input);
      final button = find.widgetWithText(PrimaryButton, 'Yozuvni o‘girish');
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.widgetWithText(SelectableText, output), findsOneWidget);
    }

    await run('Ўзбек шаҳар ғишт чой', 'Özbek şahar ğişt çoy');
    await tester.ensureVisible(find.byType(DropdownButtonFormField<int>));
    await tester.tap(find.byType(DropdownButtonFormField<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lotin → kirill').last);
    await tester.pumpAndSettle();
    await run('Özbek obyekt konstitutsiya', 'Ўзбек объект конституция');
    await tester.ensureVisible(find.byType(DropdownButtonFormField<int>));
    await tester.tap(find.byType(DropdownButtonFormField<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lotin → yangi lotin').last);
    await tester.pumpAndSettle();
    await run('Shahar choy Oʻzbek gʻisht', 'Şahar çoy Özbek ğişt');
  });
}
