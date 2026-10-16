import 'dart:math';

import 'package:flutter/material.dart';

import '../../data/catalog.dart';
import '../../ui/design.dart';
import '../learning.dart' show MiniLessonPage;
import 'engine.dart';
import 'scenarios.dart';

class FakeNewsScreen extends StatefulWidget {
  final DemoState state;
  final String? initialScenarioId;
  const FakeNewsScreen({
    super.key,
    required this.state,
    this.initialScenarioId,
  });
  @override
  State<FakeNewsScreen> createState() => _FakeNewsScreenState();
}

class _FakeNewsScreenState extends State<FakeNewsScreen> {
  FakeRole selectedRole = FakeRole.muhbir;
  late String? selectedScenario = widget.initialScenarioId;
  FakeRound? round;
  FakeRoundResult? result;
  bool saving = false;
  String? saveMessage;
  final random = Random();
  void start({bool replay = false}) {
    final recent = widget.state.fakeNewsRounds
        .map((r) => r.scenarioId)
        .toList();
    final scenario = (!replay && selectedScenario != null)
        ? ScenarioRepository.byId(selectedScenario!)
        : chooseScenario(
            ScenarioRepository.scenarios,
            selectedRole,
            recent,
            random,
          );
    widget.state.beginCoreActivity('fake-news:${scenario.id}');
    setState(() {
      round = FakeRound(selectedRole, scenario);
      result = null;
      saveMessage = null;
    });
  }

