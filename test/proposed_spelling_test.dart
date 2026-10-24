import 'package:flutter_test/flutter_test.dart';
import 'package:ustoz_jurnalist/features/language_reference.dart';

void main() {
  final r = LanguageReference({'shahar', 'oʻzbek', 'gʻisht', 'choy'}, []);
  test('Proposed and legacy forms resolve to the same attested words', () {
    for (final word in ['Şahar', 'Özbek', 'Ğişt', 'Çoy', 'SHAHAR', 'ЎЗБЕК']) {
      expect(r.known(word), isTrue, reason: word);
    }
  });
  test('Suggestions and tentative draft retain the selected alphabet', () {
    expect(r.analyzeProposed('Şaharx').single.suggestions, ['Şahar']);
    expect(r.draftProposed('Şaharx, Özbek!').text, 'Şahar, Özbek!');
    expect(r.draftProposed('https://demo.uz/Şaharx `Şaharx`').changed, 0);
    expect(r.analyzeProposed('şaҳar').single.mixedScript, isTrue);
    expect(r.draftProposed('İstanbul').text, 'İstanbul');
  });
  test('Proposed alphabet converts offline in both directions', () {
    expect(
      r
          .convertProfiles(
            'Şahar Ğişt Özbek Çoy',
            from: WritingProfile.proposedLatin,
            to: WritingProfile.cyrillic,
            convertUnknown: true,
          )
          .text,
      'Шаҳар Ғишт Ўзбек Чой',
    );
    expect(
      r
          .convertProfiles(
            'Шаҳар ғишт ўзбек чой',
            from: WritingProfile.cyrillic,
            to: WritingProfile.proposedLatin,
            convertUnknown: true,
          )
          .text,
      'Şahar ğişt özbek çoy',
    );
  });
}
