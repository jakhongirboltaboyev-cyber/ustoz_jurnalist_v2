import 'package:flutter_test/flutter_test.dart';
import 'package:ustoz_jurnalist/features/uzbek_transliterator.dart';

void main() {
  const engine = UzbekTransliterator();
  String convert(String text, UzbekScript from, UzbekScript to) =>
      engine.convert(text, from: from, to: to).text;
  const cy = UzbekScript.cyrillic;
  const la = UzbekScript.latin;
  const ne = UzbekScript.newLatin;

  test('Cyrillic directly produces Ş Ğ Ö Ç with case and punctuation', () {
    expect(
      convert('ЎЗБЕК, Шаҳар; ғишт ва чой! 2026', cy, ne),
      'ÖZBEK, Şahar; ğişt va çoy! 2026',
    );
    expect(convert('ШҲТ ЎзМУ', cy, ne), 'ŞHT ЎзМУ');
  });
  test('old Latin apostrophe variants and ng are preserved correctly', () {
    for (final a in ["'", '‘', '’', 'ʻ', 'ʼ', '`']) {
      expect(convert('O${a}zbek g${a}işt', la, ne), 'Özbek ğişt');
    }
    expect(
      convert('shahar choy tong muʼjiza', la, ne),
      'şahar çoy tong muʼjiza',
    );
  });
  test('new and old Latin both reach Cyrillic', () {
    expect(convert('Özbek Şahar ğişt çoy', ne, cy), 'Ўзбек Шаҳар ғишт чой');
    expect(
      convert('Oʻzbek Shahar gʻisht choy', la, cy),
      'Ўзбек Шаҳар ғишт чой',
    );
    expect(convert('SHOVQIN CHOY', la, cy), 'ШОВҚИН ЧОЙ');
    expect(convert("O' G'", la, ne), 'Ö Ğ');
    expect(convert('HTTPS://SHAHAR.UZ/CHOY', la, cy), 'HTTPS://SHAHAR.UZ/CHOY');
  });
  test('contextual е э ц and lexical sign exceptions', () {
    expect(
      convert('ел ечим Европа эълон цирк конституция концерт акция', cy, ne),
      'yel yeçim Yevropa eʼlon sirk konstitutsiya konsert aksiya',
    );
    expect(
      convert('объект субъект сентябрь октябрь бюджет режиссёр ликёр', cy, la),
      'obyekt subyekt sentabr oktabr budjet rejissor likyor',
    );
    expect(
      convert('obyekt subyekt sentabr oktabr konstitutsiya', la, cy),
      'объект субъект сентябрь октябрь конституция',
    );
    expect(
      convert('eʼlon teatr poet aeroport yetar', la, cy),
      'эълон театр поэт аэропорт етар',
    );
    expect(convert('obyektlar sentabrda', la, cy), 'объектлар сентябрьда');
  });
  test('URLs emails code whitespace digits untouched', () {
    const text =
        'shahar\nhttps://shahar.uz/choy x@yangi.uz `shahar` ```choy\nshahar```\t42!';
    expect(
      convert(text, la, ne),
      'şahar\nhttps://shahar.uz/choy x@yangi.uz `shahar` ```choy\nshahar```\t42!',
    );
  });
  test('unknown Cyrillic signs foreign letters mixed scripts not damaged', () {
    const text = 'Москва подъезд компьютер maтn café İstanbul iPhone';
    final r = engine.convert(text, from: cy, to: ne);
    expect(r.text, 'Moskva подъезд компьютер maтn café İstanbul iPhone');
    expect(
      r.review,
      containsAll([
        'подъезд',
        'компьютер',
        'maтn',
        'café',
        'İstanbul',
        'iPhone',
      ]),
    );
    final latin = engine.convert('café ciao web otsin', from: la, to: cy);
    expect(latin.text, 'café ciao web отсин');
    expect(latin.review, containsAll(['café', 'ciao', 'web', 'otsin']));
  });
  test('lexical exceptions are injectable and case restored', () {
    const custom = UzbekTransliterator(exceptions: {'ssena': 'сцена'});
    expect(custom.convert('Ssena', from: la, to: cy).text, 'Сцена');
    expect(custom.convert('Сцена', from: cy, to: ne).text, 'Ssena');
  });
  test('same writing profile is identity', () {
    const input = 'A \n  şğöç 123';
    final result = engine.convert(input, from: ne, to: ne);
    expect(result.text, input);
    expect(result.review, isEmpty);
  });
}
