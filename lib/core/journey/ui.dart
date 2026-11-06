import '../../features/maqola/page.dart';
import '../../features/reportaj/page.dart';
import '../../features/admission/page.dart';
import '../../pages/courses.dart';

import 'package:flutter/material.dart';

import '../../data/catalog.dart';
import '../../domain/ecosystem.dart';
import '../../ui/design.dart';
import '../../features/notiqlik/session.dart';
import '../../features/teleprompter/page.dart';
import '../../features/lesson_one/model.dart';
import '../../features/lesson_one/page.dart';
import '../../features/learning.dart';
import '../../pages/tools.dart';
import 'controller.dart';

Future<void> journeyAction(
  BuildContext context,
  Future<void> Function() action,
) async {
  try {
    await action();
  } catch (_) {
    if (context.mounted) {
      notice(
        context,
        'Lokal yadroga yozish bajarilmadi. Asl natija saqlangan; qayta urinib ko‘ring.',
      );
    }
  }
}

class JourneyCoordinator {
  static Widget? route(String id, DemoState state) {
    if (id.startsWith('maqola:')) return maqolaDestination(id, state);
    if (id.startsWith('reportaj:')) return reportajDestination(id, state);
    if (id.startsWith('admission:')) {
      return AdmissionHost(
        initial: id.startsWith('admission:person:')
            ? 'tracks'
            : id.substring(10),
      );
    }
    if (id == 'daily-v1') return DailyTestPage(state: state);
    if (id == firstJournalismLessonId) {
      return FirstJournalismLessonPage(state: state);
    }
    if (miniLessons.any((l) => l.id == id)) {
      return MiniLessonPage(state: state, lessonId: id);
    }
    if (id.startsWith('fake-news:')) {
      return FakeNewsPage(state: state, initialScenarioId: id.substring(10));
    }
    if (id == 'service-spelling') return const AnalysisPage();
    if (id == 'service-script') return const TranslationPage();
    if (id == 'teleprompter') return const TeleprompterPage();
    if (courses.any((course) => course.id == id)) {
      return CoursePage(
        course: courses.firstWhere((course) => course.id == id),
        state: state,
      );
    }
    if (id == 'notiqlik' || RegExp(r'^notiqlik:[1-5]$').hasMatch(id)) {
      return NotiqlikHost(
        state: state,
        initialLesson: id.contains(':') ? int.parse(id.split(':').last) : null,
      );
    }
    return null;
  }

  static Future<void> open(
    BuildContext context,
    JourneyController c,
    DemoState state,
  ) async {
    final d = c.current;
    if (d == null ||
        !c.catalog.any((x) => x.id == d.contentId && x.available) ||
        JourneyCoordinator.route(d.contentId, state) == null) {
      notice(context, 'Bu material hozir mavjud emas. Boshqa qadam tanlang.');
      return;
    }
    final page = route(d.contentId, state)!;
    await c.accept();
    if (!context.mounted) return;
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => page));
    await c.refresh();
  }
}

