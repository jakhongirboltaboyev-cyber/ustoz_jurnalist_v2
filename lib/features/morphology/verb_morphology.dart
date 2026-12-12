import 'verb_lemmas.dart';

/// Grammar §3.2, https://doi.org/10.3390/app11199117.
/// The spelling of -di and -gan follows VM 339 §§36–37.
class UzbekVerbMorphology {
  const UzbekVerbMorphology();

  static final _vowel = RegExp(r'[aeiou]ʻ?$');
  static const _past = ['di', 'dim', 'ding', 'dik', 'dingiz', 'dilar'];
  static const _focal = [
    'yapti',
    'yapman',
    'yapsan',
    'yapmiz',
    'yapsiz',
    'yaptilar',
  ];
  static const _persons = ['di', 'man', 'san', 'miz', 'siz', 'dilar'];
  static const _general = [
    'moqda',
    'moqdaman',
    'moqdasan',
    'moqdamiz',
    'moqdasiz',
    'moqdalar',
  ];
  static const _nonFinite = ['', 'lar', 'da', 'dan', 'i', 'ida', 'idan'];

  // An inflected word is matched against typed ending paths. Each path is
  // indexed by its last character to avoid checking unrelated suffixes.
  static final _paths = _buildPaths();
  static Map<String, List<({String suffix, String endingClass})>>
  _buildPaths() {
    final paths = <String, List<({String suffix, String endingClass})>>{};
    void add(String suffix, [String endingClass = '']) {
      (paths[suffix[suffix.length - 1]] ??= []).add((
        suffix: suffix,
        endingClass: endingClass,
      ));
    }

    for (final suffix in [..._past, ..._focal]) {
      add(suffix);
      add('ma$suffix');
    }
    for (final suffix in _persons) {
      add('a$suffix', 'consonant');
      add('y$suffix', 'vowel');
      add('may$suffix');
    }
    for (final suffix in _general) {
      add(suffix);
    }
    for (final tail in _nonFinite) {
      add('gan$tail', 'other');
      add('kan$tail', 'k');
      add('qan$tail', 'q');
      add('magan$tail');
    }
    for (final tail in ['', 'ni', 'ning', 'da', 'dan']) {
      add('ish$tail', 'consonant');
      add('sh$tail', 'vowel');
    }
    add('ib', 'consonant');
    add('b', 'vowel');
    add('ibdi', 'consonant');
    add('bdi', 'vowel');
    return paths;
  }

  bool recognizes(String key) {
    if (key.isEmpty) return false;
    for (final path
        in _paths[key[key.length - 1]] ??
            const <({String suffix, String endingClass})>[]) {
      if (key.length <= path.suffix.length || !key.endsWith(path.suffix)) {
        continue;
      }
      final stem = key.substring(0, key.length - path.suffix.length);
      if (!reviewedVerbLemmas.containsKey(stem)) continue;
      final matches = switch (path.endingClass) {
        'vowel' => _vowel.hasMatch(stem),
        'consonant' => !_vowel.hasMatch(stem),
        'k' => stem.endsWith('k'),
        'q' => stem.endsWith('q'),
        'other' => !stem.endsWith('k') && !stem.endsWith('q'),
        _ => true,
      };
      if (matches) return true;
    }
    return false;
  }

  String? ruleCorrection(String key) {
    // VM 339 §36.2. Require a reviewed verb and a valid -di form. This
    // covers forms such as ketti and kelibti through different paths.
    for (final ending in _past) {
      final incorrect = 't${ending.substring(1)}';
      if (!key.endsWith(incorrect)) continue;
      final stem = key.substring(0, key.length - incorrect.length);
      final candidate = '$stem$ending';
      if (_pastStem(stem) ||
          ending == 'di' &&
              (stem.endsWith('ib') || stem.endsWith('b')) &&
              recognizes(candidate)) {
        return candidate;
      }
    }
    return null;
  }

  bool _pastStem(String stem) =>
      reviewedVerbLemmas.containsKey(stem) ||
      stem.endsWith('ma') &&
          reviewedVerbLemmas.containsKey(stem.substring(0, stem.length - 2));
}
