import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/journey/scope.dart';
import '../../features/accounts/service.dart';
import '../../ui/design.dart';
import 'controller.dart';
import 'daily.dart';
import 'storage.dart';
import 'page.dart';

class DailyPeopleFeed extends StatefulWidget {
  final DailyPeopleController? controller;
  final WidgetBuilder? courseDestination;
  const DailyPeopleFeed({super.key, this.controller, this.courseDestination});
  @override
  State<DailyPeopleFeed> createState() => _DailyPeopleFeedState();
}

class _DailyPeopleFeedState extends State<DailyPeopleFeed>
    with WidgetsBindingObserver {
  DailyPeopleController? c;
  PageController? pages;
  String? owner, error;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.controller != null) {
      if (c == null) {
        c = widget.controller;
        configure();
      }
      return;
    }
    final account = AccountScope.of(context);
    final key = account?.accountActive == true
        ? 'account:${AccountController.base}:${account!.uid}'
        : 'guest-local';
    if (owner != key) {
      owner = key;
      c?.dispose();
      c = null;
      pages?.dispose();
      pages = null;
      unawaited(load(key));
    }
    c?.journey = JourneyScope.of(context);
  }

  Future<void> load(String key) async {
    DailyPeopleController? candidate;
    try {
      candidate = DailyPeopleController(
        await openAdmissionRepository('${admissionActor(key)}-daily-people-v1'),
        admissionActor(key),
        await PeopleCard.load(),
      );
      await candidate.load();
      if (!mounted || owner != key) {
        candidate.dispose();
        return;
      }
      candidate.journey = JourneyScope.read(context);
      setState(() {
        c = candidate;
        configure();
      });
    } catch (_) {
      candidate?.dispose();
      if (mounted && owner == key) {
        setState(
          () => error = 'Kunlik kartalar ochilmadi. Qayta ochib ko‘ring.',
        );
      }
    }
  }

  void configure() {
    final list = c!.ordered;
    final index = list.indexWhere((p) => p.id == c!.todayId);
    pages = PageController(
      viewportFraction: .8,
      initialPage: index < 0 ? list.length + 1 : index + 1,
    );
  }

  Future<void> refresh() async {
    if (c == null || !c!.ready || c!.readOnly) return;
    final previous = c!.todayId;
    try {
      await c!.refresh();
      if (mounted && previous != c!.todayId && pages!.hasClients) {
        final i = c!.ordered.indexWhere((p) => p.id == c!.todayId);
        await pages!.animateToPage(
          i < 0 ? c!.cards.length + 1 : i + 1,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOutCubic,
        );
      }
    } catch (_) {
      if (mounted) setState(() {});
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(refresh());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    pages?.dispose();
    if (widget.controller == null) c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (c == null) {
      return SizedBox(
        height: 250,
        child: Center(child: Text(error ?? 'Kunlik kartalar yuklanmoqda…')),
      );
    }
    return ListenableBuilder(
      listenable: c!,
      builder: (context, _) {
        final data = c!;
        if (data.readOnly) {
          return Padding(
            padding: const EdgeInsets.all(24),
            child: Text(data.error!),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Text(
                'Kunlik jurnalistlar testi',
                style: TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.w800,
                  color: Palette.ink,
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                'Kuniga bitta savol • surat ustida yuqoriga/pastga svayp qiling',
              ),
            ),
            if (data.error != null)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  data.error!,
                  style: const TextStyle(color: Colors.red),
                ),
              ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: refresh,
                icon: const Icon(Icons.refresh),
                label: const Text('Bugungi kartani yangilash'),
              ),
            ),
            LayoutBuilder(
              builder: (context, box) {
                final height = math.min(
                  700.0,
                  math.max(500.0, MediaQuery.sizeOf(context).height * .72),
                );
                return SizedBox(
                  height: height,
                  child: PageView.builder(
                    key: const Key('daily-vertical-feed'),
                    controller: pages,
                    scrollDirection: Axis.vertical,
                    pageSnapping: true,
                    itemCount: data.cards.length + 2,
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        return _frame(
                          const Center(
                            child: Padding(
                              padding: EdgeInsets.all(24),
                              child: Text(
                                'Yana bir qadam.\nSuratni ko‘ring, javob bering, jurnalist bilan tanishing.',
                              ),
                            ),
                          ),
                        );
                      }
                      if (index == data.cards.length + 1) {
                        return _frame(
                          Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text(
                                data.answers.length == data.cards.length
                                    ? 'Barcha 10 savol bajarildi. Hozircha yangi savol yo‘q.'
                                    : 'Bugungi topshiriqdan boshlang. Keyingi yangi karta ertaga ochiladi.',
                              ),
                            ),
                          ),
                        );
                      }
                      final card = data.ordered[index - 1];
                      return _frame(
                        _PeopleQuiz(
                          card: card,
                          controller: data,
                          onCourse: () async {
                            await data.reveal(card.id, course: true);
                            if (!context.mounted) return;
                            await Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder:
                                    widget.courseDestination ??
                                    (_) =>
                                        const AdmissionHost(initial: 'tracks'),
                              ),
                            );
                          },
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }

  Widget _frame(Widget child) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
    child: Material(
      color: const Color(0xffEDF3FE),
      borderRadius: BorderRadius.circular(28),
      clipBehavior: Clip.antiAlias,
      child: child,
    ),
  );
}

