/// Offline script conversion. Ş/Ğ/Ö/Ç is an application writing profile,
/// not a claim about the legal status of an alphabet reform.
enum UzbekScript { cyrillic, latin, newLatin }

class TransliterationResult {
  final String text;

  /// Input tokens needing human review; never silently discarded.
  final List<String> review;
  const TransliterationResult(this.text, this.review);
}

class UzbekTransliterator {
  /// Optional source-verified old-Latin -> Cyrillic lexical exceptions.
  final Map<String, String> exceptions;
  const UzbekTransliterator({this.exceptions = const {}});

  static final _scan = RegExp(
    r'https?://[^\s]+|www\.[^\s]+|[\w.+-]+@[\w.-]+\.[A-Za-z]{2,}|```[\s\S]*?```|`[^`\n]*`|([oOgG][ʻʼ‘’\x27`](?![\p{L}\p{M}])|\p{L}[\p{L}\p{M}]*(?:[ʻʼ‘’\x27`][\p{L}\p{M}]+)*)',
    unicode: true,
    caseSensitive: false,
  );
  static final _cyr = RegExp(r'\p{Script=Cyrillic}', unicode: true);
  static final _lat = RegExp(r'\p{Script=Latin}', unicode: true);
  static const _special = {
    'rayon': 'район',
    'mayor': 'майор',
    'konveyer': 'конвейер',
    'feyerverk': 'фейерверк',
    'obyekt': 'объект',
    'subyekt': 'субъект',
    'sentabr': 'сентябрь',
    'oktabr': 'октябрь',
    'budjet': 'бюджет',
    'rejissor': 'режиссёр',
    'likyor': 'ликёр',
    'sirk': 'цирк',
    'sex': 'цех',
    'konsert': 'концерт',
    'aksiya': 'акция',
    'fransiya': 'франция',
    'konsepsiya': 'концепция',
    'abzas': 'абзац',
    'shprits': 'шприц',
    'kvars': 'кварц',
    'konstitutsiya': 'конституция',
    'litsey': 'лицей',
    'militsiya': 'милиция',
    'isʼhoq': 'исҳоқ',
  };
  static const _suffixes = {
    '',
    'lar',
    'ni',
    'ning',
    'ga',
    'da',
    'dan',
    'im',
    'imiz',
    'ingiz',
    'lari',
    'larni',
    'larning',
    'larga',
    'larda',
    'lardan',
    'larimiz',
    'dagi',
    'dagilar',
    'danmi',
    'mi',
    'siz',
    'li',
  };
  static const _toLat = {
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
    'ў': "oʻ",
    'қ': 'q',
    'ғ': "gʻ",
    'ҳ': 'h',
  };
  static const _toCyr = {
    'a': 'а',
    'b': 'б',
    'd': 'д',
    'f': 'ф',
    'g': 'г',
    'h': 'ҳ',
    'i': 'и',
    'j': 'ж',
    'k': 'к',
    'l': 'л',
    'm': 'м',
    'n': 'н',
    'o': 'о',
    'p': 'п',
    'q': 'қ',
    'r': 'р',
    's': 'с',
    't': 'т',
    'u': 'у',
    'v': 'в',
    'x': 'х',
    'y': 'й',
    'z': 'з',
    'sh': 'ш',
    'ch': 'ч',
    'yo': 'ё',
    'yu': 'ю',
    'ya': 'я',
    'ye': 'е',
    'oʻ': 'ў',
    'gʻ': 'ғ',
    'ʼ': 'ъ',
  };
  static String compose(String input) => input
      .replaceAll('O\u0308', 'Ö')
      .replaceAll('o\u0308', 'ö')
      .replaceAll('G\u0306', 'Ğ')
      .replaceAll('g\u0306', 'ğ')
      .replaceAll('S\u0327', 'Ş')
      .replaceAll('s\u0327', 'ş')
      .replaceAll('C\u0327', 'Ç')
      .replaceAll('c\u0327', 'ç');
  static String oldLatin(String input) =>
      compose(input)
          .replaceAll(RegExp('[‘’ʻʼ`\x27]'), "'")
          .replaceAllMapped(RegExp("([oOgG])'"), (m) => '${m[1]}ʻ')
          .replaceAll("'", 'ʼ')
          .replaceAll('Ö', 'Oʻ')
          .replaceAll('ö', 'oʻ')
          .replaceAll('Ğ', 'Gʻ')
          .replaceAll('ğ', 'gʻ')
          .replaceAll('Ş', 'Sh')
          .replaceAll('ş', 'sh')
          .replaceAll('Ç', 'Ch')
          .replaceAll('ç', 'ch');

  static String newLatin(String input) =>
      input.replaceAllMapped(RegExp('oʻ|gʻ|sh|ch', caseSensitive: false), (m) {
        final value = {
          'oʻ': 'ö',
          'gʻ': 'ğ',
          'sh': 'ş',
          'ch': 'ç',
        }[m[0]!.toLowerCase()]!;
        return m[0]![0] == m[0]![0].toUpperCase() ? value.toUpperCase() : value;
      });

