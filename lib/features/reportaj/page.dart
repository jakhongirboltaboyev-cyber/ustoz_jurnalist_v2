import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/activity_boundary.dart';
import '../../data/catalog.dart';
import '../../ui/design.dart';
import '../admission/video.dart';
import 'registry.dart';

/// The canonical existing Reportyorlik module, not a second course.
class ReportajCoursePage extends StatelessWidget {
  final DemoState state;
  final Widget Function(String)? legacyLessonBuilder;
  const ReportajCoursePage({
    super.key,
    required this.state,
    this.legacyLessonBuilder,
  });
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: state,
    builder: (context, _) => PageFrame(
      title: 'Reportyorlik — Reportaj',
      showDemo: false,
      children: [
        const Text('Reportaj • muallifning 9 ta maqolasi. Yana bir qadam.'),
        Text(
          '${reportajLessons.where((l) => state.completed.contains(l.id)).length} / ${reportajLessons.length} maqola o‘qildi',
        ),
        for (final lesson in reportajLessons)
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.all(16),
              leading: Icon(
                state.completed.contains(lesson.id)
                    ? Icons.check_circle
                    : Icons.article_outlined,
                color: Palette.blue,
              ),
              title: Text('${lesson.order}. ${lesson.title}'),
              subtitle: Text(
                lesson.outline
                    ? 'Bepul • qisqa mualliflik materiali'
                    : 'Bepul • maqola${lesson.video != null ? ' va video' : ''}',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => openPage(
                context,
                ReportajLessonPage(state: state, lesson: lesson),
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

Widget reportajDestination(String id, DemoState state) {
  final lesson = reportajLesson(id);
  return lesson == null
      ? ReportajCoursePage(state: state)
      : ReportajLessonPage(state: state, lesson: lesson);
}

class ReportajLessonPage extends StatefulWidget {
  final DemoState state;
  final ReportajLesson lesson;
  const ReportajLessonPage({
    super.key,
    required this.state,
    required this.lesson,
  });
  @override
  State<ReportajLessonPage> createState() => _ReportajLessonPageState();
}

class _ReportajLessonPageState extends State<ReportajLessonPage> {
  late Future<String> article;
  bool saving = false;
  @override
  void initState() {
    super.initState();
    article = rootBundle.loadString(widget.lesson.article);
  }

  Future<void> complete() async {
    if (widget.state.readOnly || saving) return;
    setState(() => saving = true);
    try {
      if (widget.state.completed.contains(widget.lesson.id)) {
        widget.state.changed(); // Retry a failed durable write, without another completion.
      } else {
        widget.state.complete(widget.lesson.id);
      }
      await widget.state.flush();
      if (mounted) notice(context, 'O‘qilgan maqola lokal xotirada saqlandi.');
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
        appBar: AppBar(title: Text('${lesson.order}-dars. Reportaj')),
        body: FutureBuilder<String>(
          future: article,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: TextButton(
                  onPressed: () => setState(
                    () => article = rootBundle.loadString(lesson.article),
                  ),
                  child: const Text('Dars ochilmadi. Qayta urinish'),
                ),
              );
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            return Content(
              showDemo: false,
              children: [
                if (lesson.outline)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(
                        'Bu darsda hozircha muallif taqdim etgan qisqa material mavjud. Qo‘shimcha mazmun to‘qib qo‘shilmagan.',
                      ),
                    ),
                  ),
                ReportajArticle(text: snapshot.data!, lesson: lesson),
                if (lesson.video != null)
                  ReportajVideo(url: lesson.video!, title: lesson.title),
                const SizedBox(height: 20),
                ListenableBuilder(
                  listenable: widget.state,
                  builder: (context, _) {
                    final done =
                        widget.state.completed.contains(lesson.id) &&
                        widget.state.saveError == null;
                    return FilledButton.icon(
                      key: const Key('reportaj-complete'),
                      onPressed: widget.state.readOnly || saving || done
                          ? null
                          : complete,
                      icon: Icon(done ? Icons.check_circle : Icons.done),
                      label: Text(
                        saving
                            ? 'Saqlanmoqda…'
                            : done
                            ? 'O‘qilgan • saqlandi'
                            : 'O‘qib bo‘ldim',
                      ),
                    );
                  },
                ),
                Wrap(
                  spacing: 12,
                  children: [
                    if (lesson.order > 1)
                      TextButton(
                        onPressed: () =>
                            replace(reportajLessons[lesson.order - 2]),
                        child: const Text('← Oldingi maqola'),
                      ),
                    if (lesson.order < reportajLessons.length)
                      TextButton(
                        onPressed: () => replace(reportajLessons[lesson.order]),
                        child: const Text('Keyingi maqola →'),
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

  void replace(ReportajLesson lesson) => Navigator.of(context).pushReplacement(
    MaterialPageRoute<void>(
      builder: (_) => ReportajLessonPage(state: widget.state, lesson: lesson),
    ),
  );
}

/// Minimal renderer for the package's headings, paragraphs, lists and bold text.
/// Source prose is never rewritten or converted into compulsory exercises.
class ReportajArticle extends StatelessWidget {
  final String text;
  final ReportajLesson lesson;
  const ReportajArticle({super.key, required this.text, required this.lesson});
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
    final img = RegExp(r'^!\[([^\]]*)\]\(\.\./(media/[^)]+)\)$')
        .firstMatch(block);
    if (img != null) {
      final path = 'assets/reportaj/${img[2]}';
      if (lesson.images.contains(path)) {
        return ReportajImage(path: path, label: img[1]!);
      }
    }
    final heading = RegExp(r'^(#{1,3})\s+').firstMatch(block);
    final body = block.replaceFirst(RegExp(r'^#{1,3}\s+'), '');
    final spans = <InlineSpan>[];
    for (final part
        in body
            .splitMapJoin(
              RegExp(r'\*\*([^*]+)\*\*'),
              onMatch: (m) => '\u0000${m[1]}\u0000',
            )
            .split('\u0000')
            .indexed) {
      spans.add(
        TextSpan(
          text: part.$2,
          style: part.$1.isOdd
              ? const TextStyle(fontWeight: FontWeight.w700)
              : null,
        ),
      );
    }
    return Text.rich(
      TextSpan(children: spans),
      style: heading == null
          ? Theme.of(context).textTheme.bodyLarge?.copyWith(height: 1.65)
          : heading[1]!.length == 1
          ? Theme.of(context).textTheme.headlineMedium
          : Theme.of(context).textTheme.titleLarge,
    );
  }
}

class ReportajImage extends StatelessWidget {
  final String path, label;
  const ReportajImage({super.key, required this.path, required this.label});
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Semantics(
        button: true,
        label: '$label. Kattalashtirish',
        child: InkWell(
          key: Key('reportaj-image-$path'),
          onTap: () => zoom(context),
          child: Image.asset(path, fit: BoxFit.contain, semanticLabel: label),
        ),
      ),
      TextButton.icon(
        onPressed: () => zoom(context),
        icon: const Icon(Icons.zoom_in),
        label: const Text('Rasmni kattalashtirish'),
      ),
    ],
  );
  void zoom(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => Dialog.fullscreen(
        child: Scaffold(
          appBar: AppBar(title: Text(label)),
          body: InteractiveViewer(
            minScale: 0.5,
            maxScale: 6,
            child: Center(
              child: Image.asset(
                path,
                fit: BoxFit.contain,
                semanticLabel: label,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ReportajVideo extends StatefulWidget {
  final String url, title;
  final Future<String?> Function(String)? opener;
  const ReportajVideo({
    super.key,
    required this.url,
    required this.title,
    this.opener,
  });
  @override
  State<ReportajVideo> createState() => _ReportajVideoState();
}

class _ReportajVideoState extends State<ReportajVideo> {
  bool opening = false;
  String? error;
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.smart_display_outlined,
            size: 40,
            color: Palette.red,
          ),
          Text(
            'Videomaterial • ${widget.title}',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const Text(
            'YouTube tashqi oynada ochiladi. Internet kerak; maqola va rasm offline ishlaydi.',
          ),
          SelectableText(widget.url),
          if (error != null)
            Text(error!, style: const TextStyle(color: Palette.red)),
          FilledButton.icon(
            onPressed: opening
                ? null
                : () async {
                    setState(() {
                      opening = true;
                      error = null;
                    });
                    try {
                      final result =
                          await (widget.opener ?? openAdmissionVideo)(
                            widget.url,
                          );
                      if (mounted) setState(() => error = result);
                    } catch (_) {
                      if (mounted) {
                        setState(
                          () =>
                              error = 'Video ochilmadi. Qayta urinib ko‘ring.',
                        );
                      }
                    } finally {
                      if (mounted) setState(() => opening = false);
                    }
                  },
            icon: const Icon(Icons.play_arrow),
            label: const Text('YouTube’da ko‘rish'),
          ),
        ],
      ),
    ),
  );
}
