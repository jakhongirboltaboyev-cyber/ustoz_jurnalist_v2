import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:ustoz_jurnalist/domain/ecosystem.dart';
import 'package:ustoz_jurnalist/features/cv_pdf.dart';

void main() {
  test(
    'Release: ten real exporter templates and long Unicode content',
    () async {
      final exporter = CvPdfExporter(
        ByteData.sublistView(
          File('assets/fonts/pdf/NotoSans-Regular.ttf').readAsBytesSync(),
        ),
        ByteData.sublistView(
          File('assets/fonts/pdf/NotoSans-Bold.ttf').readAsBytesSync(),
        ),
      );
      final cv = CVProfile(
        fullName: 'Dilnoza Karimova',
        profession: 'Muharrir va multimedia jurnalisti',
        city: 'Toshkent',
        email: 'cv@example.com',
        phone: '+998 00 000 00 00',
        about: 'Axborotni tekshirish, suhbat va tushunarli hikoya yaratishga e’tibor qarataman. O‘zbek va rus tillarida ishlayman.',
        experience: '2023–2026 · Multimedia muharriri\nYangilik va reportajlarni tahrirlash, manbalarni tekshirish, suhbatlar tayyorlash.\n2021–2023 · Muxbir\nMadaniyat va ta’lim mavzularida maqolalar hamda videolavhalar tayyorlash.',
        education: '2017–2021 · Jurnalistika bakalavri\nMedia etikasi, intervyu va tahrir amaliyoti.',
        skills: 'Manbani tekshirish · Reportaj · Intervyu · Matn tahriri\nVideo montaj · Mobilografiya · O‘zbek tili · Русский язык',
        portfolio: 'Tanlangan ishlar\nTa’lim imkoniyatlari haqida multimedia reportaji\nMahalliy tashabbuslar haqida suhbatlar turkumi',
      );
      final dir = Directory('docs/release_20261107/cv')
        ..createSync(recursive: true);
      for (var i = 0; i < 10; i++) {
        final data = await exporter.generate(cv, template: i);
        expect(String.fromCharCodes(data.take(5)), '%PDF-');
        await File('${dir.path}/cv-${(i + 1).toString().padLeft(2, '0')}.pdf')
            .writeAsBytes(data);
      }
      final long = CVProfile(
        fullName: 'Ism Familiya / Исм Фамилия',
        profession: 'Jurnalist / Журналист',
        experience: List.filled(
          100,
          'Manbalar, faktlar va dalillar tekshirildi. Ўзбек тилида ахборот тайёрланди.',
        ).join('\n'),
      );
      final bytes = await exporter.generate(long);
      expect(bytes.length, greaterThan(1000));
      await File('${dir.path}/long-content.pdf').writeAsBytes(bytes);
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
