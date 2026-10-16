import '../core/activity_boundary.dart';

import 'package:flutter/material.dart';

import '../data/catalog.dart';
import '../domain/ecosystem.dart';
import '../pages/courses.dart';
import '../ui/design.dart';

class DailyTestPage extends StatefulWidget {
  final DemoState state;
  final bool practice;
  const DailyTestPage({super.key, required this.state, this.practice = false});
  @override
  State<DailyTestPage> createState() => _DailyTestPageState();
}

class _DailyTestPageState extends State<DailyTestPage> {
  final List<int> answers = List.filled(5, -1);
  int index = 0;
  bool submitted = false;
  @override
  Widget build(BuildContext context) => CoreActivity(
    state: widget.state,
    contentId: 'daily-v1',
    child: _buildContent(context),
  );
  Widget _buildContent(BuildContext context) {
    final q = dailyQuestions[index];
    return PageFrame(
      title: widget.practice ? 'Qayta sinov' : 'Kunlik test',
      children: [
        const Text(
          'YANA BIR QADAM',
          style: TextStyle(
            color: Palette.blue,
            fontWeight: FontWeight.w800,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          '5 ta tekshirilgan demo savol. Hozir bitta demo to‘plam bor; keyingi kunlar uchun yangi savollar hali qo‘shilmagan.',
        ),
        const SizedBox(height: 20),
        LinearProgressIndicator(value: (index + 1) / 5),
        const SizedBox(height: 16),
        Text(
          '${index + 1}/5 • ${demoTopics.firstWhere((x) => x.id == q.topicId).title}',
        ),
        const SizedBox(height: 16),
        Text(q.text, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 20),
        for (final option in q.options.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: OutlinedButton(
              onPressed: () => setState(() => answers[index] = option.$1),
              style: OutlinedButton.styleFrom(
                backgroundColor: answers[index] == option.$1
                    ? const Color(0xffDDEBFF)
                    : Colors.white,
                padding: const EdgeInsets.all(18),
              ),
              child: Row(
                children: [
                  Icon(
                    answers[index] == option.$1
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Text(option.$2)),
                ],
              ),
            ),
          ),
        const SizedBox(height: 20),
        PrimaryButton(
          index == 4 ? 'Natijani ko‘rish' : 'Keyingi savol',
          onPressed: answers[index] < 0 || submitted
              ? null
              : () {
                  if (index < 4) {
                    setState(() => index++);
                  } else {
                    setState(() => submitted = true);
                    final attempt = widget.state.finishTest(
                      answers,
                      kind: widget.practice ? 'practice' : 'daily',
                    );
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => TestResultPage(
                          state: widget.state,
                          attempt: attempt,
                        ),
                      ),
                    );
                  }
                },
        ),
        if (index > 0)
          TextButton(
            onPressed: () => setState(() => index--),
            child: const Text('Oldingi savol'),
          ),
      ],
    );
  }
}

class TestResultPage extends StatelessWidget {
  final DemoState state;
  final TestAttempt attempt;
  const TestResultPage({super.key, required this.state, required this.attempt});
  @override
  Widget build(BuildContext context) => PageFrame(
    title: 'Test natijasi',
    children: [
      Text(
        '${attempt.correct} / 5',
        style: Theme.of(context).textTheme.headlineMedium,
      ),
      Text(
        attempt.primary
            ? 'Bugungi asosiy lokal demo natija saqlandi.'
            : 'Mashq natijasi saqlandi. Takroriy reyting balli berilmaydi.',
      ),
      const Text(
        'Ommaviy ball hisoblanmadi: formula va server tasdig‘i kutilmoqda.',
      ),
      const Section('Javoblar va tavsiya'),
      for (final q in dailyQuestions.indexed)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(q.$2.text, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                Text(
                  attempt.answers[q.$1] == q.$2.correct
                      ? '✓ To‘g‘ri'
                      : 'Qayta o‘rganing: ${q.$2.options[q.$2.correct]}',
                  style: TextStyle(
                    color: attempt.answers[q.$1] == q.$2.correct
                        ? Palette.green
                        : Palette.red,
                  ),
                ),
                Text(q.$2.explanation),
                if (attempt.answers[q.$1] != q.$2.correct)
                  TextButton(
                    onPressed: () => openPage(
                      context,
                      MiniLessonPage(state: state, lessonId: q.$2.lessonId),
                    ),
                    child: const Text('Mos bepul darsni ochish'),
                  ),
              ],
            ),
          ),
        ),
      const SizedBox(height: 20),
      PrimaryButton(
        'Qayta mashq qilish',
        onPressed: () =>
            openPage(context, DailyTestPage(state: state, practice: true)),
      ),
      TextButton(
        onPressed: () => openPage(context, ProgressPage(state: state)),
        child: const Text('Rivojlanish tarixini ko‘rish'),
      ),
    ],
  );
}

