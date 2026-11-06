import '../features/maqola/page.dart';
import '../features/maqola/model.dart';
import '../features/reportaj/page.dart';
import '../features/reportaj/registry.dart';
import '../features/admission/page.dart';
import '../features/notiqlik/session.dart';
import '../features/lesson_one/page.dart';
import '../features/lesson_one/model.dart';
import '../data/lesson_content.dart';
import '../core/activity_boundary.dart';

import 'package:flutter/material.dart';

import '../data/catalog.dart';
import '../ui/design.dart';
import '../features/learning.dart';
import '../domain/ecosystem.dart';

class CoursesPage extends StatelessWidget {
  final DemoState state;
  const CoursesPage({super.key, required this.state});
  @override
  Widget build(BuildContext context) => Content(
    children: [
      TextButton(
        onPressed: () => openPage(
          context,
          MiniLessonPage(state: state, lessonId: 'lesson-source'),
        ),
        child: const Text('Testga mos bepul mini-darslar'),
      ),
      Text('Kurslar', style: Theme.of(context).textTheme.headlineMedium),
      const Text('O‘rgan. Amalda qo‘lla. O‘z yo‘lingni boshla.'),
      const SizedBox(height: 24),
      for (final course in courses)
        EditorialCard(
          title: course.title,
          subtitle: course.description,
          label: course.id == 'course-applicant'
              ? 'Bepul tanishtiruv • Esse va Suhbat'
              : course.free
              ? 'Bepul • boshlang‘ich'
              : 'Pullik • demo ko‘rish',
          icon: course.icon,
          color: course.color,
          onTap: () =>
              openPage(context, CoursePage(course: course, state: state)),
        ),
    ],
  );
}

