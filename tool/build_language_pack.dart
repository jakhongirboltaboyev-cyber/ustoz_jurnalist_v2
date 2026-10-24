import 'dart:convert';
import 'dart:io';

import 'package:ustoz_jurnalist/features/uzbek_transliterator.dart';

// Rebuild only from pinned headword records, never corpus frequencies or
// Wiktionary template-generated inflections. Data retains CC BY-SA attribution.
void main() {
  const base = 'data/uzbek_language/licensed/wiktionary';
  final rows = jsonDecode(
    File('$base/upstream/headwords.json').readAsStringSync(),
  ) as List;
  final pairs = jsonDecode(
    File('$base/upstream/script_pairs.json').readAsStringSync(),
  ) as List;
  final mappings = <String, String>{};
  final conflicts = <String>{};
  for (final row in pairs) {
    final key = UzbekTransliterator.oldLatin(
      (row['latin'] as String).toLowerCase(),
    );
    final cyr = (row['cyrillic'] as String).toLowerCase();
    if (mappings.containsKey(key) && mappings[key] != cyr) conflicts.add(key);
    mappings[key] = cyr;
  }
  for (final key in conflicts) {
    mappings.remove(key);
  }
  final engine = UzbekTransliterator(exceptions: mappings);
  final words = <String>{}, nouns = <String>{}, names = <String>{};
  final accepted = <Map<String, dynamic>>[], rejected = <dynamic>[];
  for (final raw in rows) {
    final row = Map<String, dynamic>.from(raw as Map);
    final source = row['word'] as String;
    final isCyr = RegExp(
      r'\p{Script=Cyrillic}',
      unicode: true,
    ).hasMatch(source);
    final conversion = engine.convert(
      source.toLowerCase(),
      from: isCyr ? UzbekScript.cyrillic : UzbekScript.latin,
      to: UzbekScript.newLatin,
    );
    final old = UzbekTransliterator.oldLatin(conversion.text).toLowerCase();
    if (conversion.review.isNotEmpty ||
        !RegExp(r'^[abdefghijklmnopqrstuvxyzʻʼ]+$').hasMatch(old)) {
      rejected.add({...row, 'reason': 'unsupported_or_ambiguous_script'});
      continue;
    }
    final name = row['proper_name'] == true;
    (name ? names : words).add(old);
    if (row['pos'] == 'noun' && !name && row['is_inflection'] != true) {
      nouns.add(old);
    }
    accepted.add({
      ...row,
      'old_latin': old,
      'new_latin': UzbekTransliterator.newLatin(old),
      'cyrillic': engine
          .convert(old, from: UzbekScript.latin, to: UzbekScript.cyrillic)
          .text,
      'status': 'community_headword_not_normative_certification',
    });
  }
  void writeSet(String file, Set<String> values) {
    final sorted = values.toList()..sort();
    File('$base/$file').writeAsStringSync('${sorted.join('\n')}\n');
  }

  writeSet('words.txt', words);
  writeSet('nouns.txt', nouns);
  writeSet('names.txt', names);
  const json = JsonEncoder.withIndent('  ');
  File('$base/records.json').writeAsStringSync(json.convert(accepted));
  File('$base/review.json').writeAsStringSync(json.convert(rejected));
  File('$base/pairs.json').writeAsStringSync(json.convert(mappings));
  final official = jsonDecode(
    File('data/uzbek_language/licensed/official_examples/forms.json')
        .readAsStringSync(),
  ) as List;
  final origins = <String, Set<String>>{};
  for (final row in accepted) {
    (origins[row['old_latin'] as String] ??= {}).add(row['url'] as String);
  }
  for (final row in official) {
    final word = UzbekTransliterator.oldLatin(
      (row['form'] as String).toLowerCase(),
    );
    (origins[word] ??= {}).add('https://lex.uz/uz/docs/-1625271');
  }
  final ordered = origins.keys.toList()..sort();
  final table = StringBuffer(
    'old_latin\tnew_latin\tcyrillic\tsources\treview\n',
  );
  for (final word in ordered) {
    final cyr = engine.convert(
      word,
      from: UzbekScript.latin,
      to: UzbekScript.cyrillic,
    );
    table.writeln(
      [
        word,
        UzbekTransliterator.newLatin(word),
        cyr.text,
        origins[word]!.join(' | '),
        cyr.review.isEmpty
            ? 'community_or_rule_derived'
            : 'human_review_required',
      ].join('\t'),
    );
  }
  File('$base/unified_lexicon.tsv').writeAsStringSync(table.toString());
  File('$base/manifest.json').writeAsStringSync(
    json.convert({
      'version': '2026.10.24.1',
      'license': 'CC-BY-SA-4.0',
      'source': 'https://kaikki.org/dictionary/Uzbek/',
      'original': 'English and Russian Wiktionary Uzbek sections; authors in linked page histories',
      'source_rows': rows.length,
      'accepted_records': accepted.length,
      'words': words.length,
      'proper_names': names.length,
      'noun_roots': nouns.length,
      'pairs': mappings.length,
      'pair_conflicts': conflicts.toList(),
      'rejected': rejected.length,
      'warning': 'Not all Uzbek words; community spellings require linguistic review. Inflected candidates are not certified dictionary headwords.',
    }),
  );
  stdout.writeln(File('$base/manifest.json').readAsStringSync());
}
