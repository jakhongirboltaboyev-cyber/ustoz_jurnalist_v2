import 'dart:convert';

import 'package:flutter/services.dart';

const admissionIds = [
  'esse_nima',
  'aforizm',
  'uch_xato',
  'esse_insho',
  'ayniyat',
  'pafos',
  'tavtologiya',
  'hayajon_1',
  'hayajon_2',
  'hayajon_3',
  'hayajon_4',
  'suhbat_bank',
];
const admissionTitles = [
  'Esse: chuqurroq yondashuv',
  'Esseda aforizm va iqtiboslar',
  'Esse yozishda uch asosiy xato',
  'Esse va insho farqlari',
  'Ayniyat qonuni',
  'Pafos va fakt',
  'Tavtologiya va takrorlar',
  'Hayajon va kommunikatsiya',
  'Bilim va fikrni himoya qilish',
  'Ovozga ishonch',
  'Tayyorgarliksiz savollarga javob',
  'Suhbat savol-javob banki',
];
const reviewCriteria = [
  'Fikrimni sabab va misol bilan asosladim',
  'Kirish, asosiy fikr va xulosaning izchilligini ko‘rdim',
  'Javobimning mavzuga mosligini tekshirdim',
];

class AdmissionContent {
  final List<Map<String, dynamic>> lessons, questions, videos;
  const AdmissionContent(this.lessons, this.questions, this.videos);
  static Future<AdmissionContent> load() async {
    final m = jsonDecode(
      await rootBundle.loadString('assets/admission/lessons.json'),
    ) as Map<String, dynamic>;
    final q = jsonDecode(
      await rootBundle.loadString('assets/admission/suhbat_savollari.json'),
    ) as List;
    final v = jsonDecode(
      await rootBundle.loadString('assets/admission/videolar.json'),
    ) as List;
    return AdmissionContent(
      (m['lessons'] as List).cast<Map<String, dynamic>>(),
      q.cast<Map<String, dynamic>>(),
      v.cast<Map<String, dynamic>>(),
    );
  }
}

class AdmissionScores {
  final Map<String, dynamic> json;
  final bool imported;
  AdmissionScores(Map<String, dynamic> input, {this.imported = false})
    : json = Map.unmodifiable(input) {
    if (input['schemaVersion'] != 1 ||
        !RegExp(r'^20\d\d/20\d\d$').hasMatch(input['year']?.toString() ?? '') ||
        (input['direction']?.toString().length ?? 0) > 180 ||
        (input['direction']?.toString().isEmpty ?? true)) {
      throw const FormatException('Qabul ma’lumotlari formati noto‘g‘ri');
    }
    for (final k in ['creative', 'foreign', 'mandatory', 'total']) {
      if (input[k] is! num ||
          !(input[k] as num).isFinite ||
          input[k] < 0 ||
          input[k] > 1000) {
        throw const FormatException('Ball qiymati noto‘g‘ri');
      }
    }
    if (input['creative'] + input['foreign'] + input['mandatory'] !=
        input['total']) {
      throw const FormatException('Ballar yig‘indisi mos emas');
    }
    final expiry = DateTime.tryParse(input['validUntil']?.toString() ?? '');
    if (expiry == null ||
        DateTime.tryParse(input['checkedAt']?.toString() ?? '') == null ||
        input['sources'] is! List ||
        (input['sources'] as List).isEmpty) {
      throw const FormatException('Sana va manbalar kerak');
    }
    for (final raw in input['sources']) {
      final u = Uri.tryParse(raw.toString());
      if (u == null ||
          u.scheme != 'https' ||
          u.userInfo.isNotEmpty ||
          ![
            'gov.uz',
            'api-portal.gov.uz',
            'uzbmb.uz',
            'uzjoku.uz',
          ].contains(u.host)) {
        throw const FormatException('Rasmiy HTTPS manba kerak');
      }
    }
  }
  bool stale(DateTime now) =>
      !now.isBefore(DateTime.parse(json['validUntil'] as String));
  String label(DateTime now) =>
      '${json['year']} • ${json['direction']}${stale(now) ? ' • Yangilash kerak' : ''}${imported ? ' • Mahalliy fayl, tekshiring' : ''}';
}

/// Writing advice is a self-review aid, never a semantic score or an exam grade.
List<String> writingAdvice(String text) {
  if (text.trim().isEmpty) return ['Avval o‘z fikringizni yozing.'];
  final words = text.trim().split(RegExp(r'\s+'));
  return [
    'Asosiy fikringiz nima? Uni bitta aniq jumlada qayta ayting.',
    'Har bir da’voni sabab, kuzatuv yoki tekshiriladigan misol bilan asoslang.',
    'Abzaslar orasidagi bog‘lanishni va mavzudan chetlashmaganligingizni o‘zingiz tekshiring.',
    if (words.length < 30) 'Matn qisqa. Fikringizga izoh va misol qo‘shishni o‘ylab ko‘ring; bu xato yoki ball emas.',
    'Bu maslahatlar avtomatik mazmun bahosi emas. Javobingizga to‘g‘ri/noto‘g‘ri yoki kirish bali berilmaydi.',
  ];
}
