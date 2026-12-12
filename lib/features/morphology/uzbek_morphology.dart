import 'noun_morphology.dart';
import 'verb_morphology.dart';

class UzbekMorphology {
  UzbekMorphology(Set<String> nounRoots)
    : nouns = UzbekNounMorphology(nounRoots);

  final UzbekNounMorphology nouns;
  final verbs = const UzbekVerbMorphology();

  bool recognizes(String key) => verbs.recognizes(key) || nouns.recognizes(key);

  String? ruleCorrection(String key) =>
      nouns.ruleCorrection(key) ?? verbs.ruleCorrection(key);
}