class MiniLessonPage extends StatelessWidget {
  final DemoState state;
  final String lessonId;
  const MiniLessonPage({
    super.key,
    required this.state,
    required this.lessonId,
  });
  @override
  Widget build(BuildContext context) => CoreActivity(
    state: state,
    contentId: lessonId,
    child: _buildContent(context),
  );
  Widget _buildContent(BuildContext context) {
    final lesson = miniLessons.firstWhere((x) => x.id == lessonId);
    return PageFrame(
      title: lesson.title,
      children: [
        const Text('Bepul mini-dars • demo'),
        const SizedBox(height: 20),
        Text(lesson.text, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 24),
        ListenableBuilder(
          listenable: state,
          builder: (context, _) => PrimaryButton(
            state.completed.contains(lesson.id)
                ? 'Dars yakunlangan'
                : 'Darsni yakunlash',
            onPressed: state.completed.contains(lesson.id)
                ? null
                : () => state.complete(lesson.id),
          ),
        ),
        const SizedBox(height: 12),
        PrimaryButton(
          'Qayta sinov',
          onPressed: () =>
              openPage(context, DailyTestPage(state: state, practice: true)),
        ),
        TextButton(
          onPressed: () => openPage(
            context,
            CoursePage(
              course: courses.firstWhere((c) => c.id == lesson.courseId),
              state: state,
            ),
          ),
          child: const Text('Tegishli to‘liq kursni ko‘rish'),
        ),
      ],
    );
  }
}

class ProgressPage extends StatelessWidget {
  final DemoState state;
  const ProgressPage({super.key, required this.state});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: state,
    builder: (context, _) => PageFrame(
      title: 'Rivojlanish tarixi',
      children: [
        const Text('Faqat lokal demo natijalar. Server orqali tasdiqlanmagan.'),
        const Section('O‘rganish'),
        Text('${state.completed.length} ta dars yakunlangan'),
        for (final p in state.progress.reversed)
          ListTile(
            leading: const Icon(Icons.check_circle_outline),
            title: Text(
              miniLessons.where((x) => x.id == p.lessonId).firstOrNull?.title ??
                  p.lessonId,
            ),
            subtitle: Text(p.completedAt.split('T').first),
          ),
        const Section('Testlar'),
        if (state.attempts.isEmpty) const Text('Hali test bajarilmagan.'),
        for (final a in state.attempts.reversed)
          ListTile(
            title: Text(
              '${a.correct}/5 • ${a.primary ? 'Kunlik natija' : 'Mashq'}',
            ),
            subtitle: Text(a.day),
            onTap: () =>
                openPage(context, TestResultPage(state: state, attempt: a)),
          ),
        if (state.simulations.isNotEmpty) ...[
          const Section('Fake News simulyatsiyasi'),
          for (final s in state.simulations)
            Text(
              '${s['correct'] == true ? 'To‘g‘ri tanlov' : 'Tavsiya berildi'} • ${s['completedAt']}',
            ),
        ],
        const Section('CV reyting holati'),
        Text(
          '${state.ratingEvents.length} ta potensial hodisa. Ball berish o‘chirilgan.',
        ),
      ],
    ),
  );
}

class FakeNewsPage extends StatefulWidget {
  final DemoState state;
  const FakeNewsPage({super.key, required this.state});
  @override
  State<FakeNewsPage> createState() => _FakeNewsPageState();
}

class _FakeNewsPageState extends State<FakeNewsPage> {
  int? selected;
  @override
  Widget build(BuildContext context) => CoreActivity(
    state: widget.state,
    contentId: 'source-v1',
    child: _buildContent(context),
  );
  Widget _buildContent(BuildContext context) => PageFrame(
    title: 'Fake News',
    children: [
      const Text(
        'O‘QUV SIMULYATSIYASI • real yangilik emas',
        style: TextStyle(color: Palette.red, fontWeight: FontWeight.bold),
      ),
      const Section('Dalilni toping'),
      const Text(
        'Tasavvur qiling: anonim post “ertadan barcha kutubxonalar yopiladi” deydi. Postda sana va rasmiy manba yo‘q. Eng asosli qadam qaysi?',
      ),
      const SizedBox(height: 20),
      for (final option in [
        'Darhol haqiqat deb ulashish',
        'Dalil yetarli emas: rasmiy manba va sanani tekshirish',
        'Darhol yolg‘on deb e’lon qilish',
      ].indexed)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: PrimaryButton(
            option.$2,
            onPressed: selected == null
                ? () {
                    setState(() => selected = option.$1);
                    widget.state.recordSimulation(option.$1 == 1);
                  }
                : null,
          ),
        ),
      if (selected != null) ...[
        Section(selected == 1 ? 'To‘g‘ri yondashuv' : 'Dalil yetarli emas'),
        const Text(
          'Manba bo‘lmagani xabarning yolg‘onligini o‘z-o‘zidan isbotlamaydi. Avval dalillarni tekshirish kerak. Natija lokal rivojlanish tarixiga qo‘shildi; ball berilmadi.',
        ),
        TextButton(
          onPressed: () => openPage(
            context,
            MiniLessonPage(state: widget.state, lessonId: 'lesson-source'),
          ),
          child: const Text('Faktcheking bo‘yicha bepul dars'),
        ),
        TextButton(
          onPressed: () => setState(() => selected = null),
          child: const Text('Simulyatsiyani takrorlash'),
        ),
      ],
    ],
  );
}
