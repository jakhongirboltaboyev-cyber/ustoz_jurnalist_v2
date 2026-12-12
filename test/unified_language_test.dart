import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/foundation.dart';
import 'package:ustoz_jurnalist/features/language_reference.dart';
import 'package:ustoz_jurnalist/features/uzbek_transliterator.dart';

List<SpellingFinding> backgroundCheck((LanguageReference, String) args) =>
    args.$1.analyzeProposed(args.$2);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Real packaged headwords, names and bounded noun inflection', () async {
    final r = await LanguageReference.load();
    expect(r.words.length, greaterThan(6000));
    expect(r.nounRoots.length, greaterThan(4000));
    for (final w in [
      'jurnalist',
      'jurnalistlarimizdan',
      'maqolalar',
      'kitobingizda',
      'Şahar',
      'Özbek',
      'журналистларимиздан',
    ]) {
      expect(r.known(w), isTrue, reason: w);
    }
    expect(r.analyzeProposed('Şahxr').single.suggestions, contains('Şahar'));
    expect(r.analyzeProposed('китб').single.suggestions, contains('китоб'));
  });
  test(
    'Suffix order and allomorphs do not blindly validate invented forms',
    () {
      final r = LanguageReference(
        {'kitob', 'bola', 'shahar', 'yurak', 'qishloq', 'mavzu'},
        [],
        nounRoots: {'kitob', 'bola', 'shahar', 'yurak', 'qishloq', 'mavzu'},
      );
      for (final w in [
        'kitoblarimizdan',
        'bolangizga',
        'shahrim',
        'shaharlarimizda',
        'yurakka',
        'qishloqqa',
      ]) {
        expect(r.known(w), isTrue, reason: w);
      }
      for (final w in [
        'kitobnilar',
        'kitoblarningni',
        'shaharim',
        'yurakim',
        'qishloqga',
        'mavzum',
      ]) {
        expect(r.known(w), isFalse, reason: w);
      }
    },
  );
  test('Valid legacy spelling still offers the requested new alphabet', () {
    final r = LanguageReference({'shahar', 'oʻzbek'}, []);
    final findings = r.analyzeProposed('Shahar Özbek Ўзбек');
    expect(findings.length, 1);
    expect(findings.single.suggestions, ['Şahar']);
  });
  test('Cyrillic errors cannot hide behind equivalent Latin strings', () {
    final r = LanguageReference({'konstitutsiya', 'aksiya'}, []);
    expect(r.known('конституция'), isTrue);
    expect(r.known('конститутсия'), isFalse);
    expect(
      r.analyzeProposed('конститутсия').single.suggestions,
      contains('конституция'),
    );
    expect(r.known('аксия'), isFalse);
  });
  test('Unicode combining forms and source offsets remain intact', () {
    final r = LanguageReference({'shahar', 'gʻisht', 'oʻzbek', 'choy'}, []);
    for (final w in [
      'S\u0327ahar',
      'g\u0306isht',
      'o\u0308zbek',
      'c\u0327oy',
    ]) {
      expect(r.known(w), isTrue, reason: w);
    }
    const s = '😊 S\u0327ahxr!';
    final f = r.analyzeProposed(s).single;
    expect(s.substring(f.start, f.end), 'S\u0327ahxr');
    expect(f.suggestions, contains('Şahar'));
    expect(
      const UzbekTransliterator()
          .convert(
            'S\u0327ahar',
            from: UzbekScript.latin,
            to: UzbekScript.cyrillic,
          )
          .text,
      'Шаҳар',
    );
  });
  test('Loaded language engine can check long text in a background isolate', () async {
    final r = await LanguageReference.load();
    r.known('журналистларимиздан');
    final input = List.generate(
      250,
      (i) =>
          'xatox${String.fromCharCode(97 + i % 26)}${String.fromCharCode(97 + i ~/ 26)}',
    ).join(' ');
    final result = await compute(backgroundCheck, (r, input));
    expect(result.length, 250);
  });
  test(
    'Long repeated unknown text reuses token work; source never mutated',
    () async {
      final r = await LanguageReference.load();
      final input = 'xatosoz ' * 500;
      final watch = Stopwatch()..start();
      final findings = r.analyzeProposed(input);
      expect(findings.length, 500);
      expect(watch.elapsedMilliseconds, lessThan(5000));
      expect(input, 'xatosoz ' * 500);
    },
  );
  test(
    'Official suffix rules, Cyrillic and apostrophes stay conservative',
    () async {
      final r = await LanguageReference.load();
      final metall = r.analyze('metalllar').single;
      expect(metall.kind, SpellingKind.error);
      expect(metall.suggestions.first, 'metallar');
      expect(r.analyze('metallar'), isEmpty);
      expect(r.analyze('йўлакка', profile: WritingProfile.cyrillic), isEmpty);
      final yulak = r
          .analyze('йўлакга', profile: WritingProfile.cyrillic)
          .single;
      expect(yulak.kind, SpellingKind.error);
      expect(yulak.suggestions.first, 'йўлакка');
      expect(yulak.suggestions, everyElement(matches(r'^[а-яёўқғҳ]+$')));
      expect(r.analyze('йўлакга', profile: WritingProfile.latin), isEmpty);
      expect(r.analyze('kitb', profile: WritingProfile.cyrillic), isEmpty);
      expect(
        r.analyze('e’lon masʼul kitob’', profile: WritingProfile.proposedLatin),
        isEmpty,
      );
      expect(r.analyze('kitobʻ').single.kind, SpellingKind.error);
      expect(r.analyze('sanat').single.suggestions.first, 'sanʼat');
      expect(r.analyze('masul').single.suggestions.first, 'masʼul');
      expect(r.analyze('sanat').single.kind, SpellingKind.unknownWord);
    },
  );
}
