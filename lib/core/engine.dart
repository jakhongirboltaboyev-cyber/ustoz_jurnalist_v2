import 'analysis.dart';
import 'config.dart';
import 'memory.dart';
import 'models.dart';

class RecommendationEngine implements LocalRecommendationStrategy {
  final CoreMemory memory;
  final RecommendationConfig config;
  RecommendationEngine(
    this.memory, {
    this.config = const RecommendationConfig(),
  });
  @override
  List<RecommendationCandidate> rank(
    List<ContentMetadata> catalog,
    DateTime now,
  ) {
    if (!memory.preferences.enabled) return [];
    final today = localDay(now), a = CoreAnalysis(memory, catalog);
    final result = <RecommendationCandidate>[];
    for (final c in catalog) {
      if (!c.available ||
          c.minutes > memory.preferences.maxMinutes ||
          [
            ActivityKind.spelling,
            ActivityKind.transliteration,
            ActivityKind.lego,
            ActivityKind.media,
          ].contains(c.kind)) {
        continue;
      }
      if (c.kind == ActivityKind.lesson && memory.completed(c.id)) continue;
      if (c.kind == ActivityKind.cv && memory.completed(c.id)) continue;
      if (c.kind == ActivityKind.fakeNews && memory.completed(c.id)) {
        continue; // Only one real demo case exists.
      }
      if (c.kind == ActivityKind.dailyTest &&
          memory.events.values.any(
            (e) =>
                e.contentId == c.id &&
                e.type == CoreEventType.completed &&
                e.day == today,
          )) {
        continue;
      }
      final related = memory.decisions.values
          .where((d) => d.contentId == c.id)
          .toList();
      final rejected = memory.feedback.values
          .where(
            (f) =>
                f.kind == FeedbackKind.dismissed &&
                related.any((d) => d.id == f.decisionId),
          )
          .toList();
      if (rejected.any((f) {
        final age = dayDistance(f.day, today);
        return age <
            (c.free
                ? config.dismissCooldownDays
                : config.paidDismissCooldownDays);
      })) {
        continue;
      }
      if (related.where((d) => d.day == today).length >=
              config.maxShowsPerDay &&
          !(memory.current?.contentId == c.id &&
              !memory.hasResponse(memory.current!.id))) {
        continue;
      }
      // A paid catalog description is eligible only after genuine free value and repeated matching interest.
      if (!c.free) {
        if (c.prerequisiteLessonIds.isEmpty ||
            !c.prerequisiteLessonIds.any(memory.completed)) {
          continue;
        }
        final es = c.topics.expand(a.evidenceFor).toList();
        if (es.map((e) => e.sessionId).toSet().length <
                config.minimumPaidSessions ||
            es.map((e) => e.day).toSet().length < config.minimumPaidDays) {
          continue;
        }
      }
      final topicProgress = c.topics.map(a.progress).toList();
      final weakest = topicProgress.isEmpty
          ? null
          : (topicProgress..sort((x, y) => y.need.compareTo(x.need))).first;
      final interest =
          c.topics.fold<double>(0, (v, t) => v + a.interest(t).confidence) /
          (c.topics.isEmpty ? 1 : c.topics.length);
      final need = weakest?.need ?? 0;
      final evidence = <String>[];
      final pending = memory.pending.where((e) => e.contentId == c.id).toList();
      final recentCompletions = memory.events.values
          .where(
            (e) =>
                e.contentId == c.id &&
                e.type == CoreEventType.completed &&
                dayDistance(e.day, today) >= 0 &&
                dayDistance(e.day, today) < 7,
          )
          .length;
      final accepted = memory.feedback.values
          .where(
            (f) =>
                f.kind == FeedbackKind.completed &&
                related.any((d) => d.id == f.decisionId),
          )
          .length;
      final base = switch (c.kind) {
        ActivityKind.dailyTest => 18.0,
        ActivityKind.fakeNews => 16.0,
        ActivityKind.lesson => 12.0,
        ActivityKind.cv => 5.0,
        ActivityKind.course => c.free ? 3.0 : 1.0,
        _ => 0.0,
      };
      final factors = <String, double>{
        'base': base,
        'quality': 4,
        'interest': interest * config.interest,
        'need': c.kind == ActivityKind.lesson ? need * config.need : 0,
        'novelty':
            related.isEmpty ||
                (memory.current?.contentId == c.id &&
                    !memory.hasResponse(memory.current!.id))
            ? config.novelty
            : 0,
        'resume': pending.isNotEmpty ? config.resume : 0,
        'duration': -c.minutes * .3 - a.abandonmentRisk * c.minutes,
        'repetition': -recentCompletions * config.fatigue,
        'success': accepted * config.success / (accepted + 2),
        'rejection': -rejected.length * config.rejection,
      };
      var reason = 'Mavjud bepul faoliyatdan qisqa qadam bilan boshlang.';
      if (pending.isNotEmpty) {
        reason = 'Boshlangan faoliyatingiz hali yakunlanmagan.';
        evidence.add(pending.last.id);
      } else if (c.kind == ActivityKind.lesson && need > 0) {
        reason = 'Oldingi javoblaringizda shu mavzuni mustahkamlash ehtiyoji ko‘rindi.';
        evidence.addAll(
          a
              .evidenceFor(weakest!.topicId)
              .where((e) => e.outcomes[weakest.topicId] == false)
              .map((e) => e.id),
        );
      } else if (!c.free) {
        reason = 'Mos bepul dars yakunlangan va mavzuga bir necha tashrifda qiziqish bildirgansiz. Kurs tavsifini ixtiyoriy ko‘ring.';
        evidence.addAll(c.topics.expand(a.evidenceFor).map((e) => e.id));
      } else if (c.kind == ActivityKind.fakeNews) {
        reason = 'Mavjud demo vaziyatda manbani tekshirishni mashq qiling.';
      } else if (c.kind == ActivityKind.cv) {
        reason = 'CVning ixtiyoriy bo‘limlarini davom ettirishingiz mumkin.';
      } else if (interest > 0) {
        reason = 'Oldingi faoliyatingizga mos bepul keyingi qadam.';
        evidence.addAll(c.topics.expand(a.evidenceFor).map((e) => e.id));
      }
      if (evidence.isEmpty && reason.startsWith('Oldingi')) {
        reason = 'Mavjud bepul faoliyatdan qisqa qadam bilan boshlang.';
      }
      result.add(
        RecommendationCandidate(
          c,
          factors.values.fold<double>(0, (s, v) => s + v),
          reason,
          evidence.toSet().take(20).toList(),
          factors,
        ),
      );
    }
    result.sort((x, y) {
      final score = y.score.compareTo(x.score);
      return score == 0 ? x.content.id.compareTo(y.content.id) : score;
    });
    return result;
  }

  RecommendationDecision? decide(List<ContentMetadata> catalog, DateTime now) {
    memory.prune(now);
    final ranked = rank(catalog, now);
    final old = memory.current;
    if (old != null &&
        old.day == localDay(now) &&
        !memory.hasResponse(old.id) &&
        ranked.isNotEmpty &&
        ranked.first.content.id == old.contentId) {
      return old;
    }
    if (ranked.isEmpty) {
      memory.currentDecisionId = null;
      return null;
    }
    final x = ranked.first;
    final d = RecommendationDecision(
      id: memory.nextId('recommendation'),
      contentId: x.content.id,
      day: localDay(now),
      reason: x.reason,
      score: x.score,
      evidence: x.evidence,
      factors: x.factors,
    );
    memory.decisions[d.id] = d;
    memory.currentDecisionId = d.id;
    return d;
  }
}
