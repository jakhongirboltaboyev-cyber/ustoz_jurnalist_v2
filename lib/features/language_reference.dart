import 'dart:convert';

import 'morphology/uzbek_morphology.dart';
import 'uzbek_transliterator.dart';
import 'uzbek_nominal_morphology.dart';

import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';

enum WritingProfile { cyrillic, latin, proposedLatin }

enum SpellingKind { error, unknownWord, alphabetSuggestion }

class SpellingFinding {
  final String word;
  final int start, end;
  final bool mixedScript;
  final SpellingKind kind;
  final List<String> suggestions;
  const SpellingFinding(
    this.word,
    this.start,
    this.end,
    this.mixedScript,
    this.suggestions, {
    required this.kind,
  });
}

/// Versioned offline lexicon; absence and edit distance never establish error.
class LanguageReference {
  final Set<String> words;
  final Set<String> names;
  final Set<String> nounRoots;
  final Set<String> _officialForms;
  late final nominal = UzbekNominalMorphology(nounRoots);
  late final _extendedMorphology = UzbekMorphology(nounRoots);
  final _morphologyCache = <String, bool>{};

  bool _knownMorphology(String key) {
    if (_morphologyCache.length >= 12000) _morphologyCache.clear();
    return _morphologyCache.putIfAbsent(
      key,
      () => _extendedMorphology.recognizes(key),
    );
  }