  Future<void> finish() async {
    if (saving) return;
    final r =
        result ??
        round!.finish(
          '${widget.state.userId}:fake:${DateTime.now().microsecondsSinceEpoch}:${widget.state.fakeNewsRounds.length}',
          DateTime.now(),
        );
    setState(() {
      result = r;
      saving = true;
      saveMessage = null;
    });
    try {
      final added = widget.state.saveFakeNewsRound(r);
      if (!added) widget.state.retrySave();
      await widget.state.flush();
      if (mounted) setState(() => saveMessage = 'Natija qurilmada saqlandi.');
    } catch (_) {
      if (mounted) {
        setState(
          () => saveMessage = 'Saqlash bajarilmadi. Natija hozir xotirada; qayta urinib ko‘ring.',
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  void lobby() => setState(() {
    round = null;
    result = null;
    saveMessage = null;
  });
  @override
  Widget build(BuildContext context) => PopScope(
    canPop: round == null,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop && !saving) lobby();
    },
    child: Scaffold(
      appBar: AppBar(
        title: const Text('Fake News'),
        leading: IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          icon: const Icon(Icons.arrow_back),
          onPressed: saving
              ? null
              : () {
                  if (round != null) {
                    lobby();
                  } else {
                    Navigator.pop(context);
                  }
                },
        ),
      ),
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: Opacity(
                  opacity: .16,
                  child: Image.asset(
                    'assets/brand/butterflies.png',
                    fit: BoxFit.fill,
                  ),
                ),
              ),
            ),
            SingleChildScrollView(
              key: ValueKey(
                round == null
                    ? 'lobby'
                    : result != null
                    ? 'result'
                    : 'stage-${round!.stage.name}',
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Brand(),
                        const SizedBox(height: 16),
                        const Text(
                          '🛡️ Barcha voqealar, odamlar va manbalar xayoliy. Internet kerak emas.',
                          style: TextStyle(color: Palette.muted, fontSize: 13),
                        ),
                        const SizedBox(height: 18),
                        if (round == null)
                          ...lobbyWidgets()
                        else if (result != null)
                          ...resultWidgets()
                        else
                          ...gameWidgets(),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
  List<Widget> lobbyWidgets() {
    final history = widget.state.fakeNewsRounds;
    return [
      const Text(
        'Dalilni toping. Qaror sizniki!',
        style: TextStyle(
          fontSize: 26,
          fontWeight: FontWeight.w900,
          color: Palette.ink,
        ),
      ),
      const SizedBox(height: 12),
      const Text('1. Rol → 2. Dalil → 3. Qaror'),
      const SizedBox(height: 18),
      for (final role in FakeRole.values)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: option(
            key: ValueKey('role-${role.name}'),
            icon: role.emoji,
            title: role.label,
            detail: role.instruction,
            selected: selectedRole == role,
            onTap: () => setState(() {
              selectedRole = role;
              if (selectedScenario != null &&
                  !ScenarioRepository.byId(selectedScenario!).supports(role)) {
                selectedScenario = null;
              }
            }),
          ),
        ),
      TextButton.icon(
        onPressed: () {
          setState(() {
            selectedRole = FakeRole.values[random.nextInt(3)];
            if (selectedScenario != null &&
                !ScenarioRepository.byId(selectedScenario!)
                    .supports(selectedRole)) {
              selectedScenario = null;
            }
          });
        },
        icon: const Icon(Icons.casino_outlined),
        label: const Text('Tasodifiy rol'),
      ),
      const SizedBox(height: 8),
      DropdownButtonFormField<String>(
        key: ValueKey('scenario-${selectedRole.name}-$selectedScenario'),
        initialValue: selectedScenario ?? 'auto',
        isExpanded: true,
        decoration: const InputDecoration(labelText: 'Vaziyatni tanlash'),
        items: [
          const DropdownMenuItem(
            value: 'auto',
            child: Text('🎲 Boshqa vaziyatni tanla'),
          ),
          for (final s in ScenarioRepository.scenarios.where(
            (s) => s.supports(selectedRole),
          ))
            DropdownMenuItem(
              value: s.id,
              child: Text(
                '${s.icon} ${s.place}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
        onChanged: (v) =>
            setState(() => selectedScenario = v == 'auto' ? null : v),
      ),
      const SizedBox(height: 12),
      Text(
        selectedRole == FakeRole.troll
            ? '9 vaziyatdan 6 tasi Troll uchun mos. Tasdiqlangan 3 xabar Muhbir/Tahlilchida.'
            : '9 ta xayoliy vaziyat mavjud.',
        style: const TextStyle(fontSize: 13, color: Palette.muted),
      ),
      const SizedBox(height: 16),
      FilledButton.icon(
        key: const ValueKey('game-start'),
        onPressed: () => start(),
        icon: const Icon(Icons.play_arrow),
        label: const Text('O‘yinni boshlash'),
      ),
      const Section('Lokal o‘yin natijalari'),
      Text(
        '${history.length} raund • Rekord: ${history.fold<int>(0, (s, r) => max(s, r.score))} • Jami: ${history.fold<int>(0, (s, r) => s + r.score)} o‘yin ochkosi',
      ),
      const Text(
        'O‘yin ochkosi CV reytingiga qo‘shilmaydi.',
        style: TextStyle(fontSize: 13, color: Palette.muted),
      ),
      for (final r in history.reversed.take(5))
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Text(r.role.emoji, style: const TextStyle(fontSize: 24)),
          title: Text(
            '${r.role.label} • ${ScenarioRepository.byId(r.scenarioId).place}',
          ),
          subtitle: Text(r.completedAt.split('T').first),
          trailing: Text('${r.score}/100'),
        ),
    ];
  }

  List<Widget> gameWidgets() {
    final g = round!, s = g.scenario;
    return [
      Text(
        '${g.role.emoji} ${g.role.label} • ${s.place}',
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          color: Palette.blue,
        ),
      ),
      const SizedBox(height: 12),
      LinearProgressIndicator(value: (g.stage.index + 1) / 3),
      const SizedBox(height: 10),
      Text(
        '${g.stage.index + 1}/3 • ${['Vaziyat', 'Dalillar', 'Qaror'][g.stage.index]}',
      ),
      const SizedBox(height: 18),
      if (g.stage != RoundStage.decision || g.role != FakeRole.troll) post(s),
      if (g.stage == RoundStage.situation) ...[
        if (g.role == FakeRole.troll) ...[
          const Section('Qaysi usulni sinaysiz?'),
          const Text(
            'Faqat xayoliy guruh simulyatsiyasi. Hech qanday xabar yuborilmaydi.',
          ),
          for (final t in tactics.entries)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: option(
                key: ValueKey('tactic-${t.key}'),
                icon: t.value.substring(0, t.value.indexOf(' ')),
                title: t.value.substring(t.value.indexOf(' ') + 1),
                detail: switch (t.key) {
                  'vahima' => 'Shoshilinch qo‘rqinchli sarlavha',
                  'sizdirish' => 'Uydirma «maxfiy hujjat» taassuroti',
                  _ => 'Xayoliy qahramon atrofida bahs',
                },
                selected: g.tactic == t.key,
                onTap: () => setState(() => g.chooseTactic(t.key)),
              ),
            ),
        ] else ...[
          ...actors(),
          const Section('Birinchi taassurotingiz?'),
          option(
            key: const ValueKey('first-trust'),
            icon: '👍',
            title: 'Ishonaman',
            detail: 'Xabar haqiqiydek tuyulyapti',
            selected: g.impression == 'trust',
            onTap: () => setState(() => g.chooseImpression('trust')),
          ),
          const SizedBox(height: 10),
          option(
            key: const ValueKey('first-doubt'),
            icon: '🤔',
            title: 'Shubhalanaman',
            detail: 'Avval dalillarni tekshiraman',
            selected: g.impression == 'doubt',
            onTap: () => setState(() => g.chooseImpression('doubt')),
          ),
        ],
      ],
      if (g.stage == RoundStage.evidence) ...[
        if (g.role == FakeRole.troll) ...[
          const Section('Virtual guruh reaksiyasi'),
          Text(
            '${g.audienceReaction}% shartli qiziqish',
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Palette.red,
            ),
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(value: g.audienceReaction / 100),
          const SizedBox(height: 12),
          const Text(
            'Bu oldindan belgilangan o‘yin ko‘rsatkichi; haqiqiy odamlar statistikasi emas.',
          ),
          ...actors(),
          const Text('Endi bu xabarni qanday dalil fosh qilishini toping.'),
        ] else ...[
          Section(
            '${g.role.checkLimit} ta tekshiruv • ${g.role.checkLimit - g.selectedChecks.length} ta qoldi',
          ),
          for (final e in s.evidence)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: option(
                key: ValueKey('check-${e.id}'),
                icon: e.icon,
                title:
                    '${e.label}${g.selectedChecks.contains(e.id) ? ' ✓' : ''}',
                detail: g.selectedChecks.contains(e.id)
                    ? e.detail
                    : e.description,
                selected: g.selectedChecks.contains(e.id),
                onTap:
                    g.selectedChecks.contains(e.id) ||
                        g.selectedChecks.length >= g.role.checkLimit
                    ? null
                    : () => setState(() => g.inspect(e.id)),
              ),
            ),
        ],
      ],
      if (g.stage == RoundStage.decision) ...[
        Section(
          g.role == FakeRole.troll
              ? 'Qaysi dalil bu xabarni fosh qiladi?'
              : 'Yakuniy qaroringiz',
        ),
        if (g.role == FakeRole.troll)
          for (final e in s.evidence)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: option(
                key: ValueKey('decision-${e.id}'),
                icon: e.icon,
                title: e.label,
                detail: e.description,
                selected: g.decision == e.id,
                onTap: () => setState(() => g.chooseDecision(e.id)),
              ),
            )
        else ...[
          for (final e in classifications.entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: option(
                key: ValueKey('decision-${e.key}'),
                icon: switch (e.key) {
                  'real' => '✅',
                  'fake' => '🛑',
                  _ => '🧩',
                },
                title: g.role == FakeRole.muhbir
                    ? switch (e.key) {
                        'real' => 'Tasdiqlab e’lon qilish',
                        'fake' => 'Rad etish',
                        _ => 'Shoshmaslik — kontekst kerak',
                      }
                    : e.value,
                detail: switch (e.key) {
                  'real' => 'Da’vo ishonchli dalil bilan tasdiqlandi',
                  'fake' => 'Asosiy da’vo noto‘g‘ri',
                  _ => 'Muhim kontekst yetishmayapti',
                },
                selected: g.decision == e.key,
                onTap: () => setState(() => g.chooseDecision(e.key)),
              ),
            ),
        ],
      ],
      const SizedBox(height: 18),
      FilledButton.icon(
        key: ValueKey(
          g.stage == RoundStage.decision ? 'game-finish' : 'game-next',
        ),
        onPressed: !g.canContinue || saving
            ? null
            : () {
                if (g.stage == RoundStage.decision) {
                  finish();
                } else {
                  setState(() => g.next());
                }
              },
        icon: Icon(
          g.stage == RoundStage.decision
              ? Icons.flag_outlined
              : Icons.arrow_forward,
        ),
        label: Text(
          g.stage == RoundStage.decision
              ? 'Natijani ko‘rish'
              : g.stage == RoundStage.situation
              ? (g.role == FakeRole.troll
                    ? 'Virtual reaksiyani ko‘rish'
                    : 'Dalillarni ko‘rish')
              : (g.role == FakeRole.troll
                    ? 'Tekshiruvga o‘tish'
                    : 'Qaror qabul qilish'),
        ),
      ),
    ];
  }

