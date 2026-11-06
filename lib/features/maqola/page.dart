import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/activity_boundary.dart';
import '../../data/catalog.dart';
import '../../ui/design.dart';
import '../reportaj/page.dart' show ReportajVideo;
import 'model.dart';

class MaqolaCoursePage extends StatelessWidget {
  final DemoState state;
  final Widget Function(String)? legacyLessonBuilder;
  const MaqolaCoursePage({
    super.key,
    required this.state,
    this.legacyLessonBuilder,
  });
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: state,
    builder: (context, _) => PageFrame(
      title: 'Maqola yozish',
      showDemo: false,
      children: [
        const Text('8 ta dars • Yana bir qadam.'),
        Text(
          '${maqolaLessons.where((l) => state.completed.contains(l.id)).length} / 8 dars yakunlandi',
        ),
        for (final lesson in maqolaLessons)
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.all(16),
              leading: Icon(
                state.completed.contains(lesson.id)
                    ? Icons.check_circle
                    : lesson.interactive
                    ? Icons.edit_note
                    : Icons.article_outlined,
                color: Palette.blue,
              ),
              title: Text('${lesson.order}. ${lesson.title}'),
              subtitle: Text(
                lesson.interactive
                    ? 'Bepul • 3 bosqichli Lid mashqi'
                    : lesson.video != null
                    ? 'Bepul • maqola va video'
                    : 'Bepul • maqola',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => openPage(
                context,
                MaqolaLessonPage(state: state, lesson: lesson),
              ),
            ),
          ),
        if (legacyLessonBuilder != null)
          ExpansionTile(
            title: const Text('Oldingi namunaviy mashg‘ulotlar'),
            children: [
              for (final title in [
                'Asosiy tushunchalar',
                'Amaliy misol',
                'Mustaqil mashq',
              ])
                ListTile(
                  title: Text(title),
                  onTap: () => openPage(context, legacyLessonBuilder!(title)),
                ),
            ],
          ),
      ],
    ),
  );
}

Widget maqolaDestination(String id, DemoState state) {
  final lesson = maqolaLesson(id);
  return lesson == null
      ? MaqolaCoursePage(state: state)
      : MaqolaLessonPage(state: state, lesson: lesson);
}

class MaqolaLessonPage extends StatefulWidget {
  final DemoState state;
  final MaqolaLesson lesson;
  const MaqolaLessonPage({
    super.key,
    required this.state,
    required this.lesson,
  });
  @override
  State<MaqolaLessonPage> createState() => _MaqolaLessonPageState();
}

class _MaqolaLessonPageState extends State<MaqolaLessonPage> {
  late Future<String> article;
  bool gameReviewed = false, saving = false;
  @override
  void initState() {
    super.initState();
    article = rootBundle.loadString(widget.lesson.asset);
  }

