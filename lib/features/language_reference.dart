import 'dart:convert';

import 'package:flutter/services.dart';

enum WritingProfile { cyrillic, latin, proposedLatin }

class SpellingFinding {
  final String word;
  final int start, end;
  final bool mixedScript;
  final List<String> suggestions;
  const SpellingFinding(
    this.word,
    this.start,
    this.end,
    this.mixedScript,
    this.suggestions,
  );
}

/// Source-backed small lexicon; absence and edit distance never establish error.
class LanguageReference {
  final Set<String> words;
  final List<Map<String, dynamic>> equivalents;
  final Map<String, Map<String, dynamic>> morphology;
  LanguageReference(
    Set<String> words,
    this.equivalents, {
    this.morphology = const {},
  }) : words = Set.unmodifiable(words.map((w) => canonical(w).toLowerCase()));
  static LanguageReference? _cached;
  static Future<LanguageReference> load() async => _cached ??= await _load();
  static Future<LanguageReference> _load() async {
    final rows = jsonDecode(
      await rootBundle.loadString(
        'data/uzbek_language/licensed/official_examples/forms.json',
      ),
    ) as List;
    if (rows.isEmpty) throw const FormatException('Empty language reference');
    final pairs = jsonDecode(
      await rootBundle.loadString('language_data/core/script_equivalents.json'),
    ) as List;
    final morph = jsonDecode(
      await rootBundle.loadString('language_data/core/morphology.json'),
    ) as List;
    return LanguageReference(
      rows.map((r) => r['form'] as String).toSet(),
      pairs.map((x) => Map<String, dynamic>.from(x as Map)).toList(),
      morphology: {
        for (final m in morph)
          canonical(m['form'] as String)
              .toLowerCase(): Map<String, dynamic>.from(
            m as Map,
          ),
      },
    );
  }

  List<Map<String, dynamic>> morphologyFor(String input) => [
    for (final m in _scan.allMatches(input).where((m) => m[1] != null))
      if (known(m[0]!) && morphology.containsKey(_key(m[0]!)))
        {
          'word': m[0]!,
          'base': morphology[_key(m[0]!)]!['base'],
          'suffix': morphology[_key(m[0]!)]!['suffix'],
          'rule': morphology[_key(m[0]!)]!['rule'],
        },
  ];
  static String canonical(String s) => s
      .replaceAll(RegExp('[‘’`ʻʼ]'), "'")
      .replaceAllMapped(RegExp("([oOgG])'"), (m) => '${m[1]}ʻ')
      .replaceAll("'", 'ʼ');
  static final token = RegExp(r"\p{L}+(?:[ʻʼ'‘’`]\p{L}+)*", unicode: true);
  // Protected spans never participate in correction or script conversion.
  static final _scan = RegExp(
    r"https?://[^\s]+|www\.[^\s]+|[\w.+-]+@[\w.-]+\.[A-Za-z]{2,}|`[^`\n]*`|(" +
        token.pattern +
        r")",
    unicode: true,
  );
  static bool _latin(String w) =>
      RegExp(r'\p{Script=Latin}', unicode: true).hasMatch(w);
  static bool _cyrillic(String w) =>
      RegExp(r'\p{Script=Cyrillic}', unicode: true).hasMatch(w);
  static bool mixed(String w) => _latin(w) && _cyrillic(w);
  static bool _regularCase(String w) =>
      w == w.toUpperCase() ||
      w == w.toLowerCase() ||
      w.substring(1) == w.substring(1).toLowerCase();
  static String _case(String input, String output) {
    if (input == input.toUpperCase()) return output.toUpperCase();
    if (input == input.toLowerCase()) return output;
    return output[0].toUpperCase() + output.substring(1);
  }

