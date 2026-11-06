import 'maqola/page.dart';
import 'reportaj/page.dart';
import '../core/journey/scope.dart';
import '../core/journey/ui.dart';
import 'lesson_one/page.dart';
import 'lesson_one/model.dart';

import 'package:flutter/material.dart';

import '../data/catalog.dart';
import '../domain/ecosystem.dart';
import '../core/models.dart';
import '../pages/courses.dart';
import '../ui/design.dart';
import 'learning.dart';
import 'cv_editor.dart';

Future<void> openRecommendedStep(
  BuildContext context,
  DemoState state,
  RecommendationDecision d,
) async {
  final items = state.recommendationCatalog.where(
    (c) => c.id == d.contentId && c.available,
  );
  if (items.isEmpty) {
    notice(context, 'Bu faoliyat hozir mavjud emas. Boshqa qadam tanlang.');
    return;
  }
  final content = items.first;
  Widget? page;
  switch (content.kind) {
    case ActivityKind.dailyTest:
      page = DailyTestPage(state: state);
    case ActivityKind.fakeNews:
      page = FakeNewsPage(
        state: state,
        initialScenarioId: content.id.startsWith('fake-news:')
            ? content.id.substring(10)
            : null,
      );
    case ActivityKind.cv:
      page = CvPage(state: state);
    case ActivityKind.lesson:
      if (content.id == firstJournalismLessonId) {
        page = FirstJournalismLessonPage(state: state);
      } else if (content.id.startsWith('maqola:')) {
        page = maqolaDestination(content.id, state);
      } else if (content.id.startsWith('reportaj:')) {
        page = reportajDestination(content.id, state);
      } else if (miniLessons.any((l) => l.id == content.id)) {
        page = MiniLessonPage(state: state, lessonId: content.id);
      }
    case ActivityKind.course:
      final found = courses.where((c) => c.id == content.id);
      if (found.isNotEmpty) {
        page = CoursePage(course: found.first, state: state);
      }
    default:
      break;
  }
  if (page == null) {
    notice(context, 'Tegishli sahifa mavjud emas.');
    return;
  }
  state.acceptStep(d);
  await Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => page!));
  state.refreshCore();
}

class TodayStep extends StatelessWidget {
  final DemoState state;
  const TodayStep({super.key, required this.state});
  @override
  Widget build(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<JourneyScope>() != null &&
          JourneyScope.of(context) == null
      ? const Card(
          child: Padding(
            padding: EdgeInsets.all(18),
            child: Text(
              'Bugungi qadam tayyorlanmoqda. Barcha vositalar ochiq.',
            ),
          ),
        )
      : JourneyScope.of(context) != null
      ? JourneyToday(state: state, controller: JourneyScope.of(context)!)
      : ListenableBuilder(
          listenable: state,
          builder: (context, _) {
            final d = state.todayStep;
            final contents = state.recommendationCatalog.where(
              (c) => c.id == d?.contentId && c.available,
            );
            final active =
                d != null &&
                contents.isNotEmpty &&
                state.core.preferences.enabled;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (active)
                  EditorialCard(
                    title: contents.first.title,
                    subtitle: d.reason,
                    label: 'BUGUNGI QADAM',
                    icon: Icons.auto_awesome_outlined,
                    color: Palette.blue,
                    onTap: () => openRecommendedStep(context, state, d),
                  )
                else
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'BUGUNGI QADAM',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Palette.blue,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            state.core.preferences.enabled
                                ? 'Hozircha yangi tavsiya yo‘q. Bepul bo‘limlarni o‘zingiz tanlashingiz mumkin.'
                                : 'Shaxsiylashtirish o‘chirilgan. Barcha bo‘limlar ochiq.',
                          ),
                        ],
                      ),
                    ),
                  ),
                Wrap(
                  spacing: 8,
                  children: [
                    if (active)
                      TextButton(
                        onPressed: () => state.dismissStep(),
                        child: const Text('O‘tkazib yuborish'),
                      ),
                    TextButton.icon(
                      icon: const Icon(Icons.tune, size: 18),
                      label: const Text('Tavsiyalar va lokal tarix'),
                      onPressed: () =>
                          openPage(context, CoreHistoryPage(state: state)),
                    ),
                  ],
                ),
                TextButton(
                  onPressed: () =>
                      openPage(context, ProgressPage(state: state)),
                  child: Text(
                    'Rivojlanish: ${state.completed.length} dars • ${state.attempts.length} test/mashq',
                  ),
                ),
              ],
            );
          },
        );
}