class JourneyToday extends StatelessWidget {
  final DemoState state;
  final JourneyController controller;
  const JourneyToday({
    super.key,
    required this.state,
    required this.controller,
  });
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final c = controller, d = c.current;
      final next = c.done ? c.candidates.firstOrNull : null;
      final content = c.catalog
          .where((x) => x.id == d?.contentId && x.available)
          .firstOrNull;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (c.error != null)
            Text(c.error!, style: const TextStyle(color: Palette.red)),
          if (content != null && c.visible)
            EditorialCard(
              title: c.done ? 'Bugungi qadam bajarildi' : content.title,
              subtitle: c.done
                  ? (next == null
                        ? 'Natijangiz shu qurilmada saqlandi. Boshqa mashq ixtiyoriy.'
                        : 'Natijangiz saqlandi. Ixtiyoriy keyingi qadam: ${next.content.title}. ${next.reason}')
                  : d!.reason,
              label: 'BUGUNGI QADAM',
              icon: c.done
                  ? Icons.check_circle_outline
                  : Icons.auto_awesome_outlined,
              color: Palette.blue,
              onTap: () => journeyAction(context, () async {
                if (c.done && next != null) await c.choose(next.content.id);
                if (context.mounted) {
                  await JourneyCoordinator.open(context, c, state);
                }
              }),
            )
          else
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Text(
                  c.memory.preferences.enabled
                      ? 'Hozircha mos yangi qadam yo‘q. Barcha vositalar ochiq.'
                      : 'Tavsiyalar o‘chirilgan. Barcha vositalar ochiq.',
                ),
              ),
            ),
          Wrap(
            spacing: 8,
            children: [
              if (content != null && !c.done) ...[
                TextButton(
                  onPressed: () => journeyAction(context, () => c.dismiss()),
                  child: const Text('O‘tkazib yuborish'),
                ),
                TextButton(
                  onPressed: () =>
                      journeyAction(context, () => c.dismiss(hide: true)),
                  child: const Text('Yashirish'),
                ),
              ],
              TextButton(
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  showDragHandle: true,
                  builder: (ctx) => ListView(
                    shrinkWrap: true,
                    children: [
                      for (final candidate in c.candidates.take(8))
                        ListTile(
                          title: Text(candidate.content.title),
                          subtitle: Text(candidate.reason),
                          onTap: () async {
                            await journeyAction(
                              context,
                              () => c.choose(candidate.content.id),
                            );
                            if (ctx.mounted) Navigator.pop(ctx);
                          },
                        ),
                    ],
                  ),
                ),
                child: const Text('Boshqa qadam tanlash'),
              ),
              TextButton.icon(
                icon: const Icon(Icons.tune, size: 18),
                onPressed: () =>
                    openPage(context, JourneyHistory(controller: c)),
                label: const Text('Tavsiyalar va lokal tarix'),
              ),
            ],
          ),
        ],
      );
    },
  );
}

String activityLabel(String? action) =>
    const {
      'lesson_started': 'Dars boshlandi',
      'lesson_completed': 'Dars yakunlandi',
      'quiz_completed': 'Test yakunlandi',
      'breathing_exercise_completed': 'Nafas mashqi bajarildi',
      'pronunciation_exercise_completed': 'Talaffuz mashqi bajarildi',
      'practice_completed': 'Mashq bajarildi',
      'text_analyzed': 'Matn imlosi tekshirildi',
      'text_transliterated': 'Yozuv o‘girildi',
      'teleprompter_session_completed': 'Suflyorda mashq qilindi',
      'audio_recording_saved': 'Audio qurilmada saqlandi',
      'baseline_audio_saved': 'Birinchi audio saqlandi',
      'final_audio_saved': 'Yakuniy audio saqlandi',
      'game_completed': 'Fake News raundi yakunlandi',
      'module_progress_restored': 'Saqlangan mashq tiklandi',
      'admission_guide_opened': 'Qabul qo‘llanmasi ochildi',
      'admission_quiz_completed': 'Esse testi yakunlandi',
      'essay_draft_saved': 'Qoralama qurilmada saqlandi',
      'essay_practice_completed': 'Esse amaliyoti yakunlandi',
      'interview_practice_completed': 'Suhbat mashqi yakunlandi',
      'admission_lesson_completed': 'Abituriyent darsi yakunlandi',
      'daily_quiz_answered': 'Kunlik savolga javob berildi',
      'daily_profile_revealed': 'Jurnalist haqida ma’lumot ochildi',
      'abituriyent_course_opened': 'Abituriyent kursiga o‘tildi',
      'opened': 'Bo‘lim ochildi',
    }[action] ??
    'Mahalliy faoliyat';

