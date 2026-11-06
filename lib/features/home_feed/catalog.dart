import '../reportaj/registry.dart';

import 'dart:convert';

import 'package:flutter/services.dart';

import '../../domain/ecosystem.dart';
import '../admission/model.dart';
import '../lesson_one/model.dart';

/// Questions retain their actual source; open responses never acquire options.
class FeedQuestion {
  final String questionId, lessonId, sourceRef, type, question;
  final List<String> options;
  final int? correct;
  const FeedQuestion({
    required this.questionId,
    required this.lessonId,
    required this.sourceRef,
    required this.type,
    required this.question,
    this.options = const [],
    this.correct,
  });
  bool get valid =>
      questionId.isNotEmpty &&
      lessonId.isNotEmpty &&
      sourceRef.isNotEmpty &&
      question.trim().isNotEmpty &&
      (type == 'open_response'
          ? options.isEmpty && correct == null
          : type == 'single_choice' &&
                options.length >= 2 &&
                options.every((o) => o.trim().isNotEmpty) &&
                options.toSet().length == options.length &&
                correct != null &&
                correct! >= 0 &&
                correct! < options.length);
}

class FeedLesson {
  final String id, title, sourceRef, destination, body;
  final bool active, published;
  final List<FeedQuestion> questions;
  const FeedLesson({
    required this.id,
    required this.title,
    required this.sourceRef,
    required this.destination,
    this.body = '',
    this.active = true,
    this.published = true,
    this.questions = const [],
  });
  List<FeedQuestion> get verifiedQuestions => questions
      .where(
        (q) =>
            q.valid &&
            q.lessonId == id &&
            q.sourceRef.startsWith('$sourceRef#'),
      )
      .toList();
}

class FeedEntry {
  final String id, type;
  final FeedLesson? lesson;
  final ReportajLesson? reportaj;
  const FeedEntry(this.id, this.type, [this.lesson, this.reportaj]);
}

/// Only registered published source adapters enter the feed. No prose-to-MCQ generator.
class HomeFeedCatalog {
  final List<FeedLesson> lessons;
  final bool includeReportaj;
  HomeFeedCatalog(Iterable<FeedLesson> input, {this.includeReportaj = false})
    : lessons = List.unmodifiable(
        input.where(
          (l) =>
              l.active &&
              l.published &&
              l.id.isNotEmpty &&
              l.title.isNotEmpty &&
              l.sourceRef.isNotEmpty,
        ),
      );
  List<FeedEntry> get entries => entriesFor(const {}, DateTime(2026));
  List<FeedEntry> entriesFor(Set<String> completed, DateTime day) {
    final result = <FeedEntry>[
      const FeedEntry('journalism_entrance_promo', 'promo_admission'),
      const FeedEntry('daily_lesson_test', 'daily_test'),
      const FeedEntry('cv_entry', 'cv_entry'),
      const FeedEntry('journalist_day', 'journalist_of_day'),
    ];
    if (includeReportaj) {
      final snippet = selectReportajSnippet(completed, day);
      result.add(
        FeedEntry(snippet.snippetId, 'reportaj_snippet', null, snippet),
      );
    }
    final seen = <String>{};
    for (final l in lessons) {
      if (!seen.add(l.id)) continue;
      result.add(FeedEntry('lesson:${l.id}', 'lesson_entry', l));
      if (l.verifiedQuestions.any((q) => q.type == 'single_choice')) {
        result.add(FeedEntry('quiz:${l.id}', 'lesson_quiz', l));
      }
    }
    return List.unmodifiable(result);
  }

  /// Existing daily scoring remains valid only when its entire bank resolves.
  bool get dailyBankVerified => dailyQuestions.every(
    (q) => lessons.any(
      (l) =>
          l.id == q.lessonId &&
          l.verifiedQuestions.any(
            (v) =>
                v.questionId == q.id &&
                v.question == q.text &&
                v.correct == q.correct &&
                v.options.join('\u0000') == q.options.join('\u0000'),
          ),
    ),
  );