  Future<void> complete() async {
    if (widget.state.readOnly ||
        saving ||
        (widget.lesson.interactive && !gameReviewed)) {
      return;
    }
    setState(() => saving = true);
    try {
      if (widget.state.completed.contains(widget.lesson.id)) {
        widget.state.retrySave();
      } else {
        widget.state.complete(widget.lesson.id);
      }
      await widget.state.flush();
      if (mounted) notice(context, 'Dars natijasi shu qurilmada saqlandi.');
    } catch (_) {
      if (mounted) {
        notice(context, 'Saqlash bajarilmadi. Qayta urinib ko‘ring.');
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lesson = widget.lesson;
    return CoreActivity(
      state: widget.state,
      contentId: lesson.id,
      child: Scaffold(
        appBar: AppBar(title: Text('${lesson.order}-dars. Maqola')),
        body: FutureBuilder<String>(
          future: article,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: TextButton(
                  onPressed: () => setState(
                    () => article = rootBundle.loadString(lesson.asset),
                  ),
                  child: const Text('Dars ochilmadi. Qayta urinish'),
                ),
              );
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final text = lesson.interactive
                ? snapshot.data!.split('## Interaktiv ssenariy').first
                : snapshot.data!;
            return Content(
              showDemo: false,
              children: [
                MaqolaArticle(text: text),
                if (lesson.video != null)
                  ReportajVideo(url: lesson.video!, title: lesson.title),
                if (lesson.interactive)
                  LeadExercise(
                    onReviewed: (value) => setState(() => gameReviewed = value),
                  ),
                const SizedBox(height: 20),
                ListenableBuilder(
                  listenable: widget.state,
                  builder: (context, _) {
                    final done =
                        widget.state.completed.contains(lesson.id) &&
                        widget.state.saveError == null;
                    return FilledButton.icon(
                      key: const Key('maqola-complete'),
                      onPressed:
                          widget.state.readOnly ||
                              saving ||
                              done ||
                              (lesson.interactive && !gameReviewed)
                          ? null
                          : complete,
                      icon: Icon(done ? Icons.check_circle : Icons.done),
                      label: Text(
                        saving
                            ? 'Saqlanmoqda…'
                            : done
                            ? 'Dars yakunlangan'
                            : lesson.interactive
                            ? 'Darsni yakunlash'
                            : 'O‘qib bo‘ldim',
                      ),
                    );
                  },
                ),
                Wrap(
                  spacing: 12,
                  children: [
                    if (lesson.order > 1)
                      TextButton.icon(
                        onPressed: () =>
                            replace(maqolaLessons[lesson.order - 2]),
                        icon: const Icon(Icons.arrow_back),
                        label: const Text('Oldingi dars'),
                      ),
                    if (lesson.order < maqolaLessons.length)
                      TextButton.icon(
                        onPressed: () => replace(maqolaLessons[lesson.order]),
                        icon: const Icon(Icons.arrow_forward),
                        label: const Text('Keyingi dars'),
                      ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  void replace(MaqolaLesson lesson) => Navigator.of(context).pushReplacement(
    MaterialPageRoute<void>(
      builder: (_) => MaqolaLessonPage(state: widget.state, lesson: lesson),
    ),
  );
}

class LeadExercise extends StatefulWidget {
  final ValueChanged<bool>? onReviewed;
  const LeadExercise({super.key, this.onReviewed});
  @override
  State<LeadExercise> createState() => _LeadExerciseState();
}

class _LeadExerciseState extends State<LeadExercise> {
  final round = LeadRound();
  bool results = false;
  @override
  Widget build(BuildContext context) {
    final stage = leadStages[round.index];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Muharrir bo‘l!',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const Text(
              'Tahririy o‘quv vaziyatlari. Kutilgan tanlovlar ushbu mashqqa tegishli.',
            ),
            const SizedBox(height: 16),
            if (results) ...[
              const Icon(Icons.task_alt, color: Palette.green, size: 44),
              Text(
                '3 bosqich yakunlandi',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              Text(
                'Ushbu mashqdagi kutilgan tanlovlar: ${round.score} / 3',
                key: const Key('lead-result'),
              ),
              const Text(
                'Bu natija umumiy yozish mahorati yoki CV reytingi bahosi emas.',
              ),
              OutlinedButton.icon(
                key: const Key('lead-replay'),
                onPressed: () {
                  setState(() {
                    round.replay();
                    results = false;
                  });
                  widget.onReviewed?.call(false);
                },
                icon: const Icon(Icons.replay),
                label: const Text('Qayta urinib ko‘rish'),
              ),
            ] else ...[
              Text(
                '${round.index + 1} / 3 • ${stage.title}',
                key: const Key('lead-stage'),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              Text(stage.situation),
              const SizedBox(height: 12),
              for (final choice in stage.options.indexed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: OutlinedButton(
                    key: Key('lead-option-${choice.$1}'),
                    onPressed: round.selected == null
                        ? () => setState(() => round.choose(choice.$1))
                        : null,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Row(
                        children: [
                          Icon(
                            round.selected == choice.$1
                                ? Icons.radio_button_checked
                                : Icons.radio_button_unchecked,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              '${String.fromCharCode(65 + choice.$1)}. ${choice.$2}',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              if (round.selected != null) ...[
                Text(
                  'Mazkur mashqda kutilgan tanlov: ${String.fromCharCode(65 + stage.expected)}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(stage.explanation, key: const Key('lead-explanation')),
                const SizedBox(height: 12),
              ],
              FilledButton.icon(
                key: const Key('lead-next'),
                onPressed: round.selected == null
                    ? null
                    : () {
                        if (round.index == leadStages.length - 1) {
                          setState(() => results = true);
                          widget.onReviewed?.call(true);
                        } else {
                          setState(() => round.next());
                        }
                      },
                icon: const Icon(Icons.arrow_forward),
                label: Text(
                  round.index == leadStages.length - 1
                      ? 'Natijani ko‘rish'
                      : 'Keyingi bosqich',
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Supports the supplied Markdown subset without adding a network renderer.
class MaqolaArticle extends StatelessWidget {
  final String text;
  const MaqolaArticle({super.key, required this.text});
  @override
  Widget build(BuildContext context) => SelectionArea(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final block in text.trim().split(RegExp(r'\n\s*\n')))
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: render(context, block),
          ),
      ],
    ),
  );
  Widget render(BuildContext context, String block) {
    final quote = block.startsWith('> ');
    final heading = RegExp(r'^(#{1,3})\s+').firstMatch(block);
    final body = block
        .replaceAll(RegExp(r'^>\s?', multiLine: true), '')
        .replaceFirst(RegExp(r'^#{1,3}\s+'), '');
    final spans = <InlineSpan>[];
    var cursor = 0;
    for (final match in RegExp(
      r'\*\*([^*]+)\*\*|\*([^*\n]+)\*',
    ).allMatches(body)) {
      spans.add(TextSpan(text: body.substring(cursor, match.start)));
      spans.add(
        TextSpan(
          text: match[1] ?? match[2],
          style: TextStyle(
            fontWeight: match[1] != null ? FontWeight.w700 : null,
            fontStyle: match[2] != null ? FontStyle.italic : null,
          ),
        ),
      );
      cursor = match.end;
    }
    spans.add(TextSpan(text: body.substring(cursor)));
    final label = Text.rich(
      TextSpan(children: spans),
      style: heading == null
          ? Theme.of(context).textTheme.bodyLarge?.copyWith(height: 1.65)
          : heading[1]!.length == 1
          ? Theme.of(context).textTheme.headlineMedium
          : Theme.of(context).textTheme.titleLarge,
    );
    return quote
        ? Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xffEAF2FD),
              borderRadius: BorderRadius.circular(12),
            ),
            child: label,
          )
        : label;
  }
}
