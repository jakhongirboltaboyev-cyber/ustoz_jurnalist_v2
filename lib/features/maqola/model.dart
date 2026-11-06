part 'registry.g.dart';

class MaqolaLesson {
  final int order;
  final String slug, title, asset;
  final String? video;
  const MaqolaLesson({
    required this.order,
    required this.slug,
    required this.title,
    required this.asset,
    this.video,
  });
  String get id => 'maqola:$slug';
  bool get interactive => order == 3;
}

MaqolaLesson? maqolaLesson(String id) =>
    maqolaLessons.where((l) => l.id == id).firstOrNull;

class LeadStage {
  final String title, situation, explanation;
  final List<String> options;
  final int expected;
  const LeadStage({
    required this.title,
    required this.situation,
    required this.options,
    required this.expected,
    required this.explanation,
  });
}

/// Source's expected choices describe this exercise, not universal writing rules.
/// One answer per stage, no skipping, no duplicate scoring; replay is a new round.
class LeadRound {
  int index = 0;
  final List<int?> _answers = List.filled(leadStages.length, null);
  List<int?> get answers => List.unmodifiable(_answers);
  int? get selected => _answers[index];
  bool get finished => _answers.every((a) => a != null);
  int get score =>
      _answers.indexed.where((e) => e.$2 == leadStages[e.$1].expected).length;
  bool choose(int option) {
    if (selected != null ||
        option < 0 ||
        option >= leadStages[index].options.length) {
      return false;
    }
    _answers[index] = option;
    return true;
  }

  bool next() {
    if (selected == null || index == leadStages.length - 1) return false;
    index++;
    return true;
  }

  void replay() {
    index = 0;
    _answers.fillRange(0, _answers.length, null);
  }
}