  static const _cyr = {
    'а': 'a',
    'б': 'b',
    'в': 'v',
    'г': 'g',
    'д': 'd',
    'ё': 'yo',
    'ж': 'j',
    'з': 'z',
    'и': 'i',
    'й': 'y',
    'к': 'k',
    'л': 'l',
    'м': 'm',
    'н': 'n',
    'о': 'o',
    'п': 'p',
    'р': 'r',
    'с': 's',
    'т': 't',
    'у': 'u',
    'ф': 'f',
    'х': 'x',
    'ч': 'ch',
    'ш': 'sh',
    'э': 'e',
    'ю': 'yu',
    'я': 'ya',
    'ў': 'oʻ',
    'қ': 'q',
    'ғ': 'gʻ',
    'ҳ': 'h',
    'ъ': 'ʼ',
  };
  static const _lat = {
    'a': 'а',
    'b': 'б',
    'v': 'в',
    'g': 'г',
    'd': 'д',
    'j': 'ж',
    'z': 'з',
    'i': 'и',
    'y': 'й',
    'k': 'к',
    'l': 'л',
    'm': 'м',
    'n': 'н',
    'o': 'о',
    'p': 'п',
    'r': 'р',
    's': 'с',
    't': 'т',
    'u': 'у',
    'f': 'ф',
    'x': 'х',
    'h': 'ҳ',
    'q': 'қ',
    'ʼ': 'ъ',
  };
  static String _toLatin(String word) {
    final chars = word.toLowerCase().split('');
    final out = StringBuffer();
    for (var i = 0; i < chars.length; i++) {
      final c = chars[i];
      if (c == 'е') {
        out.write(
          i == 0 || 'аеиоуўэёюяйъь'.contains(chars[i - 1]) ? 'ye' : 'e',
        );
      } else {
        out.write(_cyr[c] ?? c);
      }
    }
    return out.toString();
  }

  static String _toCyrillic(String word) {
    final w = canonical(word).toLowerCase();
    final out = StringBuffer();
    const pairs = {
      'sh': 'ш',
      'ch': 'ч',
      'yo': 'ё',
      'yu': 'ю',
      'ya': 'я',
      'ye': 'е',
      'oʻ': 'ў',
      'gʻ': 'ғ',
    };
    for (var i = 0; i < w.length; i++) {
      final pair = i + 1 < w.length ? w.substring(i, i + 2) : '';
      if (pairs.containsKey(pair)) {
        out.write(pairs[pair]);
        i++;
      } else if (w[i] == 'e') {
        out.write(i == 0 || 'aeiouʻʼ'.contains(w[i - 1]) ? 'э' : 'е');
      } else if (w[i] == 'ʼ' &&
          i > 0 &&
          i + 1 < w.length &&
          w[i - 1] == 's' &&
          w[i + 1] == 'h') {
        // s'h separates s and h; unlike sh it is not one consonant.
      } else {
        out.write(_lat[w[i]] ?? w[i]);
      }
    }
    return out.toString();
  }

  static bool _ambiguousCyr(String w) =>
      _cyrillic(w) &&
      RegExp('[^абвгдеёжзийклмнопрстуфхчшэюяўқғҳъ]').hasMatch(w.toLowerCase());
  static bool _unsupportedLatin(String w) =>
      RegExp('[^a-zA-Zʻʼ]').hasMatch(canonical(w)) ||
      RegExp('[^abdefghijklmnopqrs tuvxyzʼʻ]'.replaceAll(' ', '')).hasMatch(
        canonical(w).toLowerCase().replaceAll('ch', '').replaceAll('sh', ''),
      );
  String _key(String w) =>
      canonical(_cyrillic(w) ? _toLatin(w) : w).toLowerCase();
  bool known(String w) =>
      !mixed(w) && !_ambiguousCyr(w) && words.contains(_key(w));
  List<String> unknown(String input) =>
      analyze(input).map((f) => f.word).toSet().toList();
  List<SpellingFinding> analyze(String input) => [
    for (final m in _scan.allMatches(input).where((m) => m[1] != null))
      if (!known(m[0]!))
        SpellingFinding(
          m[0]!,
          m.start,
          m.end,
          mixed(m[0]!),
          mixed(m[0]!) || _ambiguousCyr(m[0]!) ? [] : suggest(m[0]!),
        ),
  ];
  List<String> suggest(String word) {
    final key = _key(word);
    if (key.length < 3 || key.length > 32 || mixed(word)) return [];
    final scored = <({String word, int distance})>[];
    for (final w in words) {
      if ((w.length - key.length).abs() > 1) continue;
      final distance = _distance(key, w);
      if (distance <= 1 && distance > 0) {
        scored.add((word: w, distance: distance));
      }
    }
    scored.sort((a, b) {
      final n = a.distance.compareTo(b.distance);
      return n != 0 ? n : a.word.compareTo(b.word);
    });
    return scored
        .take(3)
        .map((s) => _case(word, _cyrillic(word) ? _toCyrillic(s.word) : s.word))
        .toList();
  }

