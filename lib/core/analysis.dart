import 'memory.dart';
import 'models.dart';

class CoreAnalysis {
  final CoreMemory memory;
  final List<ContentMetadata> catalog;
  final bool Function(ActivityEvent)? include;
  CoreAnalysis(this.memory, this.catalog, {this.include});
  Iterable<ActivityEvent> get selected =>
      memory.events.values.where((e) => include?.call(e) ?? true);
  ContentMetadata? metadata(String id) {
    for (final c in catalog) {
      if (c.id == id) return c;
    }
    return null;
  }

  Set<String> topics(ActivityEvent e) => {
    ...e.outcomes.keys,
    ...?metadata(e.contentId)?.topics,
  };
  List<ActivityEvent> evidenceFor(String topic) => selected
      .where(
        (e) =>
            topics(e).contains(topic) &&
            [
              CoreEventType.started,
              CoreEventType.opened,
              CoreEventType.completed,
              CoreEventType.saved,
              CoreEventType.interest,
            ].contains(e.type),
      )
      .toList();
  UserInterest interest(String topic) {
    final count = evidenceFor(topic).map((e) => e.sessionId).toSet().length;
    return UserInterest(topic, count / (count + 4), count);
  }

  TopicProgress progress(String topic) {
    final p = TopicProgress(topic);
    final es = selected.where((e) => e.outcomes.containsKey(topic)).toList()
      ..sort((a, b) => a.at.compareTo(b.at));
    for (final e in es) {
      p.observations++;
      if (e.outcomes[topic]!) p.correct++;
    }
    for (final e in es.skip(es.length > 2 ? es.length - 2 : 0)) {
      p.recentCount++;
      if (e.outcomes[topic]!) p.recentCorrect++;
    }
    return p;
  }

  double get abandonmentRisk {
    final starts = selected
        .where((e) => e.type == CoreEventType.started)
        .length;
    return starts < 3 ? 0 : memory.unfinishedStarts.length / starts;
  }
}
