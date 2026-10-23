import 'dart:math';

import 'package:flutter/material.dart';

import '../../data/catalog.dart';
import '../../ui/design.dart';
import 'engine.dart';
import 'scenarios.dart';
import 'solo.dart';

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
  FakeRole role = FakeRole.muhbir;
  SoloGame? game;
  bool busy = false;
  String? error;
  @override
  void initState() {
    super.initState();
    game = widget.state.soloSession;
    if (game != null) role = game!.role;
  }

  Future<void> action(String kind, [String? value]) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      if (kind == 'new') {
        final random = Random();
        final scenario =
            widget.initialScenarioId ??
            ScenarioRepository
                .scenarios[random.nextInt(ScenarioRepository.scenarios.length)]
                .id;
        game = SoloGame(
          seed: random.nextInt(1 << 30),
          role: role,
          scenarioId: scenario,
        );
        game!.coreSessionId = widget.state.beginCoreActivity(
          'fake-news:$scenario',
        );
      } else {
        game!.act(kind, value);
      }
      if (game!.finished) {
        final now = DateTime.now();
        widget.state.saveSoloRecord(
          SoloRecord(
            '${widget.state.userId}:solo:${game!.seed}:${now.microsecondsSinceEpoch}',
            now.toIso8601String(),
            game!,
          ),
        );
      } else {
        widget.state.saveSoloSession(game);
      }
      await widget.state.flush();
      error = null;
    } catch (e) {
      error = 'Saqlash bajarilmadi. Qayta urinib ko‘ring.';
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> retry() async {
    setState(() => busy = true);
    try {
      widget.state.retrySave();
      await widget.state.flush();
      error = null;
    } catch (_) {
      error = 'Saqlash bajarilmadi. Qurilma xotirasini tekshiring.';
    }
    if (mounted) setState(() => busy = false);
  }

  String get background => switch (game?.stage) {
    SoloStage.newsroom => 'bg_news_board',
    SoloStage.investigation => 'bg_investigation',
    SoloStage.court => 'bg_court',
    SoloStage.result => 'bg_result',
    _ => 'bg_game_home',
  };
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Fake News • SOLO'),
      actions: [
        IconButton(
          tooltip: 'Ustoz jurnalistga qaytish',
          onPressed: busy ? null : () => Navigator.pop(context),
          icon: const Icon(Icons.home_outlined),
        ),
      ],
    ),
    body: SafeArea(
      child: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/fake_news/02_backgrounds/$background.webp',
              fit: BoxFit.cover,
            ),
          ),
          Positioned.fill(
            child: ColoredBox(
              color: const Color(0xff07182b).withValues(alpha: .78),
            ),
          ),
          SingleChildScrollView(
            key: ValueKey(game?.stage.name ?? "lobby"),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Image.asset(
                        'assets/fake_news/01_brand/fake_news_wordmark.png',
                        height: 55,
                        fit: BoxFit.contain,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Yana bir qadam.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white70),
                      ),
                      const SizedBox(height: 16),
                      if (game == null) ...lobby() else ...match(),
                      if (busy) const LinearProgressIndicator(),
                      if (error != null)
                        panel([
                          Text(error!),
                          TextButton(
                            onPressed: busy ? null : retry,
                            child: const Text('Qayta saqlash'),
                          ),
                        ]),
                      const SizedBox(height: 16),
                      const Text(
                        'Barcha voqealar va ismlar xayoliy. Internet kerak emas. O‘yin CV reytingiga ball bermaydi.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
  Widget panel(List<Widget> children) => Card(
    color: const Color(0xfff4f7fc),
    margin: const EdgeInsets.only(bottom: 14),
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    ),
  );
  Widget title(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 23,
        fontWeight: FontWeight.w900,
        color: Palette.ink,
      ),
    ),
  );
  Widget button(String key, String text, IconData icon, VoidCallback? fn) =>
      Padding(
        padding: const EdgeInsets.only(top: 10, bottom: 4),
        child: FilledButton.icon(
          key: ValueKey(key),
          onPressed: busy ? null : fn,
          icon: Icon(icon),
          label: Text(text),
        ),
      );
  List<Widget> lobby() => [
    panel([
      title('Troll oramizda!'),
      const Text(
        '1 foydalanuvchi + 5 lokal bot. Dalil toping, xabar tayyorlang, tergov qiling va sudda ovoz bering.',
      ),
      const SizedBox(height: 12),
      const Text(
        '🛡️ 4 ovoz bilan gumondor fosh etiladi. Teng ovoz yoki 4 tadan kam — Troll g‘alabasi.',
      ),
    ]),
    panel([
      title('Yashirin rolingizni tanlang'),
      for (final r in FakeRole.values)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: OutlinedButton(
            key: ValueKey('role-${r.name}'),
            style: OutlinedButton.styleFrom(
              backgroundColor: role == r
                  ? const Color(0xffdceaff)
                  : Colors.white,
              padding: const EdgeInsets.all(12),
            ),
            onPressed: () => setState(() => role = r),
            child: Row(
              children: [
                Image.asset(
                  'assets/fake_news/03_characters/avatar_${r.name}.png',
                  width: 58,
                  height: 58,
                  fit: BoxFit.contain,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        r.label,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                      Text(switch (r) {
                        FakeRole.muhbir => 'Asl manbadan xabar tayyorlang.',
                        FakeRole.tahlilchi =>
                          'Ko‘proq dalilni tekshiring va solishtiring.',
                        FakeRole.troll =>
                          'Xayoliy xabarni buzing, suddan qutuling.',
                      }, style: const TextStyle(fontSize: 13)),
                    ],
                  ),
                ),
                if (role == r) const Icon(Icons.check_circle),
              ],
            ),
          ),
        ),
      button(
        'game-start',
        'SOLO o‘yinni boshlash',
        Icons.play_arrow,
        () => action('new'),
      ),
    ]),
    panel([
      title('Lokal xotira'),
      Text(
        '${widget.state.soloRecords.length} yangi o‘yin • ${widget.state.fakeNewsRounds.length} eski natija arxivda',
      ),
      for (final r in widget.state.soloRecords.reversed.take(3))
        Text(
          '${r.game.role.label} • ${r.game.won ? "G‘alaba" : "Mag‘lubiyat"} • ${r.completedAt.split("T").first}',
        ),
    ]),
  ];
  List<Widget> match() {
    final g = game!;
    return [
      panel([
        Text(
          '${g.role.emoji} Siz — ${g.role.label}',
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        Text(
          '${g.stage.index + 1}/5 • ${['Rol va jamoa', 'Axborot maydoni', 'Tergov', 'Sud', 'Natija'][g.stage.index]}',
        ),
        const SizedBox(height: 10),
        LinearProgressIndicator(value: (g.stage.index + 1) / 5),
      ]),
      if (g.stage == SoloStage.briefing)
        panel([
          Image.asset(
            'assets/fake_news/03_characters/${g.role.name}.png',
            height: 210,
            fit: BoxFit.contain,
          ),
          title('6 ishtirokchi tayyor'),
          const Text(
            '3 Muhbir • 2 Tahlilchi • 1 Troll. Boshqalarning roli faqat natijada ochiladi.',
          ),
          Wrap(
            spacing: 8,
            children: [
              for (var i = 0; i < 6; i++)
                Chip(
                  avatar: Icon(
                    i == 0 ? Icons.person : Icons.smart_toy_outlined,
                    size: 18,
                  ),
                  label: Text(SoloGame.names[i]),
                ),
            ],
          ),
          button(
            'game-next',
            'Davom etish',
            Icons.arrow_forward,
            () => action('start'),
          ),
        ]),
      if (g.stage == SoloStage.newsroom) ...[
        panel([
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.asset(
              'assets/fake_news/07_news/soxta_xabar_monitori_namuna.webp',
              height: 120,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(height: 12),
          title(g.scenario.headline),
          Text(g.scenario.caption),
          const Text(
            'XAYOLIY O‘YIN XABARI',
            style: TextStyle(fontSize: 11, color: Palette.red),
          ),
        ]),
        panel([
          title('Dalillar • ${g.checked.length}/${g.checkLimit}'),
          for (final id in g.clueIds)
            button(
              'check-$id',
              '${g.checked.contains(id) ? "✓ " : ""}${g.clueTitle(id)}',
              Icons.search,
              g.checked.contains(id) || g.checked.length >= g.checkLimit
                  ? null
                  : () => action('inspect', id),
            ),
          for (final c in g.visibleClues)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.fact_check_outlined),
              title: Text(c.title),
              subtitle: Text(c.text),
            ),
        ]),
        panel([
          title(
            g.role == FakeRole.troll ? 'Axborotni buzish' : 'Xabar tayyorlash',
          ),
          for (final entry
              in (g.role == FakeRole.troll ? tactics : classifications).entries)
            button(
              'prepare-${entry.key}',
              '${(g.article == entry.key || g.tactic == entry.key) ? "✓ " : ""}${entry.value}',
              g.role == FakeRole.troll ? Icons.masks : Icons.edit_note,
              () => action('prepare', entry.key),
            ),
          const SizedBox(height: 8),
          const Text('Tanlangan birinchi dalil jamoaga e’lon qilinadi.'),
          button(
            'game-publish',
            'Dalilni ulashish va tergov',
            Icons.send,
            g.checked.isEmpty ||
                    (g.role == FakeRole.troll
                        ? g.tactic == null
                        : g.article == null)
                ? null
                : () => action('publish', g.checked.first),
          ),
        ]),
      ],
      if (g.stage == SoloStage.investigation) ...[
        panel([
          title('Tayyorlangan xabar'),
          Text(g.publication),
          const SizedBox(height: 14),
          title('Jamoa kuzatuvlari'),
          for (final message in g.messages)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text('💬 $message'),
            ),
          for (final c in g.publicClues)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.description_outlined),
              title: Text(c.title),
              subtitle: Text(c.text),
            ),
        ]),
        panel([
          title('Bir ishtirokchini tekshiring'),
          const Text(
            'Imzolangan tahrir izini so‘rang. Dalil topilmagani aybsizlik kafolati emas.',
          ),
          for (var i = 1; i < 6; i++)
            button(
              'investigate-$i',
              SoloGame.names[i],
              Icons.person_search,
              g.checkedPerson != null
                  ? null
                  : () => action('investigate', '$i'),
            ),
          button(
            'game-court',
            'Sudga o‘tish',
            Icons.gavel,
            g.checkedPerson == null ? null : () => action('court'),
          ),
        ]),
      ],
      if (g.stage == SoloStage.court)
        panel([
          title('Troll kim?'),
          const Text(
            'Faqat bitta ishtirokchini tanlang. 6 ovozdan kamida 4 tasi kerak. Botlar o‘z tekshiruvlari va ochiq dalillar bilan ovoz beradi.',
          ),
          for (final c in g.publicClues)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text('📄 ${c.text}'),
            ),
          for (var i = 1; i < 6; i++)
            button(
              'vote-$i',
              '${SoloGame.names[i]}ga ovoz',
              Icons.how_to_vote,
              () => action('vote', '$i'),
            ),
        ]),
      if (g.finished) ...[
        panel([
          Image.asset(
            'assets/fake_news/03_characters/avatar_${g.won ? g.role.name : "troll"}.png',
            height: 100,
          ),
          title(g.won ? '🏆 G‘alaba!' : '🔁 Mag‘lubiyat'),
          Text(
            g.journalistsWon
                ? 'Jurnalistlar Trollni fosh qildi.'
                : g.convicted == null
                ? 'Troll suddan qutuldi. Yetarli ovoz to‘planmadi.'
                : 'Aybsiz ishtirokchi hukm qilindi. Troll suddan qutuldi.',
          ),
          Text(
            'Hukm: ${g.convicted == null ? "Ko‘pchilik yo‘q" : SoloGame.names[g.convicted!]}',
          ),
          const SizedBox(height: 8),
          Text('Troll: ${SoloGame.names[g.troll]}'),
          for (var i = 0; i < 6; i++)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: Icon(i == 0 ? Icons.person : Icons.smart_toy_outlined),
              title: Text('${SoloGame.names[i]} — ${g.revealedRole(i).label}'),
              subtitle: Text('Ovoz: ${SoloGame.names[g.votes[i]!]}'),
              trailing: Text(
                '${g.votes.values.where((v) => v == i).length} ovoz',
              ),
            ),
        ]),
        panel([
          title('Nimani o‘rgandik?'),
          Text(g.scenario.explanation),
          const SizedBox(height: 10),
          const Text(
            'Shubha — hukm emas. Asl manba, kontekst va imzolangan tahrir izini solishtiring.',
          ),
          Text('O‘yin ochkosi: ${g.score}/100. CV ballari o‘zgarmadi.'),
          Text(
            error == null
                ? 'Natija qurilmada saqlandi.'
                : 'Natija xotirada, saqlashni qayta bajaring.',
          ),
          button('game-replay', 'Qayta o‘ynash', Icons.replay, () {
            role = g.role;
            action('new');
          }),
          button(
            'game-roles',
            'Rolni almashtirish',
            Icons.people,
            () => setState(() => game = null),
          ),
          button(
            'game-home',
            'Ustoz jurnalistga qaytish',
            Icons.home,
            () => Navigator.pop(context),
          ),
        ]),
      ],
    ];
  }
}
