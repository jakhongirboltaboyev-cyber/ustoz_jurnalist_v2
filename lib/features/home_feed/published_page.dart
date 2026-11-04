import 'package:flutter/material.dart';

import '../../repositories/local_repository_base.dart';
import '../../ui/design.dart';
import '../admission/controller.dart' show admissionActor;
import '../admission/storage.dart';
import 'catalog.dart';

/// Generic reader for future, actually published registry assets, not a new course.
/// Practices do not mark an existing course complete or award CV points.
class PublishedFeedLessonPage extends StatefulWidget {
  final FeedLesson lesson;
  final String actor;
  const PublishedFeedLessonPage({
    super.key,
    required this.lesson,
    required this.actor,
  });
  @override
  State<PublishedFeedLessonPage> createState() =>
      _PublishedFeedLessonPageState();
}

class _PublishedFeedLessonPageState extends State<PublishedFeedLessonPage> {
  LocalRepository? repository;
  Map<String, int> answers = {};
  bool busy = true;
  String? error;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final repo = await openAdmissionRepository(
        '${widget.actor}-home-lesson-${admissionActor(widget.lesson.id)}',
      );
      final saved = await repo.read();
      if (saved != null) {
        if (saved['schemaVersion'] != 1 ||
            saved['actor'] != widget.actor ||
            saved['lessonId'] != widget.lesson.id ||
            saved['answers'] is! Map) {
          throw const FormatException();
        }
        final restored = Map<String, int>.from(saved['answers'] as Map);
        for (final e in restored.entries) {
          final q = widget.lesson.verifiedQuestions
              .where((q) => q.questionId == e.key)
              .firstOrNull;
          if (q != null && (e.value < 0 || e.value >= q.options.length)) {
            throw const FormatException();
          }
        }
        answers = restored;
      }
      if (mounted) {
        setState(() {
          repository = repo;
          busy = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => error = 'Mashq xotirasi ochilmadi. Asl ma’lumot saqlanadi.',
        );
      }
    }
  }

  Future<void> choose(FeedQuestion q, int index) async {
    if (busy || answers.containsKey(q.questionId) || repository == null) return;
    setState(() => busy = true);
    final next = {...answers, q.questionId: index};
    try {
      await repository!.write({
        'schemaVersion': 1,
        'actor': widget.actor,
        'lessonId': widget.lesson.id,
        'answers': next,
      });
      if (mounted) {
        setState(() {
          answers = next;
          error = null;
        });
      }
    } catch (_) {
      if (mounted) setState(() => error = 'Saqlanmadi. Qayta urinib ko‘ring.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PageFrame(
    title: widget.lesson.title,
    showDemo: false,
    children: [
      Text(widget.lesson.body, style: Theme.of(context).textTheme.titleMedium),
      if (error != null)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Text(error!),
        ),
      for (final q in widget.lesson.verifiedQuestions) ...[
        const SizedBox(height: 24),
        Text(q.question, style: Theme.of(context).textTheme.titleLarge),
        if (q.type == 'open_response')
          const Text(
            'Ochiq savol. Javob qat’iy to‘g‘ri yoki noto‘g‘ri deb baholanmaydi.',
          ),
        for (final option in q.options.indexed)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: OutlinedButton(
              onPressed: busy || answers.containsKey(q.questionId)
                  ? null
                  : () => choose(q, option.$1),
              child: Text(
                '${answers[q.questionId] == option.$1 ? '✓ ' : ''}${option.$2}',
              ),
            ),
          ),
        if (answers.containsKey(q.questionId))
          Text(
            answers[q.questionId] == q.correct
                ? 'Javob mos.'
                : 'Manbadagi javob: ${q.options[q.correct!]}',
          ),
      ],
    ],
  );
}