  /// Asset registry supports new published lessons without another widget switch case.
  /// Missing sources/drafts are excluded, not converted into invented questions.
  static Future<List<FeedLesson>> discoverPublished(AssetBundle bundle) async {
    final registry = jsonDecode(
      await bundle.loadString('assets/home_feed/published_lessons.json'),
    ) as Map;
    if (registry['schemaVersion'] != 1 || registry['items'] is! List) {
      throw const FormatException('Published registry');
    }
    final result = <FeedLesson>[];
    final seen = <String>{};
    for (final raw in registry['items'] as List) {
      if (raw is! Map || raw['active'] != true || raw['published'] != true) {
        continue;
      }
      final asset = raw['asset'];
      if (asset is! String ||
          !asset.startsWith('assets/home_feed/') ||
          asset.contains('..')) {
        continue;
      }
      try {
        final source = jsonDecode(await bundle.loadString(asset)) as Map;
        final id = source['id'], title = source['title'], body = source['body'];
        if (id is! String ||
            id.isEmpty ||
            id != raw['id'] ||
            !seen.add(id) ||
            title is! String ||
            title.trim().isEmpty ||
            body is! String ||
            body.trim().isEmpty) {
          continue;
        }
        final questions = <FeedQuestion>[];
        final questionIds = <String>{};
        for (final e in (source['questions'] as List? ?? []).indexed) {
          final q = e.$2;
          if (q is! Map ||
              q['id'] is! String ||
              !questionIds.add(q['id'] as String) ||
              q['question'] is! String ||
              q['type'] is! String ||
              (q['options'] != null &&
                  (q['options'] is! List ||
                      !(q['options'] as List).every((o) => o is String)))) {
            continue;
          }
          final question = FeedQuestion(
            questionId: q['id'] as String,
            lessonId: id,
            sourceRef: '$asset#questions/${e.$1}',
            type: q['type'] as String,
            question: q['question'] as String,
            options: List<String>.from(q['options'] as List? ?? []),
            correct: q['correct_index'] is int
                ? q['correct_index'] as int
                : null,
          );
          if (question.valid) questions.add(question);
        }
        result.add(
          FeedLesson(
            id: id,
            title: title,
            body: body,
            sourceRef: asset,
            destination: 'asset',
            questions: questions,
          ),
        );
      } catch (_) {
        /* Unavailable/malformed sources stay unpublished in the feed. */
      }
    }
    return result;
  }