  static int _distance(String a, String b) {
    var prev = List.generate(b.length + 1, (i) => i);
    for (var i = 1; i <= a.length; i++) {
      final row = List.filled(b.length + 1, 0);
      row[0] = i;
      for (var j = 1; j <= b.length; j++) {
        final vals = [
          row[j - 1] + 1,
          prev[j] + 1,
          prev[j - 1] + (a[i - 1] == b[j - 1] ? 0 : 1),
        ];
        row[j] = vals.reduce((x, y) => x < y ? x : y);
      }
      prev = row;
    }
    return prev.last;
  }

  /// A tentative whole-text draft; ambiguous candidates stay unchanged.
  ({String text, int changed, int unresolved}) draft(String input) {
    var changed = 0, unresolved = 0;
    final output = input.replaceAllMapped(_scan, (m) {
      if (m[1] == null) return m[0]!;
      final w = m[0]!;
      if (known(w)) return w;
      if (mixed(w) || !_regularCase(w) || _ambiguousCyr(w) || w.length < 4) {
        unresolved++;
        return w;
      }
      final candidates = suggest(w);
      if (candidates.length != 1) {
        unresolved++;
        return w;
      }
      changed++;
      return candidates.single;
    });
    return (text: output, changed: changed, unresolved: unresolved);
  }

  static String _oldLatin(String value) =>
      canonical(value.toLowerCase())
          .replaceAll('ö', 'oʻ')
          .replaceAll('ğ', 'gʻ')
          .replaceAll('ş', 'sh')
          .replaceAll('ç', 'ch');
  static String _proposed(String value) => value
      .replaceAll('oʻ', 'ö')
      .replaceAll('gʻ', 'ğ')
      .replaceAll('sh', 'ş')
      .replaceAll('ch', 'ç');
  ({String text, List<String> unknown}) convertProfiles(
    String input, {
    required WritingProfile from,
    required WritingProfile to,
    bool convertUnknown = false,
  }) {
    if (from == to) return (text: input, unknown: []);
    final review = <String>{};
    String column(WritingProfile p) => switch (p) {
      WritingProfile.cyrillic => 'cyrillic',
      WritingProfile.latin => 'old_latin',
      WritingProfile.proposedLatin => 'proposed_latin',
    };
    final pairs = {
      for (final p in equivalents)
        canonical(p[column(from)] as String).toLowerCase():
            p[column(to)] as String,
    };
    final output = input.replaceAllMapped(_scan, (m) {
      if (m[1] == null) return m[0]!;
      final w = m[0]!;
      if (mixed(w) || !_regularCase(w)) {
        review.add(w);
        return w;
      }
      if (from == WritingProfile.cyrillic ? !_cyrillic(w) : !_latin(w)) {
        return w;
      }
      final normalized = from == WritingProfile.proposedLatin
          ? _oldLatin(w)
          : canonical(w).toLowerCase();
      final key = canonical(w).toLowerCase();
      var value = pairs[key];
      if (value == null) {
        if (from == WritingProfile.cyrillic
            ? _ambiguousCyr(w)
            : (from == WritingProfile.latin
                  ? _unsupportedLatin(w)
                  : RegExp(r'[^a-zA-ZÖöĞğŞşÇçʻʼ]').hasMatch(canonical(w)) ||
                        _unsupportedLatin(normalized))) {
          review.add(w);
          return w;
        }
        final recognized = known(normalized);
        if (!recognized && !convertUnknown) {
          review.add(w);
          return w;
        }
        if (from == WritingProfile.cyrillic) {
          value = _toLatin(w);
        } else {
          value = normalized;
        }
        if (to == WritingProfile.cyrillic) {
          value = _toCyrillic(value);
        } else if (to == WritingProfile.proposedLatin) {
          value = _proposed(value);
        }
        if (!recognized) review.add(w);
      }
      return _case(w, value);
    });
    return (text: output, unknown: review.toList());
  }

  ({String text, List<String> unknown}) convert(
    String input, {
    required bool toCyrillic,
    bool convertUnknown = false,
    bool proposedLatin = false,
  }) => convertProfiles(
    input,
    from: toCyrillic ? WritingProfile.latin : WritingProfile.cyrillic,
    to: toCyrillic
        ? WritingProfile.cyrillic
        : proposedLatin
        ? WritingProfile.proposedLatin
        : WritingProfile.latin,
    convertUnknown: convertUnknown,
  );
}
