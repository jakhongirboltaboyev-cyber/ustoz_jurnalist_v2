import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ustoz_jurnalist/features/language_reference.dart';
import 'package:ustoz_jurnalist/features/spelling_editor.dart';
import 'package:ustoz_jurnalist/pages/tools.dart';
import 'package:ustoz_jurnalist/ui/design.dart';

List<SpellingFinding> _checkInIsolate((LanguageReference, String) args) =>
    args.$1.analyzeSpelling(args.$2, profile: WritingProfile.latin);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'Verified paradigms distinguish accepted forms and rule errors',
    () async {
      final reference = await LanguageReference.load();
      for (final (profile, text) in [
        (
          WritingProfile.latin,
          'tilagimiz yozmadik ishlayapmiz kitoblarimizdan shahargacha',
        ),
        (WritingProfile.proposedLatin, 'Şaharga işlayapmiz'),
        (WritingProfile.cyrillic, 'ёзмадик ишлаяпмиз'),
      ]) {
        expect(
          reference.analyzeSpelling(text, profile: profile),
          isEmpty,
          reason: text,
        );
      }

      final findings = reference.analyzeSpelling(
        'yurakim kelibti yozmaganlarr kofolatlammoqda',
        profile: WritingProfile.latin,
      );
      expect(findings.map((f) => f.kind), [
        SpellingKind.error,
        SpellingKind.error,
        SpellingKind.unknownWord,
        SpellingKind.unknownWord,
      ]);
      expect(findings[0].suggestions, ['yuragim']);
      expect(findings[1].suggestions, ['kelibdi']);
      expect(findings[2].suggestions.first, 'yozmaganlar');
      expect(
        reference
            .analyzeSpelling('kafolatlammoqda', profile: WritingProfile.latin)
            .single
            .kind,
        SpellingKind.unknownWord,
      );
      expect(
        reference
            .analyzeSpelling('qishloqgacha', profile: WritingProfile.latin)
            .single
            .suggestions,
        ['qishloqqacha'],
      );
      expect(
        reference.analyzeSpelling('kelgan', profile: WritingProfile.latin),
        isEmpty,
      );
    },
  );

  test('Morphology remains usable in a background isolate', () async {
    final reference = await LanguageReference.load();
    final result = await compute(_checkInIsolate, (
      reference,
      'yozmadik ' * 30 + 'yurakim',
    ));
    expect(result.single.suggestions, ['yuragim']);
    expect(result.single.start, 'yozmadik '.length * 30);
  });

  testWidgets(
    'The editor applies morphology only after choosing a suggestion',
    (tester) async {
      final reference = await tester.runAsync(LanguageReference.load);
      await tester.pumpWidget(
        MaterialApp(
          theme: appTheme(),
          home: AnalysisPage(reference: reference),
        ),
      );
      await tester.enterText(find.byType(TextField), 'yozmadik, yurakim');
      await tester.ensureVisible(find.text('Imlo tekshirish'));
      await tester.tap(find.text('Imlo tekshirish'));
      await tester.pumpAndSettle();
      final editor =
          tester.widget<TextField>(find.byType(TextField)).controller!
              as SpellingEditorController;
      expect(editor.text, 'yozmadik, yurakim');
      expect(editor.marked.single.word, 'yurakim');
      await tester.ensureVisible(find.text('yuragim'));
      await tester.tap(find.text('yuragim'));
      await tester.pumpAndSettle();
      expect(editor.text, 'yozmadik, yuragim');
      expect(editor.findings, isEmpty);
    },
  );
}
