import 'package:flutter/material.dart';

import '../data/catalog.dart';
import '../features/accounts/page.dart';
import '../features/accounts/service.dart';
import '../features/workshop.dart';
import '../features/notiqlik/session.dart';
import '../features/pr/page.dart';
import '../pages/courses.dart';
import '../pages/tools.dart';
import '../ui/design.dart';

/// Shared public/offline tools. No CV shortcut, home feed or profile tab.
class LimitedShell extends StatefulWidget {
  final DemoState state;
  const LimitedShell({super.key, required this.state});
  @override
  State<LimitedShell> createState() => _LimitedShellState();
}

class _LimitedShellState extends State<LimitedShell> {
  int index = 0;
  void openTool(WorkshopService service) {
    openPage(context, switch (service) {
      WorkshopService.analysis => const AnalysisPage(),
      WorkshopService.translation => const TranslationPage(),
      WorkshopService.teleprompter => NotiqlikHost(
        state: widget.state,
        entry: NotiqlikEntry.suflyor,
      ),
      WorkshopService.pr => PrPage(state: widget.state),
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Ustoz jurnalist'),
      actions: [
        if (AccountScope.of(context) case final c?)
          IconButton(
            tooltip: 'Kirish va maxfiylik',
            icon: const Icon(Icons.manage_accounts_outlined),
            onPressed: () => openPage(context, AccountPage(controller: c)),
          ),
      ],
    ),
    body: SafeArea(
      child: index == 1
          ? CoursesPage(state: widget.state)
          : Content(
              children: [
                const Brand(),
                const SizedBox(height: 24),
                const Section('Ustaxona'),
                for (final service in WorkshopService.values)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: WorkshopServiceTile(
                      service: service,
                      onTap: () => openTool(service),
                    ),
                  ),
              ],
            ),
    ),
    bottomNavigationBar: NavigationBar(
      selectedIndex: index,
      onDestinationSelected: (v) => setState(() => index = v),
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.home_repair_service_outlined),
          label: 'Ustaxona',
        ),
        NavigationDestination(
          icon: Icon(Icons.menu_book_outlined),
          label: 'Kurslar',
        ),
      ],
    ),
  );
}
