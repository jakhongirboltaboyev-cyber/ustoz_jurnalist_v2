import 'dart:convert';

import 'uzbek_transliterator.dart';
import 'uzbek_nominal_morphology.dart';

import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';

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

/// Versioned offline lexicon; absence and edit distance never establish error.
class LanguageReference {
  final Set<String> words;
  final Set<String> names;
  final Set<String> nounRoots;
  late final nominal = UzbekNominalMorphology(nounRoots);
  final List<Map<String, dynamic>> equivalents;
  final Map<String, Map<String, dynamic>> morphology;
  LanguageReference(
    Set<String> words,
    this.equivalents, {
    this.morphology = const {},
    Set<String> names = const {},
    Set<String> nounRoots = const {},
  }) : words = Set.unmodifiable(words.map(_oldLatin)),
       names = Set.unmodifiable(names.map(_oldLatin)),
       nounRoots = Set.unmodifiable(nounRoots.map(_oldLatin));
  static LanguageReference? _cached;
  static bool _licenseRegistered = false;
  static Future<LanguageReference> load() async {
    if (!_licenseRegistered) {
      _licenseRegistered = true;
      LicenseRegistry.addLicense(() async* {
        const path = 'data/uzbek_language/licensed/wiktionary';
        yield LicenseEntryWithLineBreaks(
          ['Wiktionary Uzbek dictionary (CC BY-SA 4.0)'],
          '${await rootBundle.loadString('$path/NOTICE.md')}\n\n${await rootBundle.loadString('$path/LICENSE.txt')}',
        );
      });
    }
    return _cached ??= await _load();
  }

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
    Future<Set<String>> lines(String file) async =>
        (await rootBundle.loadString(
          'data/uzbek_language/licensed/wiktionary/$file',
        )).split('\n').where((s) => s.isNotEmpty).toSet();
    final extraWords = await lines('words.txt');
    final nouns = await lines('nouns.txt');
    final names = await lines('names.txt');
    final extraPairs = jsonDecode(
      await rootBundle.loadString(
        'data/uzbek_language/licensed/wiktionary/pairs.json',
      ),
    ) as Map;
    return LanguageReference(
      {...rows.map((r) => r['form'] as String), ...extraWords},
      [
        ...pairs.map((x) => Map<String, dynamic>.from(x as Map)),
        for (final e in extraPairs.entries)
          {'old_latin': e.key, 'cyrillic': e.value},
      ],
      names: names,
      nounRoots: nouns,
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
  static final token = RegExp(
    r"\p{L}[\p{L}\p{M}]*(?:[ʻʼ'‘’`][\p{L}\p{M}]+)*",
    unicode: true,
  );
  // Protected spans never participate in correction or script conversion.
  static final _scan = RegExp(
    r"https?://[^\s]+|www\.[^\s]+|[\w.+-]+@[\w.-]+\.[A-Za-z]{2,}|```[\s\S]*?```|`[^`\n]*`|(" +
        token.pattern +
        r")",
    unicode: true,
    caseSensitive: false,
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

  static bool _ambiguousCyr(String w) =>
      _cyrillic(w) &&
      RegExp('[^абвгдеёжзийклмнопрстуфхчшэюяўқғҳъ]').hasMatch(w.toLowerCase());
  String _key(String w) => _oldLatin(
    _cyrillic(w)
        ? transliterator
              .convert(w, from: UzbekScript.cyrillic, to: UzbekScript.latin)
              .text
        : w,
  );
  final _keyCache = <String, bool>{};
  bool _knownKey(String key) {
    if (_keyCache.length > 12000) _keyCache.clear();
    return _keyCache.putIfAbsent(
      key,
      () =>
          words.contains(key) ||
          names.contains(key) ||
          nominal.parse(key) != null,
    );
  }

  bool known(String w) {
    if (mixed(w)) return false;
    final key = _key(w);
    if (!_knownKey(key)) return false;
    if (_cyrillic(w)) {
      final expected = transliterator.convert(
        key,
        from: UzbekScript.latin,
        to: UzbekScript.cyrillic,
      );
      return expected.review.isEmpty &&
          expected.text.toLowerCase() == w.toLowerCase();
    }
    return true;
  }

  List<String> unknown(String input) =>
      analyze(input).map((f) => f.word).toSet().toList();
  List<SpellingFinding> analyze(String input) {
    final findings = <SpellingFinding>[];
    final recognized = <String, bool>{};
    final suggestions = <String, List<String>>{};
    for (final match in _scan.allMatches(input)) {
      if (match[1] == null) continue;
      final word = match[0]!;
      if (recognized.putIfAbsent(word, () => known(word))) continue;
      final isMixed = mixed(word);
      findings.add(
        SpellingFinding(
          word,
          match.start,
          match.end,
          isMixed,
          isMixed ? [] : suggestions.putIfAbsent(word, () => suggest(word)),
        ),
      );
    }
    return findings;
  }

  List<String> suggest(String word) {
    final key = _key(word);
    if (key.length < 3 || key.length > 32 || mixed(word)) return [];
    final candidates = <String>{};
    if (_cyrillic(word) && _knownKey(key) && !known(word)) candidates.add(key);
    void accept(String value) {
      if (_knownKey(value) && !names.contains(value) && value != key) {
        candidates.add(value);
      }
    }

    const alphabet = 'abdefghijklmnopqrstuvxyzʻʼ';
    for (var i = 0; i < key.length; i++) {
      accept(key.substring(0, i) + key.substring(i + 1));
      for (final c in alphabet.split('')) {
        accept(key.substring(0, i) + c + key.substring(i + 1));
      }
      if (i + 1 < key.length) {
        accept(
          key.substring(0, i) + key[i + 1] + key[i] + key.substring(i + 2),
        );
      }
    }
    for (var i = 0; i <= key.length; i++) {
      for (final c in alphabet.split('')) {
        accept(key.substring(0, i) + c + key.substring(i));
      }
    }
    final sorted = candidates.toList()..sort();
    return sorted
        .take(5)
        .map(
          (candidate) => _case(
            word,
            _cyrillic(word)
                ? transliterator
                      .convert(
                        candidate,
                        from: UzbekScript.latin,
                        to: UzbekScript.cyrillic,
                      )
                      .text
                : candidate,
          ),
        )
        .toList();
  }

  /// Ş/Ğ/Ö/Ç suggestions use the same attested lexicon, never invented forms.
  List<SpellingFinding> analyzeProposed(String input) {
    final findings = [
      for (final f in analyze(input))
        SpellingFinding(f.word, f.start, f.end, f.mixedScript, [
          for (final s in f.suggestions)
            _case(f.word, _proposed(s.toLowerCase())),
        ]),
    ];
    final occupied = findings.map((f) => f.start).toSet();
    for (final match in _scan.allMatches(input)) {
      if (match[1] == null || occupied.contains(match.start)) continue;
      final word = match[0]!;
      if (_cyrillic(word) || !_regularCase(word) || !known(word)) continue;
      final target = _case(word, _proposed(_oldLatin(word)));
      if (UzbekTransliterator.compose(word) != target) {
        findings.add(
          SpellingFinding(word, match.start, match.end, false, [target]),
        );
      }
    }
    findings.sort((a, b) => a.start.compareTo(b.start));
    return findings;
  }

  ({String text, int changed, int unresolved}) draftProposed(String input) {
    var changed = 0;
    final findings = analyzeProposed(input);
    final output = StringBuffer();
    var offset = 0;
    for (final f in findings) {
      output.write(input.substring(offset, f.start));
      if (!f.mixedScript &&
          _regularCase(f.word) &&
          !_ambiguousCyr(f.word) &&
          f.word.length >= 4 &&
          f.suggestions.length == 1) {
        output.write(f.suggestions.single);
        changed++;
      } else {
        output.write(f.word);
      }
      offset = f.end;
    }
    output.write(input.substring(offset));
    return (
      text: output.toString(),
      changed: changed,
      unresolved: findings.length - changed,
    );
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
      canonical(UzbekTransliterator.compose(value).toLowerCase())
          .replaceAll('ö', 'oʻ')
          .replaceAll('ğ', 'gʻ')
          .replaceAll('ş', 'sh')
          .replaceAll('ç', 'ch');
  static String _proposed(String value) => value
      .replaceAll('oʻ', 'ö')
      .replaceAll('gʻ', 'ğ')
      .replaceAll('sh', 'ş')
      .replaceAll('ch', 'ç');
  late final UzbekTransliterator transliterator = UzbekTransliterator(
    exceptions: {
      for (final row in equivalents)
        row['old_latin'] as String: row['cyrillic'] as String,
    },
  );
  ({String text, List<String> unknown}) convertProfiles(
    String input, {
    required WritingProfile from,
    required WritingProfile to,
    bool convertUnknown = false,
  }) {
    UzbekScript script(WritingProfile p) => switch (p) {
      WritingProfile.cyrillic => UzbekScript.cyrillic,
      WritingProfile.latin => UzbekScript.latin,
      WritingProfile.proposedLatin => UzbekScript.newLatin,
    };
    if (from == to) return (text: input, unknown: []);
    if (convertUnknown) {
      final result = transliterator.convert(
        input,
        from: script(from),
        to: script(to),
      );
      return (
        text: result.text,
        unknown: {
          ...result.review,
          for (final m in _scan.allMatches(input))
            if (m[1] != null && !known(m[0]!)) m[0]!,
        }.toList(),
      );
    }
    final review = <String>{};
    final output = input.replaceAllMapped(_scan, (match) {
      if (match[1] == null) return match[0]!;
      final word = match[0]!;
      if (!known(word) &&
          !equivalents.any(
            (e) => _oldLatin(e['old_latin'] as String) == _key(word),
          )) {
        review.add(word);
        return word;
      }
      final result = transliterator.convert(
        word,
        from: script(from),
        to: script(to),
      );
      review.addAll(result.review);
      return result.text;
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