  final List<Map<String, dynamic>> equivalents;
  final Map<String, Map<String, dynamic>> morphology;
  LanguageReference(
    Set<String> words,
    this.equivalents, {
    this.morphology = const {},
    Set<String> officialForms = const {},
    Set<String> names = const {},
    Set<String> nounRoots = const {},
  }) : words = Set.unmodifiable(words.map(_oldLatin)),
       names = Set.unmodifiable(names.map(_oldLatin)),
       nounRoots = Set.unmodifiable(nounRoots.map(_oldLatin)),
       _officialForms = Set.unmodifiable(officialForms.map(_oldLatin));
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
    final officialForms = rows.map((r) => r['form'] as String).toSet();
    return LanguageReference(
      {...officialForms, ...extraWords},
      [
        ...pairs.map((x) => Map<String, dynamic>.from(x as Map)),
        for (final e in extraPairs.entries)
          {'old_latin': e.key, 'cyrillic': e.value},
      ],
      officialForms: officialForms,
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
    r"(?![ʻʼ])\p{L}[\p{L}\p{M}]*(?:[ʻʼ'‘’`][\p{L}\p{M}]+)*",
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
          _officialForms.contains(key) ||
          nominal.orthographicCorrection(key) == null &&
              (words.contains(key) ||
                  names.contains(key) ||
                  nominal.parse(key) != null),
    );
  }

  bool known(String w) {
    if (mixed(w)) return false;
    final key = _key(w);
    return _knownKey(key) && _matchesScript(w, key);
  }

  bool _matchesScript(String w, String key) {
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

  List<SpellingFinding> analyze(String input, {WritingProfile? profile}) =>
      _analyze(input, profile);

  /// The editor uses the extended analyzer. Conversion and draft APIs retain
  /// their existing lookup and suggestion policies.
  List<SpellingFinding> analyzeSpelling(
    String input, {
    required WritingProfile profile,
  }) => _analyze(input, profile, extended: true);

  List<SpellingFinding> _analyze(
    String input,
    WritingProfile? profile, {
    bool includeCyrillic = false,
    bool extended = false,
  }) {
    final findings = <SpellingFinding>[];
    final checked =
        <String, ({SpellingKind kind, List<String> suggestions})?>{};
    for (final match in _scan.allMatches(input)) {
      if (match[1] == null) continue;
      final word = match[0]!;
      final result = checked.putIfAbsent(
        word,
        () => _checkWord(
          word,
          profile,
          includeCyrillic: includeCyrillic,
          extended: extended,
        ),
      );
      if (result == null) continue;
      findings.add(
        SpellingFinding(
          word,
          match.start,
          match.end,
          mixed(word),
          result.suggestions,
          kind: result.kind,
        ),
      );
    }
    return findings;
  }

  ({SpellingKind kind, List<String> suggestions})? _checkWord(
    String word,
    WritingProfile? profile, {
    bool includeCyrillic = false,
    bool extended = false,
  }) {
    if (mixed(word)) return (kind: SpellingKind.error, suggestions: []);
    final cyrillic = _cyrillic(word);
    if (!cyrillic && !_latin(word)) return null;
    if (profile == WritingProfile.cyrillic && !cyrillic ||
        profile != null &&
            profile != WritingProfile.cyrillic &&
            cyrillic &&
            !includeCyrillic) {
      return null;
    }

    final key = _key(word);
    final existingRule = _officialForms.contains(key)
        ? null
        : nominal.orthographicCorrection(key);
    final baselineKnown = existingRule == null && known(word);
    final morphologyKnown = extended && _knownMorphology(key);
    final ruleCorrection =
        existingRule ??
        (extended && !baselineKnown && !morphologyKnown
            ? _extendedMorphology.ruleCorrection(key)
            : null);
    // Modifier apostrophes are letters. A typographic closing quote is
    // punctuation and is left alone by the tokenizer.
    final danglingMark = !cyrillic && key.endsWith('ʼ');
    if (ruleCorrection == null &&
        !danglingMark &&
        (baselineKnown || morphologyKnown && _matchesScript(word, key))) {
      if (cyrillic || profile == null || !_regularCase(word)) return null;
      final composed = UzbekTransliterator.compose(word);
      final target = profile == WritingProfile.proposedLatin
          ? _proposed(key)
          : key;
      if (canonical(composed).toLowerCase() == target) return null;
      return (
        kind: SpellingKind.alphabetSuggestion,
        suggestions: [_case(word, target)],
      );
    }

    final candidates = _suggest(word, key, cyrillic, ruleCorrection, extended);
    return (
      kind: ruleCorrection != null || danglingMark
          ? SpellingKind.error
          : SpellingKind.unknownWord,
      suggestions: profile == WritingProfile.proposedLatin && !cyrillic
          ? candidates.map((s) => _case(s, _proposed(s.toLowerCase()))).toList()
          : candidates,
    );
  }

  List<String> suggest(String word) {
    final key = _key(word);
    if (mixed(word)) return [];
    return _suggest(
      word,
      key,
      _cyrillic(word),
      _officialForms.contains(key) ? null : nominal.orthographicCorrection(key),
      false,
    );
  }

  List<String> _suggest(
    String word,
    String key,
    bool cyrillic,
    String? ruleCorrection,
    bool extended,
  ) {
    if (ruleCorrection != null) {
      final correction = _renderSuggestion(word, ruleCorrection, cyrillic);
      return correction == null ? [] : [correction];
    }
    if (key.length < 3 || key.length > 32) return [];
    final candidates = <String, int>{};
    if (cyrillic && _knownKey(key) && !known(word)) candidates[key] = 0;
    void accept(String value, int cost) {
      if (value == key || names.contains(value)) return;
      final known = _knownKey(value);
      if (!known && !(extended && cost <= 5 && _knownMorphology(value))) return;
      final score =
          cost +
          (_officialForms.contains(value) ? 0 : 1) +
          (words.contains(value)
              ? 0
              : known
              ? 2
              : 3);
      final previous = candidates[value];
      if (previous == null || score < previous) candidates[value] = score;
    }

    final letters = 'abcdefghijklmnopqrstuvxyzʻʼ'.split('');
    for (var i = 0; i < key.length; i++) {
      final letter = key[i];
      final before = key.substring(0, i);
      final after = key.substring(i + 1);
      final duplicate =
          i > 0 && key[i - 1] == letter ||
          i + 1 < key.length && key[i + 1] == letter;
      accept(before + after, duplicate || 'ʻʼ'.contains(letter) ? 2 : 5);
      for (final c in letters) {
        final similar = letter == 'h' && c == 'x' || letter == 'x' && c == 'h';
        accept(before + c + after, similar ? 2 : 6);
      }
      if (i + 1 < key.length && letter != key[i + 1]) {
        accept(before + key[i + 1] + letter + key.substring(i + 2), 3);
      }
    }
    for (var i = 0; i <= key.length; i++) {
      final before = key.substring(0, i);
      final after = key.substring(i);
      for (final c in letters) {
        final duplicate = before.endsWith(c) || after.startsWith(c);
        accept(before + c + after, duplicate || 'ʻʼ'.contains(c) ? 2 : 5);
      }
    }
    final ranked = candidates.keys.toList()
      ..sort((a, b) {
        final score = candidates[a]!.compareTo(candidates[b]!);
        return score == 0 ? a.compareTo(b) : score;
      });
    final suggestions = <String>{};
    for (final candidate in ranked) {
      final suggestion = _renderSuggestion(word, candidate, cyrillic);
      if (suggestion != null) suggestions.add(suggestion);
      if (suggestions.length == 5) break;
    }
    return suggestions.toList();
  }

  String? _renderSuggestion(String word, String candidate, bool cyrillic) {
    if (!cyrillic) return _case(word, candidate);
    final result = transliterator.convert(
      candidate,
      from: UzbekScript.latin,
      to: UzbekScript.cyrillic,
    );
    if (result.review.isNotEmpty ||
        !_cyrillic(result.text) ||
        mixed(result.text) ||
        result.text.toLowerCase() == word.toLowerCase()) {
      return null;
    }
    return _case(word, result.text);
  }

  /// Compatibility for callers that check both new Latin and Cyrillic.
  List<SpellingFinding> analyzeProposed(String input) =>
      _analyze(input, WritingProfile.proposedLatin, includeCyrillic: true);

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
