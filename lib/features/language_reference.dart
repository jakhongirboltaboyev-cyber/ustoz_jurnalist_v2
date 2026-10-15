import 'dart:convert';

import 'package:flutter/services.dart';

/// Limited, source-backed offline seed. Unknown is never synonymous with wrong.
class LanguageReference {
  final Set<String> words;
  final List<Map<String, dynamic>> equivalents;
  LanguageReference(this.words, this.equivalents);
  static Future<LanguageReference> load() async {
    final rows = jsonDecode(
      await rootBundle.loadString('language_data/core/lexemes.json'),
    ) as List;
    final pairs = jsonDecode(
      await rootBundle.loadString('language_data/core/script_equivalents.json'),
    ) as List;
    return LanguageReference(
      rows
          .map((r) => canonical(r['old_latin'] as String).toLowerCase())
          .toSet(),
      pairs.map((r) => Map<String, dynamic>.from(r as Map)).toList(),
    );
  }

  static String canonical(String s) => s
      .replaceAllMapped(RegExp("([oOgG])['‘’`ʻʼ]"), (m) => '${m[1]}ʻ')
      .replaceAllMapped(
        RegExp("([a-fh-np-zA-FH-NP-Z])['‘’`ʻ](?=[a-zA-Z])"),
        (m) => '${m[1]}ʼ',
      );
  static final token = RegExp(
    r"[a-zA-ZА-Яа-яЎўҒғҚқҲҳ]+(?:[ʻʼ'‘’`][a-zA-ZА-Яа-яЎўҒғҚқҲҳ]+)*",
  );
  List<String> unknown(String input) => token
      .allMatches(input)
      .map((m) => m[0]!)
      .where((w) => !words.contains(canonical(w).toLowerCase()))
      .toSet()
      .toList();
  ({String text, List<String> unknown}) convert(
    String input, {
    required bool toCyrillic,
  }) {
    final source = toCyrillic ? 'old_latin' : 'cyrillic',
        target = toCyrillic ? 'cyrillic' : 'old_latin';
    final map = {
      for (final p in equivalents)
        (toCyrillic ? canonical(p[source] as String) : p[source] as String)
                .toLowerCase():
            p[target] as String,
    };
    final unknown = <String>[];
    final output = input.replaceAllMapped(token, (m) {
      final w = m[0]!;
      final key = (toCyrillic ? canonical(w) : w).toLowerCase();
      final value = map[key];
      if (value == null) {
        unknown.add(w);
        return w;
      }
      if (w == w.toUpperCase()) {
        return value.toUpperCase();
      }
      if (w == w.toLowerCase()) {
        return value.toLowerCase();
      }
      if (w.substring(1) == w.substring(1).toLowerCase()) {
        return value[0].toUpperCase() + value.substring(1);
      }
      unknown.add(w);
      return w;
    });
    return (text: output, unknown: unknown.toSet().toList());
  }
}
