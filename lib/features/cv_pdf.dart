import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../domain/ecosystem.dart';

const cvTemplateNames = [
  'Klassik',
  'Minimal',
  'Zamonaviy',
  'Ijodiy',
  'Premium',
  'Akademik',
  'Korporativ',
  'Portfolio',
  'Elegant',
  'Universal',
];

class CvPdfExporter {
  final ByteData regular, bold;
  CvPdfExporter(this.regular, this.bold);
  static Future<CvPdfExporter> fromAssets() async => CvPdfExporter(
    await rootBundle.load('assets/fonts/pdf/NotoSans-Regular.ttf'),
    await rootBundle.load('assets/fonts/pdf/NotoSans-Bold.ttf'),
  );

  /// Creates selectable text locally. No network font loading or remote service.
  Future<Uint8List> generate(
    CVProfile cv, {
    List<String> learningResults = const [],
    int? template,
  }) async {
    final style = template ?? cv.template;
    if (style < 0 || style >= cvTemplateNames.length) {
      throw RangeError.range(style, 0, 9);
    }
    final normal = pw.Font.ttf(regular), heavy = pw.Font.ttf(bold);
    final doc = pw.Document(
      title: 'CV - ${cv.fullName}',
      author: cv.fullName,
      subject: cvTemplateNames[style],
      compress: false,
    );
    final ink = PdfColor.fromHex('#122447'),
        blue = PdfColor.fromHex('#124A86'),
        pale = PdfColor.fromHex('#EFF4FA');
    pw.Text text(
      String value, {
      double size = 11,
      bool strong = false,
      PdfColor? color,
    }) => pw.Text(
      value,
      style: pw.TextStyle(
        font: strong ? heavy : normal,
        fontSize: size,
        color: color ?? ink,
        lineSpacing: 3,
      ),
    );
    final contacts = [
      cv.profession,
      cv.city,
      cv.phone,
      cv.email,
    ].where((x) => x.trim().isNotEmpty).join('  |  ');
    final sections = <(String, String)>[
      ('Haqimda', cv.about),
      ('Ko‘nikmalar', cv.skills),
      ('Tajriba', cv.experience),
      ('Ta’lim', cv.education),
      ('Portfolio', cv.portfolio),
      if (learningResults.isNotEmpty)
        (
          'Lokal o‘quv natijalari (server tasdiqlamagan)',
          learningResults.join('\n'),
        ),
    ];
    final visible = sections.where((x) => x.$2.trim().isNotEmpty).toList();
    if (style == 5) {
      visible.sort(
        (a, b) => ['Ta’lim', 'Tajriba', 'Portfolio', 'Ko‘nikmalar', 'Haqimda']
            .indexOf(a.$1)
            .compareTo(
              [
                'Ta’lim',
                'Tajriba',
                'Portfolio',
                'Ko‘nikmalar',
                'Haqimda',
              ].indexOf(b.$1),
            ),
      );
    }
    if (style == 7) {
      visible.sort(
        (a, b) => (a.$1 == 'Portfolio' ? -1 : 0).compareTo(
          b.$1 == 'Portfolio' ? -1 : 0,
        ),
      );
    }
    // Small paragraphs can flow across pages, even when a user pastes long text.
    List<String> paragraphs(String s) {
      final result = <String>[];
      for (final line in s.split('\n')) {
        var words = line.trim().split(RegExp(r'\s+'));
        var buffer = '';
        for (final w in words) {
          if (buffer.length + w.length > 360 && buffer.isNotEmpty) {
            result.add(buffer);
            buffer = '';
          }
          if (w.length > 120) {
            for (var i = 0; i < w.length; i += 100) {
              if (buffer.isNotEmpty) {
                result.add(buffer);
                buffer = '';
              }
              result.add(w.substring(i, (i + 100).clamp(0, w.length)));
            }
          } else {
            buffer = buffer.isEmpty ? w : '$buffer $w';
          }
        }
        if (buffer.isNotEmpty) {
          result.add(buffer);
        }
      }
      return result;
    }

    pw.Widget header() {
      switch (style) {
        case 0:
          return pw.Column(
            children: [
              text(cv.fullName, size: 27, strong: true),
              pw.SizedBox(height: 8),
              text(contacts, size: 10),
              pw.Divider(color: blue, thickness: 2),
            ],
          );
        case 1:
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              text(cv.fullName, size: 31),
              pw.SizedBox(height: 8),
              text(contacts, size: 9),
              pw.SizedBox(height: 16),
            ],
          );
        case 2:
          return pw.Container(
            color: blue,
            padding: const pw.EdgeInsets.all(22),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                text(
                  cv.fullName,
                  size: 27,
                  strong: true,
                  color: PdfColors.white,
                ),
                pw.SizedBox(height: 10),
                text(cv.profession, size: 13, color: PdfColors.white),
              ],
            ),
          );
        case 3:
          return pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Container(
                width: 70,
                height: 70,
                color: pale,
                alignment: pw.Alignment.center,
                child: text(
                  cv.fullName.isEmpty
                      ? 'CV'
                      : String.fromCharCode(cv.fullName.runes.first),
                  size: 42,
                  strong: true,
                  color: blue,
                ),
              ),
              pw.SizedBox(width: 20),
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    text(cv.fullName, size: 29, strong: true),
                    text(contacts, size: 10),
                  ],
                ),
              ),
            ],
          );
        case 4:
          return pw.Container(
            padding: const pw.EdgeInsets.all(28),
            color: ink,
            child: pw.Column(
              children: [
                text('PROFESSIONAL CV', size: 10, color: PdfColors.white),
                pw.SizedBox(height: 15),
                text(
                  cv.fullName,
                  size: 30,
                  strong: true,
                  color: PdfColors.white,
                ),
                pw.Divider(color: PdfColors.white),
                text(contacts, size: 10, color: PdfColors.white),
              ],
            ),
          );
        case 5:
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              text(
                'AKADEMIK TARJIMAI HOL',
                size: 10,
                strong: true,
                color: blue,
              ),
              pw.SizedBox(height: 12),
              text(cv.fullName, size: 26, strong: true),
              text(contacts, size: 10),
              pw.Divider(),
            ],
          );
        case 6:
          return pw.Table(
            border: pw.TableBorder.all(color: blue),
            columnWidths: {0: const pw.FixedColumnWidth(78)},
            children: [
              pw.TableRow(
                children: [
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(14),
                    child: text('CV', size: 24, strong: true),
                  ),
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(14),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        text(cv.fullName, size: 23, strong: true),
                        text(contacts, size: 10),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          );
        case 7:
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              text('PORTFOLIO / CV', size: 11, strong: true, color: blue),
              pw.SizedBox(height: 8),
              text(cv.fullName, size: 32, strong: true),
              pw.Container(height: 5, width: 80, color: blue),
              pw.SizedBox(height: 10),
              text(contacts, size: 10),
            ],
          );
        case 8:
          return pw.Container(
            padding: const pw.EdgeInsets.all(24),
            decoration: pw.BoxDecoration(border: pw.Border.all(color: ink)),
            child: pw.Column(
              children: [
                text(cv.fullName, size: 28),
                pw.SizedBox(height: 10),
                text(cv.profession, size: 13, strong: true),
                pw.SizedBox(height: 8),
                text(
                  [
                    cv.city,
                    cv.email,
                    cv.phone,
                  ].where((x) => x.isNotEmpty).join(' / '),
                  size: 9,
                ),
              ],
            ),
          );
        default:
          return pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              text('CV', size: 44, strong: true, color: blue),
              pw.SizedBox(width: 24),
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    text(cv.fullName, size: 26, strong: true),
                    pw.SizedBox(height: 8),
                    text(contacts, size: 10),
                  ],
                ),
              ),
            ],
          );
      }
    }

    List<pw.Widget> body() {
      final out = <pw.Widget>[];
      for (final entry in visible.indexed) {
        final title = entry.$2.$1, ps = paragraphs(entry.$2.$2);
        if (ps.isEmpty) continue;
        pw.Widget heading;
        if (style == 6) {
          heading = pw.Container(
            width: double.infinity,
            color: pale,
            padding: const pw.EdgeInsets.all(8),
            child: text(title, strong: true),
          );
        } else if (style == 3 || style == 7) {
          heading = pw.Row(
            children: [
              pw.Container(
                width: 24,
                height: 24,
                color: blue,
                alignment: pw.Alignment.center,
                child: text(
                  '${entry.$1 + 1}',
                  color: PdfColors.white,
                  strong: true,
                ),
              ),
              pw.SizedBox(width: 12),
              pw.Expanded(child: text(title, size: 14, strong: true)),
            ],
          );
        } else if (style == 2) {
          heading = pw.Container(
            decoration: pw.BoxDecoration(
              border: pw.Border(left: pw.BorderSide(color: blue, width: 4)),
            ),
            padding: const pw.EdgeInsets.only(left: 10),
            child: text(title, size: 14, strong: true),
          );
        } else {
          heading = pw.Column(
            crossAxisAlignment: style == 8
                ? pw.CrossAxisAlignment.center
                : pw.CrossAxisAlignment.start,
            children: [
              text(
                style == 5 ? '${entry.$1 + 1}. $title' : title,
                size: 13,
                strong: true,
                color: style == 4 ? blue : ink,
              ),
              if (style == 0 || style == 8) pw.Divider(color: pale),
            ],
          );
        }
        pw.Widget paragraph(String value, {bool first = false}) {
          if (style == 1) {
            return pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.SizedBox(
                  width: 100,
                  child: text(first ? title : '', strong: true, size: 10),
                ),
                pw.Expanded(child: text(value)),
              ],
            );
          }
          return pw.Container(
            width: double.infinity,
            padding: pw.EdgeInsets.fromLTRB(
              style == 3 || style == 7
                  ? 36
                  : style == 4 || style == 6
                  ? 8
                  : 0,
              5,
              0,
              5,
            ),
            color: style == 4 || style == 6 ? pale : null,
            child: text(value),
          );
        }

        out.add(pw.SizedBox(height: style == 8 ? 20 : 12));
        out.add(
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              if (style != 1) heading,
              paragraph(ps.first, first: true),
            ],
          ),
        );
        for (final value in ps.skip(1)) {
          out.add(paragraph(value));
        }
      }
      return out;
    }

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: pw.EdgeInsets.all(style == 8 ? 48 : 36),
        maxPages: 100,
        theme: pw.ThemeData.withFont(base: normal, bold: heavy),
        footer: (context) => pw.Padding(
          padding: const pw.EdgeInsets.only(top: 14),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              text('Ustoz jurnalist | ${cvTemplateNames[style]}', size: 8),
              text('${context.pageNumber} / ${context.pagesCount}', size: 8),
            ],
          ),
        ),
        build: (context) => [
          header(),
          if (style == 2)
            pw.Padding(
              padding: const pw.EdgeInsets.only(top: 12),
              child: text(contacts, size: 10),
            ),
          ...body(),
        ],
      ),
    );
    return doc.save();
  }
}
