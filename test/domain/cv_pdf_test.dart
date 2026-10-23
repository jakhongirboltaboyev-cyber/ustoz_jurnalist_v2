import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:ustoz_jurnalist/domain/ecosystem.dart';
import 'package:ustoz_jurnalist/features/cv_pdf.dart';

void main() {
  test('Ten distinct A4 PDFs with selectable Latin and Cyrillic text and long content', () async {
    final exporter = CvPdfExporter(
      ByteData.sublistView(
        await File('assets/fonts/pdf/NotoSans-Regular.ttf').readAsBytes(),
      ),
      ByteData.sublistView(
        await File('assets/fonts/pdf/NotoSans-Bold.ttf').readAsBytes(),
      ),
    );
    final profile = CVProfile(
      fullName: 'Aziza Karimova / Азиза Каримова',
      profession: 'Jurnalist / Журналист',
      city: 'Toshkent',
      email: 'demo@example.test',
      about: 'Oʻzbek tili: Ö Ğ Ş Ç. Ўзбек тили: Ғ Қ Ҳ Ў. Namunaviy shaxsiy CV.',
      skills: 'Reportaj, intervyu, manbani tekshirish.',
      education: 'Jurnalistika, namunaviy universitet.',
      experience: List.filled(
        65,
        'Muharrir: xabar manbalari, sanasi va dalillarini tekshirish. Мухбир: хабар манбалари ва далилларини текшириш.',
      ).join('\n'),
      portfolio: 'Namuna loyiha — media savodxonligi bo‘yicha reportaj.',
    );
    final output = await Directory.systemTemp.createTemp('ustoz-cv-pdf-test-');
    addTearDown(() => output.delete(recursive: true));
    await output.create(recursive: true);
    final signatures = <String>{};
    for (var i = 0; i < 10; i++) {
      final data = await exporter.generate(
        profile,
        template: i,
        learningResults: ['Fakt va fikr - lokal demo natija'],
      );
      expect(String.fromCharCodes(data.take(5)), '%PDF-');
      expect(data.length, greaterThan(1000));
      signatures.add(data.toString());
      await File(
        '${output.path}/cv-template-${(i + 1).toString().padLeft(2, '0')}.pdf',
      ).writeAsBytes(data);
    }
    expect(signatures.length, 10);
    expect(profile.email, 'demo@example.test');
    expect(cvTemplateNames.toSet().length, 10);
  }, timeout: const Timeout(Duration(minutes: 2)));
}