class JourneyHistory extends StatelessWidget {
  final JourneyController controller;
  const JourneyHistory({super.key, required this.controller});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final c = controller;
      return PageFrame(
        title: 'Tavsiyalar va lokal tarix',
        showDemo: false,
        children: [
          const Text(
            'Qoidaviy lokal tavsiyalar. Shaxsiy matn, audio va CV ma’lumotlari yig‘ilmaydi. Login va internet talab qilinmaydi.',
          ),
          SwitchListTile(
            title: const Text('Lokal tavsiyalar'),
            value: c.memory.preferences.enabled,
            onChanged: c.readOnly
                ? null
                : (v) => journeyAction(context, () => c.configure(enabled: v)),
          ),
          if (c.offers.any((o) => o.usable))
            SwitchListTile(
              title: const Text('Ixtiyoriy chuqur kurs takliflari'),
              value: c.allowPaid,
              onChanged: (v) =>
                  journeyAction(context, () => c.configure(paid: v)),
            ),
          const Section('Mening qiziqishlarim'),
          Wrap(
            spacing: 8,
            children: [
              for (final item in const {
                'speaking': 'Notiqlik',
                'spelling': 'Imlo',
                'source': 'Manbalar',
                'facts': 'Faktlar',
                'lead': 'Matn yozish',
                'ethics': 'Etika',
              }.entries)
                FilterChip(
                  label: Text(item.value),
                  selected: c.interests.contains(item.key),
                  onSelected: c.readOnly
                      ? null
                      : (v) => journeyAction(
                          context,
                          () => c.configure(interest: item.key, selected: v),
                        ),
                ),
            ],
          ),
          const Section('Hozirgi vaqtim'),
          Wrap(
            spacing: 8,
            children: [
              for (final minutes in [5, 10, 20])
                ChoiceChip(
                  label: Text('$minutes daqiqa'),
                  selected: c.memory.preferences.maxMinutes == minutes,
                  onSelected: c.readOnly
                      ? null
                      : (_) => journeyAction(
                          context,
                          () => c.configure(minutes: minutes),
                        ),
                ),
            ],
          ),
          const Section('Modullar bilan bog‘lanish'),
          for (final item in const {
            'notiqlik': 'Notiqlik',
            'spelling': 'Tahlilchi',
            'transliteration': 'O‘girish',
            'teleprompter': 'Suflyor va audio',
            'quiz': 'Test',
            'learning': 'Darslar',
            'admission': 'Esse va suhbat',
            'fakeNews': 'Fake News',
          }.entries)
            SwitchListTile(
              title: Text(item.value),
              value: c.links[item.key] != false,
              onChanged: c.readOnly
                  ? null
                  : (v) => journeyAction(
                      context,
                      () => c.configure(link: item.key, linked: v),
                    ),
            ),
          Text(
            '${c.completed.length} ta yakunlangan dars dalili. Bu CV reytingi yoki mahorat bahosi emas.',
          ),
          const Section('Haqiqiy hodisalar'),
          for (final e in c.memory.events.values.toList().reversed.take(30))
            ListTile(
              dense: true,
              title: Text(activityLabel(e.action)),
              subtitle: Text(
                '${e.day} • ${c.catalog.where((x) => x.id == e.contentId).firstOrNull?.title ?? 'Oldingi faoliyat'}',
              ),
            ),
          const Section('Tavsiya sabablari'),
          for (final d in c.memory.decisions.values.toList().reversed.take(15))
            ListTile(
              title: Text(
                c.catalog
                        .where((x) => x.id == d.contentId)
                        .firstOrNull
                        ?.title ??
                    'Oldingi material',
              ),
              subtitle: Text('${d.day}\n${d.reason}'),
            ),
          OutlinedButton.icon(
            icon: const Icon(Icons.delete_outline),
            label: const Text('Tavsiya tarixini tozalash'),
            onPressed: c.readOnly
                ? null
                : () async {
                    final yes = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Tavsiya tarixi tozalansinmi?'),
                        content: const Text(
                          'Faqat tavsiya tarixi o‘chiriladi. Haqiqiy dars natijalari, Notiqlik va audiolar saqlanadi.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: const Text('Bekor qilish'),
                          ),
                          FilledButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            child: const Text('Tozalash'),
                          ),
                        ],
                      ),
                    );
                    if (yes == true && context.mounted) {
                      await journeyAction(context, c.clearHistory);
                    }
                  },
          ),
        ],
      );
    },
  );
}
