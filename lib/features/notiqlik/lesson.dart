import '../../core/journey/catalog.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../ui/design.dart';
import '../teleprompter/page.dart';
import '../teleprompter/library.dart';
import 'model.dart';
import 'content.dart';
import 'session.dart';
import 'pages.dart';

class NotiqlikLesson extends StatefulWidget {
  final NotiqlikSession session;
  final int number;
  const NotiqlikLesson({
    super.key,
    required this.session,
    required this.number,
  });
  @override
  State<NotiqlikLesson> createState() => _NotiqlikLessonState();
}

class _NotiqlikLessonState extends State<NotiqlikLesson>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final stopwatch = Stopwatch()..start();
  late final breath = BreathClock(() => stopwatch.elapsed);
  late final Ticker ticker;
  late final phrase = TextEditingController(
    text:
        widget.session.controller.data.drafts['phrase'] ??
        widget.session.content.phrases.first['text'] as String,
  );
  int art = 0, exercise = 0, word = 0, active = 0;
  int? sample = 0;
  final Set<int> breaks = {};
  bool running = false, fast = false, readThrough = false, working = false;
  double speed = 1;
  Duration? playedAt;
  Duration played = Duration.zero;
  @override
  void initState() {
    super.initState();
    final progress = widget.session.controller.data.exercises;
    art =
        List.generate(
          5,
          (i) => i,
        ).where((i) => !progress.contains('1:$i')).firstOrNull ??
        0;
    exercise =
        List.generate(
          17,
          (i) => i,
        ).where((i) => !progress.contains('3:${i + 1}')).firstOrNull ??
        0;
    word =
        List.generate(
          22,
          (i) => i,
        ).where((i) => !progress.contains('5:$i')).firstOrNull ??
        0;
    widget.session.controller.journey?.capture(
      JourneyAction.lessonStarted,
      'notiqlik:${widget.number}',
    );
    WidgetsBinding.instance.addObserver(this);
    ticker = createTicker(_tick);
    if (widget.session.controller.data.drafts.containsKey('phrase')) {
      sample = null;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    ticker.dispose();
    phrase.dispose();
    super.dispose();
  }

  List<String> get units {
    if (widget.number == 3) {
      return (widget.session.content.pronunciation[exercise]['lines'] as List)
          .cast<String>()
          .expand((s) => s.split(RegExp(r'[-\s]+')))
          .where((s) => s.isNotEmpty)
          .toList();
    }
    if (widget.number == 4) return splitPhrase(phrase.text, breaks);
    final row = widget.session.content.words[word];
    final reading =
        (row['reading_from_source'] ??
                row['syllables_from_source'] ??
                row['form'] ??
                row['word'])
            as String;
    return reading.split(RegExp(r'[-\s]+')).where((s) => s.isNotEmpty).toList();
  }

  Future<void> commit(Future<void> Function() op) async {
    if (working) return;
    setState(() => working = true);
    await notiqlikAction(context, op);
    if (mounted) setState(() => working = false);
  }

  void _cycles(int count) {
    if (count > 0) {
      unawaited(
        notiqlikAction(
          context,
          () => widget.session.controller.breathCycles(count, DateTime.now()),
        ),
      );
    }
  }

  void _tick(Duration _) {
    if (widget.number == 2 && breath.running) {
      _cycles(breath.tick());
      setState(() {});
    }
    if (!running || playedAt == null) {
      if (!breath.running) ticker.stop();
      return;
    }
    final elapsed = played + stopwatch.elapsed - playedAt!;
    final count = units.length;
    if (count == 0) {
      setState(() => running = false);
      return;
    }
    final step = (elapsed.inMicroseconds / 1000000 * speed * (fast ? 2 : 1))
        .floor();
    if (step >= count) {
      setState(() {
        running = false;
        readThrough = true;
        active = count - 1;
        played = Duration.zero;
        playedAt = null;
      });
    } else if (step != active) {
      setState(() => active = step);
    }
  }

  void pause() {
    if (running && playedAt != null) played += stopwatch.elapsed - playedAt!;
    running = false;
    playedAt = null;
    if (!breath.running) ticker.stop();
  }

  void reset() {
    pause();
    played = Duration.zero;
    active = 0;
    readThrough = false;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      _cycles(breath.pause());
      pause();
      if (mounted) setState(() {});
    }
  }

  Widget image(String file) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: AspectRatio(
      aspectRatio: file == 'nafas_illustratsiya.png'
          ? 1448 / 1086
          : 1536 / 1024,
      child: Image.asset(
        'assets/notiqlik/$file',
        fit: BoxFit.contain,
        semanticLabel: file == 'nafas_illustratsiya.png'
            ? 'Nafas olish ko‘rsatmasi'
            : articulationNames[art],
        cacheWidth: 1080,
      ),
    ),
  );
  Widget controls() => Column(
    children: [
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          FilledButton.icon(
            onPressed: units.isEmpty
                ? null
                : () => setState(() {
                    if (running) {
                      pause();
                    } else {
                      if (readThrough) reset();
                      playedAt = stopwatch.elapsed;
                      running = true;
                      if (!ticker.isActive) ticker.start();
                    }
                  }),
            icon: Icon(running ? Icons.pause : Icons.play_arrow),
            label: Text(running ? 'Pauza' : 'Boshlash'),
          ),
          OutlinedButton.icon(
            onPressed: () => setState(reset),
            icon: const Icon(Icons.replay),
            label: const Text('Qayta mashq'),
          ),
        ],
      ),
      Text(
        'Tezlik: ${speed.toStringAsFixed(1)} ${widget.number == 4 ? 'bo‘lak' : 'bo‘g‘in'}/soniya${fast ? ' × 2' : ''}',
      ),
      Slider(
        value: speed,
        min: .25,
        max: 3,
        divisions: 11,
        label: speed.toStringAsFixed(1),
        onChanged: (v) => setState(() {
          pause();
          speed = v;
        }),
      ),
    ],
  );
  List<Widget> articulation() {
    final d = widget.session.controller.data;
    return [
      image('nutq_0${art + 1}.png'),
      Text(
        '${art + 1}/5 • ${articulationNames[art]}',
        style: Theme.of(context).textTheme.titleLarge,
      ),
      Text(articulationInstructions[art]),
      const Text(
        'Og‘riq yoki noqulaylik bo‘lsa to‘xtating. Rasm tibbiy ko‘rsatma emas; rasm ichidagi bahsli da’volar tasdiqlangan fakt hisoblanmaydi.',
      ),
      TextButton.icon(
        onPressed: () => openNotiqlikVideo(context),
        icon: const Icon(Icons.play_circle_outline),
        label: const Text('1-dars videoni ko‘rish'),
      ),
      PrimaryButton(
        d.exercises.contains('1:$art') ? 'Bajarilgan' : 'Bajardim',
        onPressed: working || d.exercises.contains('1:$art')
            ? null
            : () => commit(
                () => widget.session.controller.markExercise(1, '$art'),
              ),
      ),
      const SizedBox(height: 12),
      Wrap(
        spacing: 12,
        children: [
          OutlinedButton(
            onPressed: art == 0 ? null : () => setState(() => art--),
            child: const Text('Oldingi'),
          ),
          OutlinedButton(
            onPressed: art == 4 ? null : () => setState(() => art++),
            child: const Text('Keyingi'),
          ),
        ],
      ),
      Text(
        '${List.generate(5, (i) => d.exercises.contains('1:$i')).where((v) => v).length}/5 mashq bajarilgan',
      ),
    ];
  }

  List<Widget> breathing() {
    final today =
        widget.session.controller.data.breath[localDay(DateTime.now())] ?? 0;
    return [
      image('nafas_illustratsiya.png'),
      Center(
        child: SizedBox(
          width: 220,
          height: 220,
          child: Center(
            child: Container(
              width: 100 + 100 * breath.expansion,
              height: 100 + 100 * breath.expansion,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Palette.blue.withValues(alpha: .15),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      breath.inhale ? Icons.arrow_downward : Icons.arrow_upward,
                      color: Palette.blue,
                    ),
                    Text(
                      '${breath.countdown}',
                      style: const TextStyle(
                        fontSize: 40,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      Center(
        child: Text(
          breath.inhale
              ? 'Nafas oling — 8 soniya'
              : 'Nafas chiqaring — 5 soniya',
          style: Theme.of(context).textTheme.titleLarge,
        ),
      ),
      Wrap(
        spacing: 8,
        children: [
          FilledButton(
            onPressed: () => setState(() {
              if (breath.running) {
                _cycles(breath.pause());
              } else {
                breath.start();
                if (!ticker.isActive) ticker.start();
              }
            }),
            child: Text(
              breath.running
                  ? 'Pauza'
                  : breath.elapsed > Duration.zero
                  ? 'Davom ettirish'
                  : 'Boshlash',
            ),
          ),
          OutlinedButton(
            onPressed: () => setState(() {
              _cycles(breath.pause());
              breath.reset();
            }),
            child: const Text('To‘xtatish'),
          ),
          TextButton(
            onPressed: () => setState(() {
              _cycles(breath.pause());
              breath.reset();
              breath.start();
              if (!ticker.isActive) ticker.start();
            }),
            child: const Text('Qayta boshlash'),
          ),
        ],
      ),
      Text(
        'Bugun: $today to‘liq sikl • ${today * 13} soniya. Kunlik majburiy maqsad belgilanmagan.',
      ),
      const Text(
        '8–5 — mashq ritmi, barcha uchun tibbiy norma emas. Nafasni majburlamang; bosh aylanishi, og‘riq yoki noqulaylikda to‘xtab, odatiy nafasga qayting. Rasm ichidagi “30%” kabi foizlar tasdiqlangan fakt emas.',
      ),
    ];
  }

  Widget highlightedLine(String text, int offset) {
    var index = offset;
    return Text.rich(
      TextSpan(
        children: RegExp(r'[^\s-]+|[\s-]+').allMatches(text).map((m) {
          final token = m.group(0)!;
          final isWord = !RegExp(r'^[\s-]+$').hasMatch(token);
          final selected = isWord && index == active;
          if (isWord) index++;
          return TextSpan(
            text: token,
            style: TextStyle(
              color: selected ? Palette.red : Palette.ink,
              backgroundColor: selected ? const Color(0xffffe5ed) : null,
              fontWeight: selected ? FontWeight.w900 : FontWeight.w500,
            ),
          );
        }).toList(),
      ),
      style: const TextStyle(fontSize: 25, height: 1.7),
    );
  }

  List<Widget> pronunciation() {
    final row = widget.session.content.pronunciation[exercise];
    final lines = (row['lines'] as List).cast<String>();
    var offset = 0;
    return [
      DropdownButtonFormField<int>(
        key: ValueKey('exercise-$exercise'),
        initialValue: exercise,
        isExpanded: true,
        decoration: const InputDecoration(labelText: 'Mashq tanlash'),
        items: List.generate(
          17,
          (i) => DropdownMenuItem(value: i, child: Text('${i + 1}-mashq')),
        ),
        onChanged: (v) => setState(() {
          reset();
          exercise = v ?? 0;
        }),
      ),
      const SizedBox(height: 16),
      SegmentedButton<bool>(
        segments: const [
          ButtonSegment(value: false, label: Text('Cho‘zib')),
          ButtonSegment(value: true, label: Text('Tez qo‘shib')),
        ],
        selected: {fast},
        onSelectionChanged: (v) => setState(() {
          reset();
          fast = v.first;
        }),
      ),
      const SizedBox(height: 12),
      for (final line in lines)
        Builder(
          builder: (_) {
            final w = highlightedLine(line, offset);
            offset += line
                .split(RegExp(r'[-\s]+'))
                .where((s) => s.isNotEmpty)
                .length;
            return w;
          },
        ),
      if (exercise == 10)
        const Text(
          '“BE-PI” asl materialdagi qator. Avtomatik tahrir qilinmadi.',
        ),
      controls(),
      PrimaryButton(
        widget.session.controller.data.exercises.contains('3:${exercise + 1}')
            ? 'Bajarilgan'
            : 'Bajardim',
        onPressed: working
            ? null
            : () => commit(
                () => widget.session.controller.markExercise(
                  3,
                  '${exercise + 1}',
                ),
              ),
      ),
      Wrap(
        spacing: 8,
        children: [
          TextButton(
            onPressed: exercise == 0
                ? null
                : () => setState(() {
                    reset();
                    exercise--;
                  }),
            child: const Text('Oldingi'),
          ),
          TextButton(
            onPressed: exercise == 16
                ? null
                : () => setState(() {
                    reset();
                    exercise++;
                  }),
            child: const Text('Keyingi'),
          ),
        ],
      ),
      const Text(
        'O‘qishni o‘zingiz baholaysiz. Mikrofon yoki AI avtomatik hukm chiqarmaydi.',
      ),
    ];
  }

  List<Widget> expressive() {
    final words = phraseWords(phrase.text);
    final segments = splitPhrase(phrase.text, breaks);
    return [
      const Text(
        'Mazmuniy bo‘lakni / bilan ajrating. Bir gapni bir necha to‘g‘ri usulda bo‘lish mumkin.',
      ),
      for (final entry in widget.session.content.phrases.indexed)
        Card(
          child: ListTile(
            title: Text(entry.$2['text'] as String),
            subtitle: Text((entry.$2['segments'] as List).join(' / ')),
            onTap: () => setState(() {
              reset();
              phrase.text = entry.$2['text'] as String;
              sample = entry.$1;
              breaks.clear();
            }),
          ),
        ),
      TextField(
        controller: phrase,
        maxLength: 2000,
        maxLines: 4,
        decoration: const InputDecoration(labelText: 'Jumlangiz'),
        onChanged: (_) => setState(() {
          reset();
          breaks.clear();
          sample = null;
        }),
      ),
      Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (var i = 0; i < words.length; i++) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: Text(words[i]),
            ),
            if (i < words.length - 1)
              IconButton(
                tooltip: breaks.contains(i)
                    ? 'Chegarani olib tashlash'
                    : 'Shu yerdan bo‘lish',
                visualDensity: VisualDensity.compact,
                onPressed: () => setState(() {
                  reset();
                  if (!breaks.add(i)) breaks.remove(i);
                }),
                icon: Text(
                  breaks.contains(i) ? '/' : '·',
                  style: TextStyle(
                    color: breaks.contains(i) ? Palette.red : Palette.blue,
                    fontSize: 24,
                  ),
                ),
              ),
          ],
        ],
      ),
      const Section('Ajratilgan matn'),
      for (final entry in segments.indexed)
        Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: entry.$1 == active ? const Color(0xffffe5ed) : Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(
            entry.$2,
            style: TextStyle(
              fontSize: 23,
              color: entry.$1 == active ? Palette.red : Palette.ink,
            ),
          ),
        ),
      controls(),
      TextButton(
        onPressed: () => commit(
          () => widget.session.controller.draft('phrase', phrase.text),
        ),
        child: const Text('Matn qoralamasini saqlash'),
      ),
      TextButton(
        onPressed: sample == null
            ? null
            : () => showDialog<void>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Muallif namunasi'),
                  content: Text(
                    (widget.session.content.phrases[sample!]['segments']
                            as List)
                        .join(' / '),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Yopish'),
                    ),
                  ],
                ),
              ),
        child: const Text('Namuna bilan solishtirish'),
      ),
      PrimaryButton(
        'O‘qib mashq qildim',
        onPressed: working || !readThrough || segments.isEmpty
            ? null
            : () => commit(
                () => widget.session.controller.markExercise(4, 'reading'),
              ),
      ),
    ];
  }

  List<Widget> loanwords() {
    final row = widget.session.content.words[word];
    final name = (row['form'] ?? row['word']) as String;
    return [
      DropdownButtonFormField<int>(
        key: ValueKey('word-$word'),
        initialValue: word,
        isExpanded: true,
        decoration: const InputDecoration(labelText: 'Kartochka'),
        items: widget.session.content.words.indexed
            .map(
              (e) => DropdownMenuItem(
                value: e.$1,
                child: Text('${e.$1 + 1}. ${e.$2['form'] ?? e.$2['word']}'),
              ),
            )
            .toList(),
        onChanged: (v) => setState(() {
          reset();
          word = v ?? 0;
        }),
      ),
      const SizedBox(height: 16),
      Text(
        name,
        style: const TextStyle(fontSize: 38, fontWeight: FontWeight.bold),
      ),
      Text(
        name == 'iPhone'
            ? 'Brend nomi • qisqartma emas'
            : row.containsKey('form')
            ? 'Qisqartma'
            : '${row['group']}',
      ),
      if (row['expand'] != null) Text(row['expand'] as String),
      Text(
        'Manbadagi o‘qish: ${row['reading_from_source'] ?? row['syllables_from_source'] ?? 'Hali kiritilmagan'}',
      ),
      const Text(
        'Tilshunos tahriri kutilmoqda. Bu yagona rasmiy etalon emas; tillar va hududlarda variantlar bo‘lishi mumkin.',
      ),
      highlightedLine(units.join('-'), 0),
      controls(),
      const Section('Rasmiy xabarda mashq'),
      Text('${row['expand'] ?? name} haqida ma’lumot berildi.'),
      const Text(
        'Bu o‘quv gap, real yangilik emas. Qisqartmani ochish kontekst va auditoriyaga bog‘liq.',
      ),
      PrimaryButton(
        widget.session.controller.data.exercises.contains('5:$word')
            ? 'Bajarilgan'
            : 'Bajardim',
        onPressed: working
            ? null
            : () => commit(
                () => widget.session.controller.markExercise(5, '$word'),
              ),
      ),
      Wrap(
        spacing: 8,
        children: [
          TextButton(
            onPressed: word == 0
                ? null
                : () => setState(() {
                    reset();
                    word--;
                  }),
            child: const Text('Oldingi'),
          ),
          TextButton(
            onPressed: word == widget.session.content.words.length - 1
                ? null
                : () => setState(() {
                    reset();
                    word++;
                  }),
            child: const Text('Keyingi'),
          ),
        ],
      ),
      Text(
        '${widget.session.controller.data.exercises.where((s) => s.startsWith('5:')).length}/${widget.session.content.words.length} kartochka',
      ),
    ];
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.session.controller,
    builder: (context, _) => PageFrame(
      title: '${widget.number}. ${notiqlikTitles[widget.number - 1]}',
      showDemo: false,
      children: [
        ...switch (widget.number) {
          1 => articulation(),
          2 => breathing(),
          3 => pronunciation(),
          4 => expressive(),
          _ => loanwords(),
        },
        const SizedBox(height: 24),
        if (widget.number >= 3)
          TextButton.icon(
            onPressed: () => openPage(
              context,
              TeleprompterPage(
                recorder: widget.session.recorder,
                initialText: widget.number == 4
                    ? phrase.text
                    : widget.number == 3
                    ? (widget.session.content.pronunciation[exercise]['lines']
                              as List)
                          .join('\n')
                    : units.join('-'),
              ),
            ),
            icon: const Icon(Icons.mic_none),
            label: const Text('Ixtiyoriy audio yozish va tinglash'),
          ),
        if (widget.number >= 3)
          TextButton(
            onPressed: () => showVoiceLibrary(context, widget.session.recorder),
            child: const Text('Mashq audiolari'),
          ),
        PrimaryButton(
          widget.session.controller.data.lessons.contains(widget.number)
              ? 'Dars yakunlangan'
              : 'Darsni yakunlash',
          onPressed:
              working ||
                  !widget.session.controller.ready(widget.number) ||
                  widget.session.controller.data.lessons.contains(widget.number)
              ? null
              : () => commit(
                  () => widget.session.controller.complete(widget.number),
                ),
        ),
        TextButton(
          onPressed: () => Navigator.maybePop(context),
          child: const Text('Notiqlikka qaytish'),
        ),
      ],
    ),
  );
}
