import '../domain/ecosystem.dart';
import 'models.dart';

/// Reviewed IDs refer to existing screens. No new lesson, game or paid syllabus.
List<ContentMetadata> coreCatalog({bool cvIncomplete = true}) => [
  const ContentMetadata(
    id: 'daily-v1',
    title: '5 savolli kunlik test',
    kind: ActivityKind.dailyTest,
    minutes: 3,
  ),
  const ContentMetadata(
    id: 'source-v1',
    title: 'Fake News: mavjud demo vaziyat',
    kind: ActivityKind.fakeNews,
    topics: {'source'},
    minutes: 2,
  ),
  for (final l in miniLessons)
    ContentMetadata(
      id: l.id,
      title: l.title,
      kind: ActivityKind.lesson,
      topics: {l.topicId},
      minutes: 2,
    ),
  ContentMetadata(
    id: 'cv-profile',
    title: 'CV bo‘limlarini davom ettiring',
    kind: ActivityKind.cv,
    minutes: 5,
    available: cvIncomplete,
  ),
  const ContentMetadata(
    id: 'course-journalism',
    title: 'Jurnalistika — ilk qadam',
    kind: ActivityKind.course,
    topics: {'facts', 'source', 'lead', 'ethics', 'spelling'},
    minutes: 5,
  ),
  // Fact vs opinion is a basic prerequisite for an argued essay; not a claim
  // that the applicant course is a dedicated fact-checking course.
  const ContentMetadata(
    id: 'course-applicant',
    title: 'Abituriyent jurnalist',
    kind: ActivityKind.course,
    topics: {'facts'},
    minutes: 5,
    free: false,
    prerequisiteLessonIds: {'lesson-facts'},
  ),
  // No reviewed free camera/speaking prerequisite currently exists. Kept
  // discoverable in catalog but ineligible for automatic paid recommendation.
  const ContentMetadata(
    id: 'course-media',
    title: 'Ilk qadam media',
    kind: ActivityKind.course,
    topics: {'speaking', 'camera'},
    minutes: 5,
    free: false,
  ),
  const ContentMetadata(
    id: 'media-source',
    title: 'Manbani tekshirish: 5 muhim savol',
    kind: ActivityKind.media,
    topics: {'source'},
    minutes: 5,
  ),
  const ContentMetadata(
    id: 'media-report',
    title: 'Reportaj tayyorlash uchun qo‘llanma',
    kind: ActivityKind.media,
    topics: {'reporting'},
    minutes: 5,
  ),
  const ContentMetadata(
    id: 'media-ethics',
    title: 'Media etikasi va mas’uliyat',
    kind: ActivityKind.media,
    topics: {'ethics'},
    minutes: 5,
  ),
  const ContentMetadata(
    id: 'service-spelling',
    title: 'Tahlilchi',
    kind: ActivityKind.spelling,
  ),
  const ContentMetadata(
    id: 'service-script',
    title: 'O‘girish',
    kind: ActivityKind.transliteration,
  ),
  const ContentMetadata(
    id: 'service-lego',
    title: 'LEGO',
    kind: ActivityKind.lego,
  ),
];