class CoursePage extends StatelessWidget {
  final Course course;
  final DemoState state;
  const CoursePage({super.key, required this.course, required this.state});
  @override
  Widget build(BuildContext context) => CoreActivity(
    state: state,
    contentId: course.id,
    child: _buildContent(context),
  );
  Widget _buildContent(BuildContext context) => DefaultTabController(
    length: 3,
    child: Scaffold(
      appBar: AppBar(
        title: Text(course.title),
        bottom: const TabBar(
          isScrollable: true,
          tabs: [
            Tab(text: 'Darslar'),
            Tab(text: 'Ma’lumot'),
            Tab(text: 'Sizning natijangiz'),
          ],
        ),
      ),
      body: TabBarView(
        children: [
          Content(
            children: [
              if (course.id == 'course-journalism')
                ListenableBuilder(
                  listenable: state,
                  builder: (context, _) => EditorialCard(
                    title: '1-dars. Jurnalistika nima?',
                    subtitle:
                        'Jahongir Boltaboyev • video, 9 bob va dalil o‘yini',
                    label: state.completed.contains(firstJournalismLessonId)
                        ? 'Bepul • yakunlangan'
                        : 'Bepul • hozir boshlang',
                    icon: Icons.play_lesson_outlined,
                    color: Palette.blue,
                    onTap: () => openPage(
                      context,
                      FirstJournalismLessonPage(state: state),
                    ),
                  ),
                ),
              for (final module in course.modules)
                EditorialCard(
                  title: module,
                  subtitle: course.id == 'course-applicant'
                      ? '3 ta interaktiv dars • lokal mashqlar'
                      : module == 'Jurnalistik darslar'
                      ? '1 ta asosiy dars + 3 ta namunaviy mashg‘ulot'
                      : module == 'Notiqlik'
                      ? '5 ta interaktiv dars • lokal mashqlar'
                      : module == 'Reportyorlik'
                      ? '9 ta mualliflik maqolasi • Reportaj'
                      : module == 'Maqola yozish'
                      ? '8 ta dars • video, maqola va Lid mashqi'
                      : '3 ta namunaviy dars • 20 daqiqa',
                  label: 'Birinchi dars bepul',
                  icon: course.icon,
                  color: course.color,
                  onTap: () => openPage(
                    context,
                    course.id == 'course-applicant' &&
                            (module == 'Esse' || module == 'Suhbat')
                        ? AdmissionHost(
                            initial: module == 'Esse'
                                ? 'essay-track'
                                : 'interview-track',
                          )
                        : module == 'Notiqlik'
                        ? NotiqlikHost(state: state)
                        : ModulePage(title: module, state: state),
                  ),
                ),
            ],
          ),
          Content(
            children: [
              Text(
                course.description,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              Text(
                course.id == 'course-applicant'
                    ? 'Esse va Suhbat: oltita interaktiv dars va 40 savolli trenajyor. Avvalgi darslar va progress saqlangan. To‘lov tizimi ulanmagan.'
                    : course.id == 'course-journalism'
                    ? 'Birinchi dars video havolasi, o‘quv matni va offline o‘yin bilan ochiq. Qolgan mashg‘ulotlar namunaviy; haqiqiy xarid ulanmagan.'
                    : 'Bu demo kurs katalogi. Darslar va narxlar namunaviy. Haqiqiy xarid va video darslar keyingi bosqichda ulanadi.',
              ),
              if (!course.free) ...[
                TextButton.icon(
                  icon: const Icon(Icons.bookmark_add_outlined),
                  label: const Text('Kursga qiziqish bildirish'),
                  onPressed: () {
                    state.courseInterest(course.id);
                    notice(
                      context,
                      'Qiziqish faqat shu qurilmada saqlandi. Xarid bajarilmadi.',
                    );
                  },
                ),
                const SizedBox(height: 20),
                PrimaryButton(
                  'Pullik kurs haqida',
                  onPressed: () => notice(
                    context,
                    'Lokal demo tavsif. Haqiqiy xarid uchun internet va to‘lov tizimi kerak; hozir ulanmagan.',
                  ),
                ),
              ],
            ],
          ),
          ListenableBuilder(
            listenable: state,
            builder: (context, _) => Content(
              children: [
                Text(
                  '${state.completed.where((e) => (course.id == 'course-journalism' && (e == firstJournalismLessonId || reportajLesson(e) != null || maqolaLesson(e) != null)) || course.modules.any((m) => e.startsWith('lesson-v2:$m:')) || miniLessons.any((l) => l.id == e && l.courseId == course.id)).length} ta dars yakunlandi',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Lokal demo natijalar shu qurilmada saqlanadi. Server tasdig‘i yo‘q.',
                ),
                TextButton(
                  onPressed: () =>
                      openPage(context, ProgressPage(state: state)),
                  child: const Text('Barcha o‘quv natijalari'),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class ModulePage extends StatelessWidget {
  final String title;
  final DemoState state;
  const ModulePage({super.key, required this.title, required this.state});
  @override
  Widget build(BuildContext context) => title == 'Notiqlik'
      ? NotiqlikHost(state: state)
      : title == 'Reportyorlik'
      ? ReportajCoursePage(
          state: state,
          legacyLessonBuilder: (lesson) =>
              LessonPage(title: lesson, module: title, state: state),
        )
      : title == 'Maqola yozish'
      ? MaqolaCoursePage(
          state: state,
          legacyLessonBuilder: (lesson) =>
              LessonPage(title: lesson, module: title, state: state),
        )
      : PageFrame(
          title: title,
          children: [
            if (title == 'Jurnalistik darslar')
              EditorialCard(
                title: '1-dars. Jurnalistika nima?',
                subtitle: 'Jahongir Boltaboyev • video, matn va o‘yin',
                label: 'Bepul',
                icon: Icons.play_lesson_outlined,
                onTap: () =>
                    openPage(context, FirstJournalismLessonPage(state: state)),
              ),
            for (final lesson in [
              'Asosiy tushunchalar',
              'Amaliy misol',
              'Mustaqil mashq',
            ])
              ListenableBuilder(
                listenable: state,
                builder: (context, _) => Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(16),
                    leading: Icon(
                      state.completed.contains(moduleLessonId(title, lesson))
                          ? Icons.check_circle
                          : Icons.play_circle_outline,
                      color: Palette.blue,
                    ),
                    title: Text(lesson),
                    subtitle: const Text('Bepul demo • 7 daqiqa'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => openPage(
                      context,
                      LessonPage(title: lesson, module: title, state: state),
                    ),
                  ),
                ),
              ),
          ],
        );
}

class LessonPage extends StatelessWidget {
  final String title, module;
  final DemoState state;
  const LessonPage({
    super.key,
    required this.title,
    required this.module,
    required this.state,
  });
  @override
  Widget build(BuildContext context) => CoreActivity(
    state: state,
    contentId: moduleLessonId(module, title),
    child: _buildContent(context),
  );
  Widget _buildContent(BuildContext context) => PageFrame(
    title: title,
    children: [
      EditorialCard(
        title: module,
        subtitle: 'Namunaviy o‘quv materiali',
        icon: Icons.school_outlined,
        onTap: () => notice(context, 'Bu matnli demo dars.'),
      ),
      Section(moduleContent[module]!.title),
      Text(
        title == 'Asosiy tushunchalar'
            ? moduleContent[module]!.concept
            : title == 'Amaliy misol'
            ? moduleContent[module]!.example
            : moduleContent[module]!.exercise,
      ),
      const Section('O‘z-o‘zini tekshirish'),
      Text(
        title == 'Mustaqil mashq'
            ? 'Javobingizdagi fakt, manba va shaxsiy bahoni alohida belgilang. Bu mustaqil mashq avtomatik baholanmaydi.'
            : 'O‘rgangan fikrni o‘z so‘zingiz bilan tushuntiring. Keyingi darsda shu mavzuni boshqa misol bilan mustahkamlang.',
      ),
      const SizedBox(height: 24),
      ListenableBuilder(
        listenable: state,
        builder: (context, _) => PrimaryButton(
          state.completed.contains(moduleLessonId(module, title))
              ? 'Yakunlangan'
              : 'Darsni yakunlash',
          onPressed: state.completed.contains(moduleLessonId(module, title))
              ? null
              : () {
                  state.complete(moduleLessonId(module, title));
                  notice(context, 'Demo natijangiz yangilandi.');
                },
        ),
      ),
    ],
  );
}
