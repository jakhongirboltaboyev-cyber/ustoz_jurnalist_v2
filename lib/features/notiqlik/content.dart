import 'dart:convert';

import 'package:flutter/services.dart';

class NotiqlikContent {
  final List<Map<String, dynamic>> pronunciation, phrases, words;
  const NotiqlikContent(this.pronunciation, this.phrases, this.words);
  static Future<NotiqlikContent> load() async {
    Future<Map<String, dynamic>> read(String f) async =>
        jsonDecode(await rootBundle.loadString('assets/notiqlik/$f.json'))
            as Map<String, dynamic>;
    final a = await read('talaffuz_17'),
        b = await read('ifodali_namunalar'),
        c = await read('qisqartmalar_va_sozlar');
    List<Map<String, dynamic>> maps(dynamic x) =>
        (x as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
    return NotiqlikContent(maps(a['exercises']), maps(b['items']), [
      ...maps(c['abbreviations']),
      ...maps(c['loanwords']),
    ]);
  }
}

const articulationNames = [
  'Og‘izni yengil ochish',
  'Yopiq og‘izda mmm',
  'Tilni yopiq og‘izda aylantirish',
  'Lablar harakati',
  'Jag‘ni ehtiyotkor harakatlantirish',
];
const articulationInstructions = [
  'Og‘izni qulay darajada sekin oching. Yuzni siqmang, barmoq bilan kuch ishlatmang.',
  'Og‘iz yopiq holda yengil mmm deb ayting. Ko‘krakka qattiq urmang. Bu ovoz paychalarini “tozalash” usuli emas.',
  'Og‘iz yopiq. Tilni lab va tishlar orasida, milk bo‘ylab yengil aylantiring. Bu tish tozalashning o‘rnini bosmaydi.',
  'Lablarni jarohatlamasdan juda yengil harakatlantiring. Tishlash noqulay bo‘lsa, bu mashqni o‘tkazib yuboring.',
  'Jag‘ni faqat qulay oraliqda sekin harakatlantiring. Majburlamang. Og‘riq, qotish yoki noqulaylik bo‘lsa to‘xtating.',
];