class _PeopleQuiz extends StatefulWidget {
  final PeopleCard card;
  final DailyPeopleController controller;
  final Future<void> Function() onCourse;
  const _PeopleQuiz({
    required this.card,
    required this.controller,
    required this.onCourse,
  });
  @override
  State<_PeopleQuiz> createState() => _PeopleQuizState();
}

class _PeopleQuizState extends State<_PeopleQuiz> {
  bool busy = false, details = false;
  Future<void> act(Future<void> Function() action) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await action();
    } catch (_) {
      if (mounted) {
        notice(
          context,
          widget.controller.error ?? 'Amal saqlanmadi. Qayta urinib ko‘ring.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.card,
        c = widget.controller,
        answer = c.answer(p.id),
        isToday = c.todayId == p.id;
    return Padding(
      key: ValueKey('person-${p.id}'),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                answer == null ? Icons.quiz_outlined : Icons.check_circle,
                color: Palette.blue,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  answer != null
                      ? 'Bajarilgan • tarix'
                      : isToday
                      ? 'Bugungi savol'
                      : 'Keyingi kunlar uchun',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              const Icon(Icons.swipe_vertical, color: Palette.blue),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Image.asset(
              p.portrait,
              key: ValueKey('portrait-${p.id}'),
              height: 150,
              fit: BoxFit.contain,
              semanticLabel: 'Savoldagi shaxsning original surati',
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (answer == null && !isToday)
                    const Text(
                      'Bu savol bugun ochilmagan. Bugungi kartaga qayting.',
                    )
                  else ...[
                    Text(
                      p.question,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    for (var i = 0; i < p.options.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: OutlinedButton.icon(
                          key: ValueKey('answer-${p.id}-$i'),
                          onPressed: answer == null && !busy
                              ? () => act(() => c.submit(p.id, i))
                              : null,
                          icon: Icon(
                            answer == i
                                ? Icons.check_circle
                                : Icons.circle_outlined,
                          ),
                          label: Align(
                            alignment: Alignment.centerLeft,
                            child: Text(p.options[i]),
                          ),
                        ),
                      ),
                    if (answer != null) ...[
                      Text(
                        answer == p.correct
                            ? 'To‘g‘ri javob'
                            : 'To‘g‘ri javob: ${p.options[p.correct]}',
                        style: TextStyle(
                          color: answer == p.correct
                              ? const Color(0xff087B50)
                              : Palette.ink,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(p.explanation),
                      TextButton.icon(
                        onPressed: busy
                            ? null
                            : () => act(() async {
                                await c.reveal(p.id);
                                if (mounted) setState(() => details = true);
                              }),
                        icon: const Icon(Icons.info_outline),
                        label: const Text('Batafsil ma’lumot'),
                      ),
                      if (details) ...[
                        Text(
                          p.name,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        Text(
                          p.data['description_attributed_to_user'] as String,
                        ),
                        const Text(
                          'Paket muallifi taqdim etgan ma’lumot. Kasbiy tavsif va surat huquqi ommaviy nashrdan oldin tasdiqlanishi kerak.',
                        ),
                      ],
                      if (details)
                        FilledButton.icon(
                          onPressed: busy ? null : () => act(widget.onCourse),
                          icon: const Icon(Icons.school_outlined),
                          label: const Text(
                            'Abituriyent jurnalist kursiga o‘tish',
                          ),
                        ),
                      if (isToday)
                        const Text(
                          'Bugungi savol saqlandi. Yangi karta keyingi mahalliy kalendar kunida ochiladi.',
                        ),
                    ],
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
