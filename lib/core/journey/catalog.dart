import '../../features/admission/model.dart' show peopleIds;
import '../../features/admission/model.dart' show admissionIds, admissionTitles;
import '../content_catalog.dart';
import '../models.dart';
import '../../features/notiqlik/model.dart' show notiqlikTitles;

/// Every available entry has a concrete, reviewed route in JourneyCoordinator.
List<ContentMetadata> journeyCatalog() => [
  for (final id in peopleIds)
    ContentMetadata(
      id: 'admission:person:$id',
      // Event metadata only; no standalone daily quiz recommendation route.
      available: false,
      title: 'Kunlik jurnalist savolidan kursga o‘tish',
      kind: ActivityKind.dailyTest,
      topics: {'writing'},
      minutes: 2,
      demo: false,
    ),
  for (var i = 0; i < admissionIds.length; i++)
    ContentMetadata(
      id: 'admission:${admissionIds[i]}',
      title: admissionTitles[i],
      kind: ActivityKind.lesson,
      topics: {'writing'},
      minutes: 5,
      demo: false,
    ),
  for (final item in const {
    'guide': 'Ijodiy imtihonga tayyorgarlik',
    'workshop': 'Boshlangan esseni davom ettirish',
    'interview': 'Suhbat mashqi',
    'exam': 'Sinov imtihoni',
    'quiz': 'Esse bo‘yicha bilimni mustahkamlash',
    'review': 'Oldingi darsni mustahkamlash',
  }.entries)
    ContentMetadata(
      id: 'admission:${item.key}',
      title: item.value,
      kind: ActivityKind.course,
      topics: {'writing'},
      minutes: 5,
      demo: false,
    ),
  ...coreCatalog(cvIncomplete: false).where(
    (c) =>
        c.available &&
        c.free &&
        c.kind != ActivityKind.cv &&
        c.kind != ActivityKind.course &&
        ![
          ActivityKind.lego,
          ActivityKind.spelling,
          ActivityKind.transliteration,
          ActivityKind.media,
        ].contains(c.kind),
  ),
  for (var i = 1; i <= 5; i++)
    ContentMetadata(
      id: 'notiqlik:$i',
      title: 'Notiqlik: ${notiqlikTitles[i - 1]}',
      kind: ActivityKind.lesson,
      topics: {'speaking'},
      minutes: 3,
      demo: false,
    ),
  const ContentMetadata(
    id: 'notiqlik',
    title: 'Notiqlik — kundalik mashq',
    kind: ActivityKind.course,
    topics: {'speaking'},
    minutes: 3,
    demo: false,
  ),
  const ContentMetadata(
    id: 'service-spelling',
    title: 'Tahlilchi',
    kind: ActivityKind.spelling,
    topics: {'spelling'},
    minutes: 3,
    demo: false,
  ),
  const ContentMetadata(
    id: 'service-script',
    title: 'O‘girish',
    kind: ActivityKind.transliteration,
    topics: {'spelling'},
    minutes: 2,
    demo: false,
  ),
  const ContentMetadata(
    id: 'teleprompter',
    title: 'Suflyor',
    kind: ActivityKind.media,
    topics: {'speaking'},
    minutes: 3,
    demo: false,
  ),
];

enum JourneyAction {
  lessonStarted,
  lessonCompleted,
  quizCompleted,
  breathingCompleted,
  pronunciationCompleted,
  practiceCompleted,
  textAnalyzed,
  textTransliterated,
  teleprompterCompleted,
  audioSaved,
  baselineSaved,
  finalAudioSaved,
  gameCompleted,
  opened,
  dailyQuizAnswered,
  dailyProfileRevealed,
  abituriyentCourseOpened,
  admissionGuideOpened,
  admissionQuizCompleted,
  essayDraftSaved,
  essayPracticeCompleted,
  interviewPracticeCompleted,
  admissionLessonCompleted,
}

