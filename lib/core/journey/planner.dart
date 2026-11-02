import 'catalog.dart';
import '../analysis.dart';
import '../memory.dart';
import '../models.dart';

class DailyActionPlanner {
  const DailyActionPlanner();
  List<RecommendationCandidate> rank(
    CoreMemory memory,
    List<ContentMetadata> catalog,
    Set<String> completed,
    Set<String> hidden,
    Set<String> interests,
    Map<String, bool> links,
    DateTime now, {
    String? requested,
    List<VerifiedCourseOffer> offers = const [],
    bool allowPaid = false,
  }) {
    if (!memory.preferences.enabled) return [];
    final today = localDay(now),
        a = CoreAnalysis(
          memory,
          catalog,
          include: (e) => e.action == 'quiz_completed',
        );
    final result = <RecommendationCandidate>[];
    bool disabled(String id) => links[moduleFor(id)] == false;
    final latest = memory.events.values.toList()
      ..sort((a, b) => b.at.compareTo(a.at));
    for (final c in catalog) {
      if (!c.available ||
          hidden.contains(c.id) ||
          disabled(c.id) ||
          c.kind == ActivityKind.cv) {
        continue;
      }
      if (c.id.startsWith('admission:') &&
          c.id != 'admission:guide' &&
          c.id != 'admission:esse_nima' &&
          c.id != 'admission:essay_01' &&
          !completed.contains('admission:esse_nima') &&
          !completed.contains('admission:essay_01')) {
        continue;
      }
      final admissionDraft = latest
          .where(
            (e) =>
                e.contentId == c.id &&
                e.action == 'essay_draft_saved' &&
                !latest.any(
                  (done) =>
                      done.contentId == c.id &&
                      [
                        'admission_lesson_completed',
                        'essay_practice_completed',
                        'interview_practice_completed',
                      ].contains(done.action) &&
                      !done.at.isBefore(e.at),
                ),
          )
          .firstOrNull;
      final admissionDone = latest
          .where((e) => e.action == 'admission_lesson_completed')
          .firstOrNull;
      final restored = latest
          .where(
            (e) =>
                e.contentId == c.id && e.action == 'module_progress_restored',
          )
          .firstOrNull;
      final pending =
          memory.pending
              .where(
                (e) => e.contentId == c.id && e.type == CoreEventType.started,
              )
              .toList()
            ..sort((a, b) => b.at.compareTo(a.at));
      if (c.minutes > memory.preferences.maxMinutes &&
          requested != c.id &&
          pending.isEmpty &&
          admissionDraft == null) {
        continue;
      }
      if (c.kind == ActivityKind.lesson && completed.contains(c.id)) continue;
      if (c.id == 'daily-v1' &&
          latest.any(
            (e) =>
                e.contentId == c.id &&
                e.type == CoreEventType.completed &&
                e.day == today,
          )) {
        continue;
      }
      final decisions = memory.decisions.values
          .where((d) => d.contentId == c.id)
          .map((d) => d.id)
          .toSet();
      if (requested != c.id &&
          memory.feedback.values.any(
            (f) =>
                f.kind == FeedbackKind.dismissed &&
                decisions.contains(f.decisionId) &&
                dayDistance(f.day, today) >= 0 &&
                dayDistance(f.day, today) < 2,
          )) {
        continue;
      }
      final offer = offers
          .where((o) => o.content.id == c.id && o.usable)
          .firstOrNull;
      if (!c.free &&
          (!allowPaid ||
              offer == null ||
              !c.topics.any(interests.contains) ||
              c.prerequisiteLessonIds.isEmpty ||
              !c.prerequisiteLessonIds.any(completed.contains))) {
        continue;
      }
      var tier = 4;
      var reason = 'Qiziqishingizga mos ixtiyoriy vosita.';
      final evidence = <String>[];
      if (requested == c.id) {
        tier = 0;
        reason = 'O‘zingiz tanlagan ishni davom ettiring.';
      } else if (pending.isNotEmpty ||
          restored != null ||
          admissionDraft != null) {
        tier = 1;
        reason = 'Boshlagan darsingizni davom ettirishingiz mumkin.';
        evidence.add(
          pending.isNotEmpty
              ? pending.first.id
              : admissionDraft?.id ?? restored!.id,
        );
        if (admissionDraft != null) {
          reason = 'Saqlangan qoralamangizni davom ettiring.';
        }
      } else if (!c.free) {
        tier = 5;
        reason =
            'Mos bepul darsdan keyingi chuqur kursni ixtiyoriy ko‘ring. ${offer!.priceLabel}';
        evidence.addAll(
          latest
              .where(
                (e) =>
                    e.action == 'lesson_completed' &&
                    c.prerequisiteLessonIds.contains(e.contentId),
              )
              .map((e) => e.id),
        );
        if (evidence.isEmpty) continue;
      } else {
        final needs = c.topics.map(a.progress).where((p) => p.need > 0).toList()
          ..sort((x, y) => y.need.compareTo(x.need));
        final game = latest
            .where((e) => e.action == 'game_completed')
            .firstOrNull;
        final mixed = latest
            .where(
              (e) =>
                  e.action == 'text_analyzed' &&
                  (e.counters['mixedScripts'] ?? 0) > 0,
            )
            .firstOrNull;
        final apostrophe = latest
            .where(
              (e) =>
                  e.action == 'text_analyzed' &&
                  (e.counters['apostropheSuggestions'] ?? 0) > 0,
            )
            .firstOrNull;
        final speech = latest
            .where(
              (e) =>
                  [
                    'pronunciation_exercise_completed',
                    'breathing_exercise_completed',
                    'teleprompter_session_completed',
                    'baseline_audio_saved',
                    'lesson_completed',
                  ].contains(e.action) &&
                  (e.contentId.startsWith('notiqlik') ||
                      e.contentId == 'teleprompter'),
            )
            .firstOrNull;
        final admissionQuiz = latest
            .where((e) => e.action == 'admission_quiz_completed')
            .firstOrNull;
        if (c.id == 'admission:review' &&
            admissionQuiz != null &&
            (admissionQuiz.counters['correctAnswers'] ?? 3) < 3) {
          tier = 2;
          reason = 'Bilim savollaridan keyin oldingi mavzuni qayta o‘qing. Bu subyektiv esse bahosi emas.';
          evidence.add(admissionQuiz.id);
        } else if (c.id.startsWith('admission:') && admissionDone != null) {
          final next = catalog
              .where(
                (x) =>
                    x.id.startsWith('admission:') &&
                    x.kind == ActivityKind.lesson &&
                    !completed.contains(x.id) &&
                    !hidden.contains(x.id),
              )
              .firstOrNull;
          if (c.id == next?.id || c.id == 'admission:interview') {
            tier = 2;
            reason = c.id == 'admission:interview'
                ? 'Darsdan keyin suhbat savoliga o‘z javobingizni mashq qiling.'
                : 'Oldingi mavzudan keyingi amaliy darsni ixtiyoriy davom ettiring.';
            evidence.add(admissionDone.id);
          } else {
            continue;
          }
        } else if (c.id.startsWith('admission:') &&
            c.id != 'admission:esse_nima') {
          continue;
        } else if (c.kind == ActivityKind.lesson &&
            needs.isNotEmpty &&
            !c.id.startsWith('notiqlik')) {
          tier = 2;
          reason = 'Oldingi test javobingizga mos bepul mavzuni mustahkamlang.';
          evidence.addAll(
            a
                .evidenceFor(needs.first.topicId)
                .where((e) => e.outcomes[needs.first.topicId] == false)
                .map((e) => e.id),
          );
        } else if (c.id == 'lesson-source' && game != null) {
          tier = 2;
          reason = 'Fake News’da mashq qildingiz. Manbani tekshirish bo‘yicha bepul darsni ixtiyoriy ko‘ring.';
          evidence.add(game.id);
        } else if (c.id == 'service-script' && mixed != null) {
          tier = 2;
          reason = 'Tekshiruvda aralash yozuv belgilandi. Yozuvni o‘girish vositasini ixtiyoriy ko‘ring.';
          evidence.add(mixed.id);
        } else if (c.id == 'lesson-spelling' && apostrophe != null) {
          tier = 2;
          reason = 'Imlo takliflarida tutuq belgisi farqi bor. Bepul qoida bilan solishtiring.';
          evidence.add(apostrophe.id);
        } else if (c.id.startsWith('notiqlik:') && speech != null) {
          final next = catalog
              .where(
                (x) =>
                    x.id.startsWith('notiqlik:') &&
                    !completed.contains(x.id) &&
                    !hidden.contains(x.id),
              )
              .firstOrNull;
          if (next?.id != c.id) continue;
          tier = 2;
          reason = speech.contentId == 'teleprompter'
              ? 'Suflyorda mashq qildingiz. Notiqlikni ixtiyoriy davom ettiring.'
              : 'Notiqlikdagi amaliyotingizdan keyingi bepul qadam.';
          evidence.add(speech.id);
        } else if (c.kind == ActivityKind.lesson ||
            c.kind == ActivityKind.dailyTest) {
          tier = 3;
          reason = 'Qisqa bepul mashq bilan bugungi qadamni boshlang.';
        } else if (!c.topics.any(interests.contains)) {
          continue;
        }
      }
      final explicitInterest = c.topics.any(interests.contains) ? 10.0 : 0.0;
      final score =
          (6 - tier) * 1000 +
          explicitInterest +
          (c.id == 'daily-v1' ? 5 : 0) -
          c.minutes * .1;
      result.add(
        RecommendationCandidate(c, score, reason, evidence.take(20).toList(), {
          'priority': tier.toDouble(),
          'interest': explicitInterest,
          if (pending.isNotEmpty)
            'resumeAt': pending.first.at.millisecondsSinceEpoch.toDouble(),
          if (admissionDraft != null)
            'resumeAt': admissionDraft.at.millisecondsSinceEpoch.toDouble(),
          if (pending.isEmpty && restored != null && admissionDraft == null)
            'resumeAt': restored.at.millisecondsSinceEpoch.toDouble(),
        }),
      );
    }
    result.sort((a, b) {
      if (a.factors['priority'] == 1 && b.factors['priority'] == 1) {
        final time = (b.factors['resumeAt'] ?? 0).compareTo(
          a.factors['resumeAt'] ?? 0,
        );
        if (time != 0) return time;
      }
      final cmp = b.score.compareTo(a.score);
      return cmp == 0 ? a.content.id.compareTo(b.content.id) : cmp;
    });
    return result;
  }
}