  TransliterationResult convert(
    String input, {
    required UzbekScript from,
    required UzbekScript to,
  }) {
    if (from == to) return TransliterationResult(input, const []);
    final review = <String>{};
    final output = input.replaceAllMapped(_scan, (match) {
      if (match[1] == null) return match[0]!;
      final token = match[1]!;
      final normalizedToken = compose(token);
      final hasCyr = _cyr.hasMatch(token), hasLat = _lat.hasMatch(token);
      if (hasCyr && hasLat) {
        review.add(token);
        return token;
      }
      if (from == UzbekScript.cyrillic ? !hasCyr : !hasLat) {
        review.add(token);
        return token;
      }
      // Preserve nonstandard internal capitals rather than damaging identifiers.
      if (!_regularCase(token)) {
        review.add(token);
        return token;
      }
      if (hasLat &&
          !RegExp(r"^[A-Za-zÖöĞğŞşÇçʻʼ‘’'`]+$").hasMatch(normalizedToken)) {
        review.add(token);
        return token;
      }
      final lower = normalizedToken.toLowerCase();
      String? latin;
      if (from == UzbekScript.cyrillic) {
        latin = _cyrillicWord(lower, review, token);
      } else {
        latin = oldLatin(lower);
        if (!RegExp(r'^[a-zʻʼ]+$').hasMatch(latin) ||
            latin.replaceAll('ch', '').contains('c')) {
          review.add(token);
          return token;
        }
        if (latin.contains('w')) {
          review.add(token);
          return token;
        }
      }
      if (latin == null) {
        review.add(token);
        return token;
      }
      final result = to == UzbekScript.cyrillic
          ? _latinWord(latin, review, token)
          : to == UzbekScript.newLatin
          ? newLatin(latin)
          : latin;
      return _applyCase(token, result);
    });
    return TransliterationResult(output, List.unmodifiable(review));
  }

  static final _cache = Expando<_ScriptLexicon>();
  _ScriptLexicon get _lexical => _cache[this] ??= _ScriptLexicon({
    for (final e in {...exceptions, ..._special}.entries)
      oldLatin(e.key.toLowerCase()): e.value.toLowerCase(),
  });

  String? _cyrillicWord(String word, Set<String> review, String original) {
    // Look up whole words first; lexical spellings are not character mappings.
    final lexicon = _lexical;
    final exact = lexicon.reverse[word];
    if (exact != null) return exact;
    for (final suffix in _suffixes.where((s) => s.isNotEmpty)) {
      final cyrSuffix = _basicLatin(suffix);
      if (!word.endsWith(cyrSuffix)) continue;
      final base =
          lexicon.reverse[word.substring(0, word.length - cyrSuffix.length)];
      if (base != null) return base + suffix;
    }
    if (word.contains('ь')) {
      review.add(original);
      return null;
    }
    return _basicCyr(word);
  }

  static String? _basicCyr(String word) {
    final out = StringBuffer();
    for (var i = 0; i < word.length; i++) {
      final c = word[i];
      if (c == 'е') {
        out.write(i == 0 || 'аеиоуўэёюяъь'.contains(word[i - 1]) ? 'ye' : 'e');
      } else if (c == 'ц') {
        out.write(i > 0 && 'аеиоуўэёюя'.contains(word[i - 1]) ? 'ts' : 's');
      } else if (c == 'ъ') {
        // Hard sign before a vowel in Russian loans needs a lexical exception.
        if (i + 1 < word.length && 'еёюя'.contains(word[i + 1])) return null;
        out.write('ʼ');
      } else {
        final mapped = _toLat[c];
        if (mapped == null) return null;
        out.write(mapped);
      }
    }
    return out.toString();
  }

  String _latinWord(String word, Set<String> review, String original) {
    final lexicon = _lexical;
    final exact = lexicon.forward[word];
    if (exact != null) return exact;
    for (final suffix in _suffixes.where((s) => s.isNotEmpty)) {
      if (!word.endsWith(suffix)) continue;
      final base =
          lexicon.forward[word.substring(0, word.length - suffix.length)];
      if (base != null) return base + _basicLatin(suffix);
    }
    // ts can mean ц or тс; retain separate sounds without a lexical match.
    if (word.contains('ts') || word.contains('sʼh')) review.add(original);
    return _basicLatin(word);
  }

  static String _basicLatin(String word) {
    final out = StringBuffer();
    for (var i = 0; i < word.length; i++) {
      if (i + 1 < word.length) {
        final pair = word.substring(i, i + 2);
        // y + oʻ is й + ў. Let the next iteration consume oʻ as a unit.
        if (word.startsWith('yoʻ', i)) {
          out.write('й');
          continue;
        }
        // Without a lexical match, preserve the two separate sounds.
        if (pair == 'ts') {
          out.write('тс');
          i++;
          continue;
        }
        final mapped = _toCyr[pair];
        if (mapped != null) {
          out.write(mapped);
          i++;
          continue;
        }
      }
      final c = word[i];
      if (c == 'e') {
        out.write(i == 0 || 'aeiouʻʼ'.contains(word[i - 1]) ? 'э' : 'е');
      } else {
        out.write(_toCyr[c] ?? c);
      }
    }
    return out.toString();
  }

  static bool _regularCase(String word) =>
      word == word.toLowerCase() ||
      word == word.toUpperCase() ||
      word.substring(1) == word.substring(1).toLowerCase();
  static String _applyCase(String source, String value) {
    if (source == source.toUpperCase()) return value.toUpperCase();
    if (source == source.toLowerCase()) return value;
    return value.isEmpty ? value : value[0].toUpperCase() + value.substring(1);
  }
}

class _ScriptLexicon {
  final Map<String, String> forward;
  final Map<String, String> reverse;
  _ScriptLexicon(this.forward)
    : reverse = {for (final e in forward.entries) e.value: e.key};
}