  static Future<HomeFeedCatalog> load() async {
    const miniSource = 'lib/domain/ecosystem.dart';
    final result = <FeedLesson>[
      for (final l in miniLessons)
        FeedLesson(
          id: l.id,
          title: l.title,
          sourceRef: miniSource,
          destination: 'mini',
          questions: [
            for (final q in dailyQuestions.where((q) => q.lessonId == l.id))
              FeedQuestion(
                questionId: q.id,
                lessonId: l.id,
                sourceRef: '$miniSource#dailyQuestions/${q.id}',
                type: 'single_choice',
                question: q.text,
                options: q.options,
                correct: q.correct,
              ),
          ],
        ),
    ];
    const firstSource = 'lib/features/lesson_one/model.dart';
    result.add(
      FeedLesson(
        id: firstJournalismLessonId,
        title: 'Jurnalistika nima?',
        sourceRef: firstSource,
        destination: 'journalism-one',
        questions: [
          for (final q in lessonDecisions.indexed)
            FeedQuestion(
              questionId: '$firstJournalismLessonId:${q.$1}',
              lessonId: firstJournalismLessonId,
              sourceRef: '$firstSource#lessonDecisions/${q.$1}',
              type: 'single_choice',
              question: q.$2.question,
              options: q.$2.options,
              correct: q.$2.correct,
            ),
        ],
      ),
    );
    const speechSource = 'assets/notiqlik/kurs_manifest.json';
    final speech = jsonDecode(await rootBundle.loadString(speechSource)) as Map;
    for (final l in (speech['lessons'] as List).cast<Map>()) {
      if (l['active'] == false || l['published'] == false) continue;
      result.add(
        FeedLesson(
          id: l['id'] as String,
          title: l['title'] as String,
          sourceRef: speechSource,
          destination: 'notiqlik',
        ),
      );
    }
    // Read existing curriculum; never write or replace its files/state/routes.
    final content = await AdmissionContent.load();
    for (final l in content.tracks) {
      final id = l['id'] as String;
      final source = id == 'essay_01'
          ? 'assets/admission/swipe/first_lesson/lesson_01.json'
          : id.startsWith('essay_')
          ? 'assets/admission/swipe/03_esse/esse_2_3_darslar.json'
          : 'assets/admission/swipe/04_suhbat/uch_dars_interaktiv.json';
      final questions = <FeedQuestion>[];
      final exercises =
          (l['exercises'] as List? ??
          (l['exercise'] == null ? [] : [l['exercise']]));
      for (final e in exercises.indexed) {
        final raw = e.$2 as Map;
        // A stylistic preferred_index is guidance, not an objective answer key.
        if (raw['type'] != 'single_choice' || raw['correct_index'] is! int) {
          continue;
        }
        questions.add(
          FeedQuestion(
            questionId: '$id:exercise:${e.$1}',
            lessonId: id,
            sourceRef: '$source#$id/exercises/${e.$1}',
            type: 'single_choice',
            question: (raw['prompt'] ?? raw['question'] ?? '').toString(),
            options: List<String>.from(raw['options'] as List? ?? []),
            correct: raw['correct_index'] as int,
          ),
        );
      }
      result.add(
        FeedLesson(
          id: id,
          title: l['title'] as String,
          sourceRef: source,
          destination: 'admission',
          questions: questions,
        ),
      );
    }
    const source = 'assets/admission/swipe/04_suhbat/suhbat_40_savol.json';
    result.add(
      FeedLesson(
        id: 'suhbat_bank',
        title: '40 savolli suhbat trenajyori',
        sourceRef: source,
        destination: 'admission',
        questions: [
          for (final q in content.questions)
            FeedQuestion(
              questionId: q['id'] as String,
              lessonId: 'suhbat_bank',
              sourceRef: '$source#${q['id']}',
              type: 'open_response',
              question: (q['question'] ?? q['text'] ?? '').toString(),
            ),
        ],
      ),
    );
    result.addAll(await discoverPublished(rootBundle));
    return HomeFeedCatalog(result, includeReportaj: true);
  }
}

class FeedPerson {
  final String id, name, portrait, question, explanation;
  final List<String> options;
  final int correct;
  const FeedPerson({
    required this.id,
    required this.name,
    required this.portrait,
    required this.question,
    required this.explanation,
    required this.options,
    required this.correct,
  });
  factory FeedPerson.fromJson(Map<String, dynamic> j) {
    final p = FeedPerson(
      id: j['id'] as String,
      name: j['name'] as String,
      portrait: j['portrait'] as String,
      question: j['question'] as String,
      explanation: j['answer_explanation'] as String,
      options: List<String>.from(j['options'] as List),
      correct: j['correct_index'] as int,
    );
    if (p.id.isEmpty ||
        p.name.isEmpty ||
        !p.portrait.startsWith('assets/') ||
        p.portrait.contains('..') ||
        p.options.length < 2 ||
        p.correct < 0 ||
        p.correct >= p.options.length) {
      throw const FormatException('Invalid journalist');
    }
    return p;
  }
  static Future<List<FeedPerson>> load() async {
    final raw = jsonDecode(
      await rootBundle.loadString('assets/home_feed/journalists.json'),
    ) as Map;
    final people = (raw['items'] as List)
        .map((e) => FeedPerson.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    if (people.isEmpty ||
        people.map((p) => p.id).toSet().length != people.length) {
      throw const FormatException('Duplicate or missing journalist');
    }
    return people;
  }
}
