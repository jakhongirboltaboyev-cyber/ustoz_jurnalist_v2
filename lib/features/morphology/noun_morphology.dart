/// Additional noun paths. The existing nominal parser continues to handle
/// plural, possession and the ordinary cases, including the §31 exceptions.
class UzbekNounMorphology {
  const UzbekNounMorphology(this.nouns);
  final Set<String> nouns;

  // VM 339 §34 explicitly attests these alternating lemmas. No automatic
  // voicing is applied to other k/q-final stems.
  static const _voiced = {
    'tilak': 'tilag',
    'yurak': 'yurag',
    'kubok': 'kubog',
    'tayoq': 'tayogʻ',
    'qoshiq': 'qoshigʻ',
  };
  static const _possessive = ['im', 'ing', 'i', 'imiz', 'ingiz'];
  static const _cases = ['', 'ni', 'ning', 'da', 'dan', 'ga', 'gacha', 'niki'];

  bool recognizes(String key) {
    // VM 339 §35.2 and §35.4, closed pronoun classes.
    for (final pronoun in ['u', 'bu', 'shu', 'oʻsha']) {
      if (!key.startsWith('${pronoun}n')) continue;
      final suffix = key.substring(pronoun.length + 1);
      if (const {
        'da',
        'dan',
        'day',
        'dagi',
        'ga',
        'gacha',
        'cha',
      }.contains(suffix)) {
        return true;
      }
    }
    if (const {
      'meni',
      'mening',
      'meniki',
      'seni',
      'sening',
      'seniki',
    }.contains(key)) {
      return true;
    }
    // VM 339 §37.3: -gacha changes after k/q. Plural -lar ends in r.
    for (final ending in ['gacha', 'kacha', 'qacha', 'niki']) {
      if (!key.endsWith(ending)) continue;
      final stem = key.substring(0, key.length - ending.length);
      if (stem.endsWith('lar') &&
          (ending == 'gacha' || ending == 'niki') &&
          nouns.contains(stem.substring(0, stem.length - 3))) {
        return true;
      }
      final expected = stem.endsWith('k')
          ? 'kacha'
          : stem.endsWith('q')
          ? 'qacha'
          : 'gacha';
      if (nouns.contains(stem) && (ending == 'niki' || ending == expected)) {
        return true;
      }
    }
    for (final stem in _voiced.values) {
      if (!key.startsWith(stem)) continue;
      final tail = key.substring(stem.length);
      for (final possessive in _possessive) {
        if (tail.startsWith(possessive) &&
            _cases.contains(tail.substring(possessive.length))) {
          return true;
        }
      }
    }
    return false;
  }

  String? ruleCorrection(String key) {
    for (final entry in _voiced.entries) {
      if (!key.startsWith(entry.key)) continue;
      final tail = key.substring(entry.key.length);
      final candidate = '${entry.value}$tail';
      if (recognizes(candidate)) return candidate;
    }
    for (final ending in ['gacha', 'kacha', 'qacha']) {
      if (!key.endsWith(ending)) continue;
      final stem = key.substring(0, key.length - ending.length);
      if (!nouns.contains(stem)) continue;
      final expected = stem.endsWith('k')
          ? 'kacha'
          : stem.endsWith('q')
          ? 'qacha'
          : 'gacha';
      if (expected != ending) return '$stem$expected';
    }
    return null;
  }
}
