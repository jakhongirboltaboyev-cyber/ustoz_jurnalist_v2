part 'registry.g.dart';

/// Stable IDs add to existing progress; legacy Reportyorlik IDs remain intact.
class ReportajLesson {
  final int order;
  final String slug, title, article, snippetId, headline, excerpt, cta;
  final bool outline;
  final List<String> images;
  final String? video;
  const ReportajLesson({
    required this.order,
    required this.slug,
    required this.title,
    required this.article,
    required this.outline,
    required this.images,
    this.video,
    required this.snippetId,
    required this.headline,
    required this.excerpt,
    required this.cta,
  });
  String get id => 'reportaj:$slug';
}

ReportajLesson? reportajLesson(String id) =>
    reportajLessons.where((l) => l.id == id).firstOrNull;

/// One fragment at a time, progressing to the first unread article. On completion
/// of all articles, revisit one per calendar day. Never manufactures a quiz.
ReportajLesson selectReportajSnippet(Set<String> completed, DateTime day) =>
    reportajLessons.where((l) => !completed.contains(l.id)).firstOrNull ??
    reportajLessons[DateTime.utc(
          day.year,
          day.month,
          day.day,
        ).difference(DateTime.utc(2026)).inDays.abs() %
        reportajLessons.length];
