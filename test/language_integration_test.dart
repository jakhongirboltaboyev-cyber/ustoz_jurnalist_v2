import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ustoz_jurnalist/features/language_reference.dart';
import 'package:ustoz_jurnalist/pages/tools.dart';
import 'package:ustoz_jurnalist/ui/design.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final r = LanguageReference({
    'kitob',
    'shahar',
    'oʻzbek',
    'sanʼat',
    'sheʼr',
    'sher',
    'ekin',
    'poyezd',
  }, []);
  test(
    'Packaged reference is the reviewed data, not GPL or quarantine',
    () async {
      final loaded = await LanguageReference.load();
      expect(loaded.words.length, greaterThan(6000));
      expect(loaded.known('aka'), isTrue);
      expect(loaded.draft('kitb').text, 'kitob');
      expect(loaded.draft('kitob ' * 800).changed, 0);
      expect(identical(loaded, await LanguageReference.load()), isTrue);
    },
  );
  test('Cyrillic and apostrophe variants recognize known forms', () {
    for (final w in [
      'kitob',
      'КИТОБ',

      'o‘zbek',
      "o'zbek",
      'o`zbek',
      'oʼzbek',
      'oʻzbek',
    ]) {
      expect(r.known(w), isTrue, reason: w);
    }
    expect(r.convert('Chrome', toCyrillic: true).text, 'Chrome');
    expect(r.known('шаҳар'), isTrue);
    expect(r.known('shaҳar'), isFalse);
    expect(r.known('ҳали'), isFalse);
  });
  test('Transliteration preserves layout, case and digits', () {
    expect(
      r.convert('КИТОБ, Шаҳар!\nЎзбек 2026 😊', toCyrillic: false).text,
      'KITOB, Shahar!\nOʻzbek 2026 😊',
    );
    expect(
      r.convert("KITOB, Shahar!\nO'zbek 2026 😊", toCyrillic: true).text,
      'КИТОБ, Шаҳар!\nЎзбек 2026 😊',
    );
    expect(r.convert('Экин поезд', toCyrillic: false).text, 'Ekin poyezd');
    expect(r.convert('ekin poyezd', toCyrillic: true).text, 'экин поезд');
  });
  test('General mode expands beyond lexicon and flags provisional tokens', () {
    final v = r.convert('салом дунё', toCyrillic: false, convertUnknown: true);
    expect(v.text, 'salom dunyo');
    expect(v.unknown, contains('салом'));
    expect(r.convert('салом', toCyrillic: false).text, 'салом');
    expect(
      r.convert('chiroyli', toCyrillic: true, convertUnknown: true).text,
      'чиройли',
    );
  });
  test(
    'Ambiguous, foreign letters and mixed casing are not silently mapped',
    () {
      final input = 'цирк сентябрь щука ы shaҳar SHahar';
      expect(
        r.convert(input, toCyrillic: true, convertUnknown: true).text,
        input,
      );
      expect(
        r
            .convert(
              'цирк сентябрь щука ы',
              toCyrillic: false,
              convertUnknown: true,
            )
            .text,
        'sirk sentabr щука ы',
      );
      expect(
        r.convert('Isʼhoq', toCyrillic: true, convertUnknown: true).text,
        'Исҳоқ',
      );
    },
  );
  test('Proposed alphabet is explicit and never changes default', () {
    expect(r.convert('Шаҳар Ўзбек', toCyrillic: false).text, 'Shahar Oʻzbek');
    expect(
      r.convert('Шаҳар Ўзбек', toCyrillic: false, proposedLatin: true).text,
      'Şahar Özbek',
    );
  });
  test('Whole draft changes only sole candidates and leaves unknown text', () {
    final v = r.draft('kitb, kitob!\n2026 Chrome shaҳar');
    expect(v.text, 'kitob, kitob!\n2026 Chrome shaҳar');
    expect(v.changed, 1);
    expect(v.unresolved, 2);
    expect(r.draft('sher sheʼr').changed, 0);
    expect(
      LanguageReference({'kitob', 'xitob'}, []).draft('bitob').text,
      'bitob',
    );
    expect(r.draft('китб').text, 'китоб');
  });
  test(
    'URLs, emails and inline code are preserved in conversion and drafts',
    () {
      const s = 'https://kitb.uz/kitb test@kitb.uz `kitb` café İstanbul';
      expect(r.draft(s).text, s);
      expect(r.convert(s, toCyrillic: true, convertUnknown: true).text, s);
    },
  );
  testWidgets(
    'Checker offers manual suggestions and clears stale result',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: appTheme(),
          home: AnalysisPage(reference: r),
        ),
      );
      await tester.enterText(find.byType(TextField), 'kitb');
      await tester.ensureVisible(find.text('Imlo tekshirish'));
      await tester.tap(find.text('Imlo tekshirish'));
      await tester.pumpAndSettle();
      expect(find.text('Tekshiriladigan so‘zlar'), findsOneWidget);
      expect(find.byType(SelectableText), findsNothing);
      expect(find.text('kitob'), findsWidgets);
      expect(find.byType(ListTile), findsNothing);
      expect(find.widgetWithText(TextField, 'kitb'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'boshqa');
      await tester.pump();
      expect(find.text('Tekshiriladigan so‘zlar'), findsNothing);
    },
  );
  testWidgets('Translator uses real bundled assets and can copy result', (
    tester,
  ) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await tester.pumpWidget(
      MaterialApp(theme: appTheme(), home: const TranslationPage()),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'салом дунё');
    await tester.ensureVisible(find.widgetWithText(PrimaryButton, 'Yozuvni o‘girish'));
    await tester.tap(find.widgetWithText(PrimaryButton, 'Yozuvni o‘girish'));
    await tester.pumpAndSettle();
    expect(find.text('salom dunyo'), findsOneWidget);
    await tester.ensureVisible(find.text('Matnni nusxalash'));
    await tester.tap(find.text('Matnni nusxalash'));
    await tester.pumpAndSettle();
    expect(copied, 'salom dunyo');
  });
}
