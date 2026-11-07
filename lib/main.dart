import 'dart:async';

import 'core/journey/scope.dart';
import 'features/accounts/service.dart';
import 'features/telegram/navigation.dart';

import 'package:flutter/material.dart';

import 'data/catalog.dart';
import 'pages/courses.dart';
import 'pages/media_profile.dart';
import 'features/home.dart';
import 'repositories/local_repository.dart';
import 'ui/design.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  PaintingBinding.instance.imageCache.maximumSizeBytes = 12 * 1024 * 1024;
  PaintingBinding.instance.imageCache.maximumSize = 24;
  DemoState state;
  try {
    state = await DemoState.restore(await FileRepository.open());
  } catch (_) {
    state = DemoState();
    state.saveError =
        'Lokal saqlash ochilmadi. Natijalar faqat ushbu sessiyada.';
    state.readOnly = true;
  }
  final accounts = AccountController(state);
  runApp(
    ListenableBuilder(
      listenable: accounts,
      builder: (context, _) => AccountScope(
        controller: accounts,
        child: UstozApp(
          key: ObjectKey(accounts.active),
          state: accounts.active,
        ),
      ),
    ),
  );
  // Account restoration may need a server; guest tools and the local core open first.
  unawaited(
    accounts.initialize().catchError((Object _) {
      /* Guest remains available. */
    }),
  );
}

class UstozApp extends StatefulWidget {
  final DemoState? state;
  const UstozApp({super.key, this.state});
  @override
  State<UstozApp> createState() => _UstozAppState();
}

class _UstozAppState extends State<UstozApp> {
  late final active = widget.state ?? DemoState();
  @override
  void dispose() {
    if (widget.state == null) active.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Ustoz jurnalist',
    debugShowCheckedModeBanner: false,
    navigatorObservers: telegramNavigationObservers(),
    builder: (context, child) => JourneyHost(
      state: active,
      child: telegramSafeArea(context, child ?? const SizedBox.shrink()),
    ),
    theme: appTheme(),
    home: AppShell(state: active),
  );
}

class AppShell extends StatefulWidget {
  final DemoState? state;
  const AppShell({super.key, this.state});
  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  late final state = widget.state ?? DemoState();
  int index = 0;
  @override
  void initState() {
    super.initState();
    state.startCoreSession();
  }

  @override
  void dispose() {
    if (widget.state == null) {
      state.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Column(
        children: [
          ListenableBuilder(
            listenable: state,
            builder: (context, _) =>
                state.saveError == null && state.recoveryNotice == null
                ? const SizedBox.shrink()
                : MaterialBanner(
                    content: Text(state.saveError ?? state.recoveryNotice!),
                    actions: [
                      TextButton(
                        onPressed: state.saveError == null
                            ? state.acknowledgeRecovery
                            : state.readOnly
                            ? null
                            : state.retrySave,
                        child: Text(
                          state.saveError == null
                              ? 'Tushunarli'
                              : 'Qayta saqlash',
                        ),
                      ),
                    ],
                  ),
          ),
          Expanded(
            child: IndexedStack(
              index: index,
              children: [
                EcosystemHome(
                  state: state,
                  onCourses: () => setState(() => index = 1),
                  onMedia: () => setState(() => index = 2),
                  onProfile: () => setState(() => index = 4),
                ),
                CoursesPage(state: state),
                MediaPage(state: state),
                CommunityPage(state: state, active: index == 3),
                ProfilePage(state: state),
              ],
            ),
          ),
        ],
      ),
    ),
    bottomNavigationBar: NavigationBar(
      selectedIndex: index,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      onDestinationSelected: (value) => setState(() => index = value),
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home, color: Palette.red),
          label: 'Bosh sahifa',
        ),
        NavigationDestination(
          icon: Icon(Icons.menu_book_outlined),
          label: 'Kurslar',
        ),
        NavigationDestination(
          icon: Icon(Icons.newspaper_outlined),
          label: 'Media',
        ),
        NavigationDestination(
          icon: Icon(Icons.forum_outlined),
          label: 'Hamjamiyat',
        ),
        NavigationDestination(
          icon: Icon(Icons.person_outline),
          label: 'Profil',
        ),
      ],
    ),
  );
}
