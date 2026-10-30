import 'admission/page.dart';
import 'core_step.dart';

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/catalog.dart';
import '../ui/design.dart';
import '../pages/tools.dart';
import 'learning.dart';
import 'ranking.dart';
import 'workshop.dart';
import 'notiqlik/session.dart';

class EcosystemHome extends StatefulWidget {
  final DemoState state;
  final VoidCallback onCourses, onMedia, onProfile;
  const EcosystemHome({
    super.key,
    required this.state,
    required this.onCourses,
    required this.onMedia,
    required this.onProfile,
  });
  @override
  State<EcosystemHome> createState() => _EcosystemHomeState();
}

class _EcosystemHomeState extends State<EcosystemHome> {
  final controller = PageController(viewportFraction: .9);
  int current = 0;
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fill(
        child: IgnorePointer(
          child: Opacity(
            opacity: .33,
            child: Image.asset(
              'assets/brand/butterflies.png',
              fit: BoxFit.fill,
            ),
          ),
        ),
      ),
      SingleChildScrollView(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 920),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        const Expanded(child: Brand()),
                        IconButton(
                          tooltip: 'Profilni ochish',
                          onPressed: widget.onProfile,
                          icon: const Icon(
                            Icons.account_circle_outlined,
                            color: Palette.blue,
                            size: 32,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: WorkshopQuickServices(
                      onWorkshop: _openWorkshop,
                      onCourses: widget.onCourses,
                      onCv: () =>
                          openPage(context, CvPage(state: widget.state)),
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: AdmissionHomeCard(),
                  ),
                  LayoutBuilder(
                    builder: (context, c) {
                      final scale = MediaQuery.textScalerOf(context).scale(1);
                      return SizedBox(
                        height:
                            math.max(430, math.min(c.maxWidth * .96, 560)) *
                            scale,
                        child: PageView(
                          controller: controller,
                          padEnds: false,
                          onPageChanged: (i) => setState(() => current = i),
                          children: [
                            _hero(
                              'Kunlik testlar',
                              'Yana bir qadam.',
                              'Har kuni 5 ta savol. Natijangizga mos bepul dars bilan bilimingizni mustahkamlang.',
                              'Testni boshlash',
                              const Color(0xffFFE545),
                              Icons.menu_book_rounded,
                              () => openPage(
                                context,
                                DailyTestPage(state: widget.state),
                              ),
                            ),
                            _hero(
                              'Fake News',
                              'Dalilni toping',
                              'O‘quv simulyatsiyasi: xabarni tekshirishni mashq qiling.',
                              'O‘yinni boshlash',
                              const Color(0xffFADAE4),
                              Icons.newspaper_rounded,
                              () => openPage(
                                context,
                                FakeNewsPage(state: widget.state),
                              ),
                            ),
                            _hero(
                              'CV',
                              'Professional hikoyangiz',
                              'Ko‘nikma, tajriba va rivojlanishingizni bitta hujjatda jamlang.',
                              'CV yaratish',
                              const Color(0xffDAEFE8),
                              Icons.description_outlined,
                              () => openPage(
                                context,
                                CvPage(state: widget.state),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      3,
                      (i) => Padding(
                        padding: const EdgeInsets.all(5),
                        child: Semantics(
                          label: 'Karta ${i + 1} / 3',
                          selected: i == current,
                          child: InkWell(
                            onTap: () => controller.animateToPage(
                              i,
                              duration: const Duration(milliseconds: 280),
                              curve: Curves.easeOut,
                            ),
                            child: Container(
                              width: i == current ? 22 : 9,
                              height: 9,
                              decoration: BoxDecoration(
                                color: i == current
                                    ? Palette.ink
                                    : const Color(0xffD8DCE5),
                                borderRadius: BorderRadius.circular(20),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: ListenableBuilder(
                      listenable: widget.state,
                      builder: (context, _) => Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const DemoLabel(),
                          const SizedBox(height: 12),
                          TodayStep(state: widget.state),
                          const Section('TOP-5 • namunaviy reyting'),
                          const Text(
                            'Bu namuna akkauntlar. Haqiqiy server reytingi yo‘q.',
                          ),
                          for (final p in demoRanking)
                            ListTile(
                              leading: Text(
                                '#${p.rank}',
                                style: const TextStyle(
                                  color: Palette.blue,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              title: Text('@${p.nickname}'),
                              subtitle: Text(p.level),
                              trailing: Text('${p.score} / 100'),
                              onTap: () => openPage(
                                context,
                                PublicAccountPage(profile: p),
                              ),
                            ),
                          TextButton(
                            onPressed: () => openPage(
                              context,
                              RankingBoard(state: widget.state),
                            ),
                            child: const Text(
                              'To‘liq reyting va ko‘rinish sozlamalari',
                            ),
                          ),
                          const Section('Media markazi'),
                          EditorialCard(
                            title: 'Muhim materiallar',
                            subtitle:
                                'Manbalar, reportaj va jurnalistik mas’uliyat.',
                            icon: Icons.newspaper,
                            onTap: widget.onMedia,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ],
  );
  Future<void> _openWorkshop() async {
    final service = await WorkshopFolderOverlay.show(context);
    if (!mounted || service == null) return;
    switch (service) {
      case WorkshopService.analysis:
        widget.state.beginCoreActivity('service-spelling');
        openPage(context, const AnalysisPage());
      case WorkshopService.translation:
        widget.state.beginCoreActivity('service-script');
        openPage(context, const TranslationPage());
      case WorkshopService.teleprompter:
        openPage(
          context,
          NotiqlikHost(state: widget.state, entry: NotiqlikEntry.suflyor),
        );
    }
  }

  Widget _hero(
    String tag,
    String title,
    String description,
    String action,
    Color color,
    IconData icon,
    VoidCallback onTap,
  ) => Padding(
    padding: const EdgeInsets.only(left: 12, right: 2),
    child: Material(
      borderRadius: BorderRadius.circular(28),
      clipBehavior: Clip.antiAlias,
      color: color,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Chip(
                label: Text(tag),
                backgroundColor: Colors.white54,
                side: BorderSide.none,
              ),
              const SizedBox(height: 12),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 30,
                          height: 1.1,
                          fontWeight: FontWeight.w900,
                          color: Palette.ink,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        description,
                        style: const TextStyle(
                          color: Palette.ink,
                          fontSize: 16,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Align(
                        alignment: Alignment.centerRight,
                        child: tag == 'Kunlik testlar'
                            ? Transform.rotate(
                                angle: -.12,
                                child: Container(
                                  width: 135,
                                  height: 145,
                                  padding: const EdgeInsets.all(15),
                                  decoration: BoxDecoration(
                                    color: const Color(0xff9CD7E8),
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                  child: Column(
                                    children: [
                                      const Spacer(),
                                      const FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          'ТЕТРАДЬ',
                                          maxLines: 1,
                                          style: TextStyle(
                                            color: Palette.ink,
                                            fontFamily: 'serif',
                                            letterSpacing: 2,
                                          ),
                                        ),
                                      ),
                                      for (var i = 0; i < 3; i++)
                                        const Padding(
                                          padding: EdgeInsets.only(top: 12),
                                          child: Divider(
                                            height: 1,
                                            color: Palette.muted,
                                          ),
                                        ),
                                      const Spacer(),
                                    ],
                                  ),
                                ),
                              )
                            : Icon(
                                icon,
                                size: 100,
                                color: Palette.blue.withValues(alpha: .6),
                              ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                '←  Surib ko‘ring  →',
                style: TextStyle(fontSize: 12, color: Palette.ink),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: onTap,
                style: FilledButton.styleFrom(
                  backgroundColor: Palette.ink,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 16,
                  ),
                ),
                label: Text(action),
                icon: const Icon(Icons.arrow_forward),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