  Widget post(FakeScenario s) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${s.channel} • O‘YIN KANALI',
            style: const TextStyle(
              fontSize: 12,
              color: Palette.muted,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Text(s.icon, style: const TextStyle(fontSize: 52)),
          const SizedBox(height: 12),
          Text(
            s.headline,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: Palette.ink,
            ),
          ),
          const SizedBox(height: 12),
          Text(s.caption),
        ],
      ),
    ),
  );
  List<Widget> actors() => [
    const Section('Virtual guruh'),
    for (final a in [
      ('👩🏻', 'Madina', 'Biror rasmiy tasdiq bormi?'),
      ('🧑🏽', 'Jasur', 'Sarlavha juda shov-shuvli-ku!'),
      ('👩🏽‍💻', 'Dilnoza', 'Manbaning asl sahifasini topish kerak.'),
    ])
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Text(a.$1, style: const TextStyle(fontSize: 26)),
        title: Text(a.$2),
        subtitle: Text(a.$3),
      ),
  ];
  List<Widget> resultWidgets() {
    final r = result!, s = round!.scenario;
    return [
      Card(
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            children: [
              Text(
                r.score >= 75 ? '🏆' : '🔁',
                style: const TextStyle(fontSize: 52),
              ),
              Text(
                '${r.score} / 100',
                style: const TextStyle(
                  fontSize: 40,
                  fontWeight: FontWeight.w900,
                  color: Palette.ink,
                ),
              ),
              const Text('FAKE NEWS O‘YIN OCHKOSI'),
              Text('${r.role.emoji} ${r.role.label} • ${s.place}'),
              const SizedBox(height: 8),
              Text(
                r.score >= 75
                    ? 'Zo‘r yurish!'
                    : 'Yana bir qadam — dalilni solishtiring.',
              ),
            ],
          ),
        ),
      ),
      const Text(
        'Bu ochko faqat o‘yinga tegishli. CV reytingiga qo‘shilmadi.',
        style: TextStyle(color: Palette.muted, fontSize: 13),
      ),
      Section('Ssenariy bo‘yicha: ${classifications[s.truth]}'),
      Text(s.explanation),
      const Section('Sizning qaroringiz'),
      Text(
        r.role == FakeRole.troll
            ? 'Usul: ${tactics[r.tactic]}\nTekshiruv: ${s.check(r.decision).label}'
            : '${classifications[r.decision]} • ${r.correct ? 'Asosli xulosa' : 'Dalillarni yana solishtiring'}',
      ),
      for (final id in r.checks)
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Text(s.check(id).icon),
          title: Text(s.check(id).label),
          subtitle: Text(s.check(id).detail),
        ),
      const Section('Bir qadam bilim'),
      if (r.errors.isEmpty)
        const Text('Kuchli manba va qaroringiz mos keldi.')
      else
        for (final error in r.errors)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              '• ${switch (error) {
                'wrong-classification' => 'Yakuniy tasnif ssenariydagi dalilga mos kelmadi.',
                'unsupported-source' => 'Ulashishlar va izohlar tasdiq o‘rnini bosmaydi.',
                'initial-unverified-trust' => 'Dastlabki ishonchni dalil bilan tekshirish zarur.',
                'missed-debunk-source' => 'Fosh qilish uchun kuchli birlamchi dalilni tanlang.',
                _ => 'Usul bu vaziyatdagi asosiy manipulyatsiyaga mos kelmadi.',
              }}',
            ),
          ),
      const SizedBox(height: 16),
      if (saving) const LinearProgressIndicator(),
      if (saveMessage != null) Text(saveMessage!),
      if (saveMessage?.startsWith('Saqlash bajarilmadi') == true)
        TextButton(
          onPressed: saving ? null : finish,
          child: const Text('Saqlashga qayta urinish'),
        ),
      const SizedBox(height: 12),
      FilledButton.icon(
        key: const ValueKey('game-replay'),
        onPressed: saving ? null : () => start(replay: true),
        icon: const Icon(Icons.replay),
        label: const Text('Qayta o‘ynash • boshqa vaziyat'),
      ),
      TextButton.icon(
        onPressed: saving
            ? null
            : () => openPage(
                context,
                MiniLessonPage(state: widget.state, lessonId: 'lesson-source'),
              ),
        icon: const Icon(Icons.menu_book_outlined),
        label: const Text('Mos bepul dars: Manbani tekshirish'),
      ),
      OutlinedButton(
        onPressed: saving ? null : lobby,
        child: const Text('Rolni almashtirish'),
      ),
      TextButton.icon(
        key: const ValueKey('game-home'),
        onPressed: saving ? null : () => Navigator.pop(context),
        icon: const Icon(Icons.home_outlined),
        label: const Text('Bosh sahifaga qaytish'),
      ),
    ];
  }

  Widget option({
    Key? key,
    required String icon,
    required String title,
    required String detail,
    required bool selected,
    required VoidCallback? onTap,
  }) => OutlinedButton(
    key: key,
    onPressed: onTap,
    style: OutlinedButton.styleFrom(
      backgroundColor: selected
          ? const Color(0xffDDEBFF)
          : Colors.white.withValues(alpha: .94),
      padding: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
    child: Row(
      children: [
        Text(icon, style: const TextStyle(fontSize: 28)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: Palette.ink,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                detail,
                style: const TextStyle(fontSize: 13, color: Palette.muted),
              ),
            ],
          ),
        ),
        if (selected)
          const Padding(
            padding: EdgeInsets.only(left: 8),
            child: Icon(Icons.check_circle, color: Palette.blue),
          ),
      ],
    ),
  );
}