class CoreHistoryPage extends StatelessWidget {
  final DemoState state;
  const CoreHistoryPage({super.key, required this.state});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: state,
    builder: (context, _) {
      final m = state.core.metrics(DateTime.now());
      final labels = {
        'activeDays': 'Faol kunlar',
        'streak': 'Ketma-ket tashrif kunlari',
        'activeDaysLast7': 'Oxirgi 7 kundagi faol kunlar',
        'started': 'Boshlangan faoliyatlar',
        'completed': 'Yakunlangan faoliyatlar',
        'accepted': 'Ochilgan tavsiyalar',
        'dismissed': 'O‘tkazilgan tavsiyalar',
        'freeLessonOpens': 'Bepul darsga o‘tish',
        'courseOpens': 'Kurs sahifasi ochilishi',
        'voluntaryCourseInterest': 'Kursga ixtiyoriy qiziqish',
        'recommendations': 'Yaratilgan tavsiyalar',
      };
      return PageFrame(
        title: 'Tavsiyalar va lokal tarix',
        children: [
          const Text(
            'Bu qurilmadagi 90 kunlik mahalliy ko‘rsatkichlar. Oldingi dars/test natijalari ham hisobga olinadi. Umumiy auditoriya statistikasi yoki xaridlar soni emas. Seriya uzilgani uchun jazo yo‘q.',
          ),
          SwitchListTile(
            title: const Text('Lokal shaxsiylashtirish'),
            subtitle: const Text('Imlo va o‘girish matnlari yozilmaydi.'),
            value: state.core.preferences.enabled,
            onChanged: state.readOnly ? null : state.setCoreEnabled,
          ),
          for (final e in labels.entries)
            ListTile(
              dense: true,
              title: Text(e.value),
              trailing: Text('${m[e.key]}'),
            ),
          Text(
            '7 kun ichida qayta tashrif: ${m['returnedWithin7Days'] == true ? 'kuzatildi' : 'hali kuzatilmadi'}. Bu oxirgi 7 kunda kamida 2 faol kun bo‘lishi; auditoriya retention foizi emas.',
          ),
          const Section('Tavsiya tarixi'),
          if (state.core.decisions.isEmpty) const Text('Tavsiya tarixi bo‘sh.'),
          for (final d in state.core.decisions.values.toList().reversed.take(
            30,
          ))
            Card(
              child: ListTile(
                title: Text(
                  state.recommendationCatalog
                          .where((c) => c.id == d.contentId)
                          .firstOrNull
                          ?.title ??
                      'Oldingi katalog materiali',
                ),
                subtitle: Text(
                  '${d.day}\n${d.reason}\n${state.core.feedback.values.where((f) => f.decisionId == d.id).map((f) => switch (f.kind) {
                    FeedbackKind.accepted => 'Ochilgan',
                    FeedbackKind.dismissed => 'O‘tkazilgan',
                    FeedbackKind.completed => 'Yakunlangan',
                  }).join(' • ')}',
                ),
              ),
            ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            icon: const Icon(Icons.delete_outline),
            label: const Text('Shaxsiylashtirish tarixini tozalash'),
            onPressed: state.readOnly
                ? null
                : () async {
                    final yes = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Tavsiya tarixini tozalaysizmi?'),
                        content: const Text(
                          'CV, LEGO va dars natijalari saqlanadi. Faqat lokal tavsiya kuzatuvlari tozalanadi.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: const Text('Bekor qilish'),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            child: const Text('Tozalash'),
                          ),
                        ],
                      ),
                    );
                    if (yes == true) {
                      try {
                        await state.clearPersonalization();
                        if (context.mounted) {
                          notice(
                            context,
                            'Shaxsiylashtirish tarixi tozalandi.',
                          );
                        }
                      } catch (_) {
                        if (context.mounted) {
                          notice(
                            context,
                            'Tozalash diskka yozilmadi. Qayta urinib ko‘ring.',
                          );
                        }
                      }
                    }
                  },
          ),
        ],
      );
    },
  );
}