CoreEventType eventType(JourneyAction a) => switch (a) {
  JourneyAction.lessonStarted => CoreEventType.started,
  JourneyAction.dailyQuizAnswered => CoreEventType.saved,
  JourneyAction.dailyProfileRevealed ||
  JourneyAction.abituriyentCourseOpened ||
  JourneyAction.opened ||
  JourneyAction.admissionGuideOpened => CoreEventType.opened,
  JourneyAction.admissionQuizCompleted ||
  JourneyAction.essayPracticeCompleted ||
  JourneyAction.interviewPracticeCompleted ||
  JourneyAction.admissionLessonCompleted => CoreEventType.completed,
  JourneyAction.lessonCompleted ||
  JourneyAction.quizCompleted ||
  JourneyAction.gameCompleted ||
  JourneyAction.textAnalyzed ||
  JourneyAction.textTransliterated ||
  JourneyAction.teleprompterCompleted => CoreEventType.completed,
  _ => CoreEventType.saved,
};
String eventName(JourneyAction a) => switch (a) {
  JourneyAction.lessonStarted => 'lesson_started',
  JourneyAction.lessonCompleted => 'lesson_completed',
  JourneyAction.quizCompleted => 'quiz_completed',
  JourneyAction.breathingCompleted => 'breathing_exercise_completed',
  JourneyAction.pronunciationCompleted => 'pronunciation_exercise_completed',
  JourneyAction.textAnalyzed => 'text_analyzed',
  JourneyAction.textTransliterated => 'text_transliterated',
  JourneyAction.teleprompterCompleted => 'teleprompter_session_completed',
  JourneyAction.audioSaved => 'audio_recording_saved',
  JourneyAction.baselineSaved => 'baseline_audio_saved',
  JourneyAction.finalAudioSaved => 'final_audio_saved',
  JourneyAction.gameCompleted => 'game_completed',
  JourneyAction.practiceCompleted => 'practice_completed',
  JourneyAction.dailyQuizAnswered => 'daily_quiz_answered',
  JourneyAction.dailyProfileRevealed => 'daily_profile_revealed',
  JourneyAction.abituriyentCourseOpened => 'abituriyent_course_opened',
  JourneyAction.opened => 'opened',
  JourneyAction.admissionGuideOpened => 'admission_guide_opened',
  JourneyAction.admissionQuizCompleted => 'admission_quiz_completed',
  JourneyAction.essayDraftSaved => 'essay_draft_saved',
  JourneyAction.essayPracticeCompleted => 'essay_practice_completed',
  JourneyAction.interviewPracticeCompleted => 'interview_practice_completed',
  JourneyAction.admissionLessonCompleted => 'admission_lesson_completed',
};
String moduleFor(String id) => id.startsWith('admission:')
    ? 'admission'
    : id.startsWith('notiqlik')
    ? 'notiqlik'
    : id.startsWith('fake-news')
    ? 'fakeNews'
    : id == 'service-spelling'
    ? 'spelling'
    : id == 'service-script'
    ? 'transliteration'
    : id == 'teleprompter'
    ? 'teleprompter'
    : id == 'daily-v1'
    ? 'quiz'
    : 'learning';

/// Public catalog data must be supplied by a trusted, real course inventory.
/// The current application has no such inventory; its default list is empty.
class VerifiedCourseOffer {
  final ContentMetadata content;
  final String priceLabel, sourceVersion;
  final bool available;
  const VerifiedCourseOffer({
    required this.content,
    required this.priceLabel,
    required this.sourceVersion,
    required this.available,
  });
  bool get usable =>
      const {'course-applicant', 'course-media'}.contains(content.id) &&
      available &&
      !content.free &&
      content.kind == ActivityKind.course &&
      priceLabel.trim().isNotEmpty &&
      sourceVersion.trim().isNotEmpty;
}

abstract interface class CourseOfferSource {
  List<VerifiedCourseOffer> get verifiedOfflineSnapshot;
}
