/// Bounded noun inflection, not unrestricted suffix stripping. Only lexicon
/// entries explicitly tagged noun are eligible. k/q possessive alternations
/// require an attested whole form and are not guessed here.
class UzbekNominalMorphology {
  final Set<String> nouns;
  UzbekNominalMorphology(this.nouns);
  static final _tails = _build();
  // Lexical vowel elision examples in official orthography rule 35.
  static const _elided = {
    'shahr': 'shahar',
    'zahr': 'zahar',
    'oʻrn': 'oʻrin',
    'qorn': 'qorin',
    'burn': 'burun',
    'ogʻz': 'ogʻiz',
    'koʻngl': 'koʻngil',
    'singl': 'singil',
    'oʻgʻl': 'oʻgʻil',
    'boʻyn': 'boʻyin',
    'yarm': 'yarim',
  };
  static const _irregularPossessive = {
    'parvo',
    'obroʻ',
    'mavqe',
    'mavzu',
    'avzo',
    'dohiy',
  };
  static const _plainCases = {'ni', 'ning', 'da', 'dan', 'ga', 'ka', 'qa'};
  static Map<String, Set<String>> _build() {
    final result = <String, Set<String>>{};
    for (final kind in ['vowel', 'consonant', 'k', 'q']) {
      for (final plural in ['', 'lar']) {
        final possessives = plural.isNotEmpty || kind == 'consonant'
            ? ['', 'im', 'ing', 'i', 'imiz', 'ingiz']
            : kind == 'vowel'
            ? ['', 'm', 'ng', 'si', 'miz', 'ngiz']
            : [''];
        for (final possessive in possessives) {
          final stemTail = plural + possessive;
          final dative = stemTail.isEmpty && kind == 'k'
              ? 'ka'
              : stemTail.isEmpty && kind == 'q'
              ? 'qa'
              : 'ga';
          for (final grammaticalCase in [
            '',
            'ni',
            'ning',
            'da',
            'dan',
            dative,
          ]) {
            final tail = stemTail + grammaticalCase;
            if (tail.isNotEmpty) (result[tail] ??= {}).add(kind);
          }
        }
      }
    }
    return result;
  }

  ({String base, String suffix})? parse(String word) {
    for (final entry in _tails.entries) {
      if (!word.endsWith(entry.key) || word.length <= entry.key.length + 1) {
        continue;
      }
      final base = word.substring(0, word.length - entry.key.length);
      if (_elided.containsKey(base) &&
          nouns.contains(_elided[base]) &&
          entry.key.startsWith('i')) {
        return (base: _elided[base]!, suffix: entry.key);
      }
      if (!nouns.contains(base)) continue;
      if ((_elided.containsValue(base) ||
              _irregularPossessive.contains(base)) &&
          !entry.key.startsWith('lar') &&
          !_plainCases.contains(entry.key)) {
        continue;
      }
      final kind = base.endsWith('k')
          ? 'k'
          : base.endsWith('q')
          ? 'q'
          : RegExp(r'[aeiou]ʻ?$').hasMatch(base)
          ? 'vowel'
          : 'consonant';
      if (entry.value.contains(kind)) return (base: base, suffix: entry.key);
    }
    return null;
  }
}
