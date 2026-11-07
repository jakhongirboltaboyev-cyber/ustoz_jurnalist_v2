import 'dart:convert';

import 'package:flutter/services.dart';

const peopleIds = [
  'sanjar_shams',
  'shirin_gofurova',
  'dildora_sadullayeva',
  'jahongir_olimov',
  'ilyos_safarov',
  'anora_sodiqova',
  'umid_sulaymonov',
  'jaloliddin_yusopov',
  'sherzod_asadov',
  'jahongir_boltaboyev',
];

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
  'essay_01',
  'essay_02',
  'essay_03',
  'interview_01',
  'interview_02',
  'interview_03',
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
  'Esse yozish — o‘z fikringizni toping',
  'Esse yozishda yo‘l qo‘yiladigan xatolar',
  'Essedagi uslubiy xatolar',
  'Hayajonni yengish',
  'Ishonchli javob berish',
  'Javobni bilmaganda nima qilish kerak?',
];
const trackIds = [
  'essay_01',
  'essay_02',
  'essay_03',
  'interview_01',
  'interview_02',
  'interview_03',
];
int checkCount(String id) => id == 'essay_01' ? 4 : 3;
const responseTypes = <String, List<String>>{
  'essay_02': ['choice', 'text', 'text'],
  'essay_03': ['choice', 'text', 'text'],
  'interview_01': ['step', 'step', 'step'],
  'interview_02': ['text', 'text', 'text'],
  'interview_03': ['choice'],
};
const reviewCriteria = [
  'Fikrimni sabab va misol bilan asosladim',
  'Kirish, asosiy fikr va xulosaning izchilligini ko‘rdim',
  'Javobimning mavzuga mosligini tekshirdim',
];

class AdmissionContent {
  final List<Map<String, dynamic>> lessons, questions, videos;
  final List<Map<String, dynamic>> tracks;
  final String sampleOutline;
  const AdmissionContent(
    this.lessons,
    this.questions,
    this.videos, {
    this.tracks = const [],
    this.sampleOutline = '',
  });
  static Future<AdmissionContent> load() async {
    final m = jsonDecode(
      await rootBundle.loadString('assets/admission/lessons.json'),
    ) as Map<String, dynamic>;
    final q = jsonDecode(
      await rootBundle.loadString(
        'assets/admission/swipe/04_suhbat/suhbat_40_savol.json',
      ),
    ) as List;
    final v = jsonDecode(
      await rootBundle.loadString('assets/admission/videolar.json'),
    ) as List;
    const base = 'assets/admission/swipe';
    final first = jsonDecode(
      await rootBundle.loadString('$base/first_lesson/lesson_01.json'),
    ) as Map<String, dynamic>;
    first['id'] = 'essay_01';
    first['title'] = admissionTitles[12];
    first['authorOriginal'] = await rootBundle.loadString(
      '$base/first_lesson/muallif_matni_asl.txt',
    );
    first['body'] = (first['sections'] as List)
        .map(
          (section) => [
            section['title'],
            section['text'],
            if (section['examples'] is List)
              for (final e in section['examples'])
                '${e['text']}\n${e['explanation']}',
            if (section['prompts'] is List) ...section['prompts'] as List,
          ].where((e) => e != null).join('\n\n'),
        )
        .join('\n\n');
    final essays = (jsonDecode(
      await rootBundle.loadString('$base/03_esse/esse_2_3_darslar.json'),
    ) as List).cast<Map<String, dynamic>>();
    final interviews = (jsonDecode(
      await rootBundle.loadString('$base/04_suhbat/uch_dars_interaktiv.json'),
    ) as List).cast<Map<String, dynamic>>();
    for (final l in [...essays, ...interviews]) {
      l['body'] = [
        l['principle'],
        if (l['concepts'] is List) ...l['concepts'] as List,
        if (l['stages'] is List) ...l['stages'] as List,
        l['editorial_note'],
        l['finish'],
      ].where((v) => v != null).join('\n\n');
    }
    return AdmissionContent(
      (m['lessons'] as List).cast<Map<String, dynamic>>(),
      q.cast<Map<String, dynamic>>(),
      v.cast<Map<String, dynamic>>(),
      tracks: [first, ...essays, ...interviews],
      sampleOutline: await rootBundle.loadString(
        '$base/03_esse/namunaviy_esse_AI.md',
      ),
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
