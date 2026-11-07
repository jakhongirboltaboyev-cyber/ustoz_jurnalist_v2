import '../features/maqola/model.dart';
import '../features/reportaj/registry.dart';
import '../features/lesson_one/model.dart';
import '../data/lesson_content.dart';
import '../features/fake_news/scenarios.dart';
import '../domain/ecosystem.dart';
import 'models.dart';

/// Reviewed IDs refer to implemented screens; authored first lesson included.
List<ContentMetadata> coreCatalog({bool cvIncomplete = true}) => [
  for (final lesson in maqolaLessons)
    ContentMetadata(
      id: lesson.id,
      title: 'Maqola: ${lesson.title}',
      kind: ActivityKind.lesson,
      topics: {'article-writing'},
      minutes: 4,
      demo: false,
    ),
  for (final lesson in reportajLessons)
    ContentMetadata(
      id: lesson.id,
      title: 'Reportaj: ${lesson.title}',
      kind: ActivityKind.lesson,
      topics: {'reporting'},
      minutes: lesson.outline ? 1 : 4,
      demo: false,
    ),
  const ContentMetadata(
    id: firstJournalismLessonId,
    title: '1-dars. Jurnalistika nima?',
    kind: ActivityKind.lesson,
    topics: {'facts', 'source', 'ethics', 'lead'},
    minutes: 20,
  ),
  const ContentMetadata(
    id: firstJournalismGameId,
    title: 'Dalil izidan — 1-dars mashqi',
    kind: ActivityKind.lesson,
    topics: {'facts', 'source', 'ethics', 'lead'},
    minutes: 5,
    available: false,
  ),
  const ContentMetadata(
    id: 'daily-v1',
    title: '5 savolli kunlik test',
    kind: ActivityKind.dailyTest,
    minutes: 3,
  ),
  const ContentMetadata(
    id: 'source-v1',
    title: 'Fake News: avvalgi mashq',
    available: false,
    kind: ActivityKind.fakeNews,
    topics: {'source'},
    minutes: 2,
  ),
  for (final scenario in ScenarioRepository.scenarios)
    ContentMetadata(
      id: 'fake-news:${scenario.id}',
      title: 'Fake News: ${scenario.topic}',
      kind: ActivityKind.fakeNews,
      topics: {'source'},
      minutes: 3,
    ),
  for (final entry in moduleContent.entries)
    for (final lesson in [
      'Asosiy tushunchalar',
      'Amaliy misol',
      'Mustaqil mashq',
    ])
      ContentMetadata(
        id: moduleLessonId(entry.key, lesson),
        title: '${entry.key} — $lesson',
        kind: ActivityKind.lesson,
        topics: {entry.value.topic},
        minutes: 7,
        available: false,
      ),
  for (final l in miniLessons)
    ContentMetadata(
      id: l.id,
      title: l.title,
      kind: ActivityKind.lesson,
      topics: {l.topicId},
      minutes: 2,
    ),
  // Legacy demo lesson bodies all teach fact/opinion regardless module label.
  // Track their actual content but do not recommend duplicate demo bodies.
  for (final module in [
    'Jurnalistik darslar',
    'Notiqlik',
    'Reportyorlik',
    'Maqola yozish',
    'Intervyu',
    'Esse',
    'Suhbat',
    'Ishonchli gapirish',
    'Kamera bilan ishlash',
  ])
    for (final lesson in [
      'Asosiy tushunchalar',
      'Amaliy misol',
      'Mustaqil mashq',
    ])
      ContentMetadata(
        id: '$module:$lesson',
        title: '$module — $lesson',
        kind: ActivityKind.lesson,
        topics: {'facts'},
        minutes: 7,
        available: false,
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
