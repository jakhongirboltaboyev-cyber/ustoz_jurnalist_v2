import '../pages/courses.dart';
import 'admission/page.dart';
import 'core_step.dart';

import 'admission/daily_feed.dart';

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
                  DailyPeopleFeed(
                    courseDestination: (_) => CoursePage(
                      course: courses.firstWhere(
                        (c) => c.id == 'course-applicant',
                      ),
                      state: widget.state,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Wrap(
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () => openPage(
                            context,
                            FakeNewsPage(state: widget.state),
                          ),
                          icon: const Icon(Icons.newspaper_outlined),
                          label: const Text('Fake News'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () =>
                              openPage(context, CvPage(state: widget.state)),
                          icon: const Icon(Icons.description_outlined),
                          label: const Text('CV yaratish'),
                        ),
                      ],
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
}
