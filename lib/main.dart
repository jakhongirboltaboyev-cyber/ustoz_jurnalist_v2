import 'dart:async';

import 'product/config.dart';
import 'product/intro.dart';
import 'product/shell.dart';
import 'features/accounts/page.dart';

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
        child: UstozApp(state: accounts.active),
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
  late final owned = DemoState();
  DemoState get active => widget.state ?? owned;
  bool introDone = false, offline = false;
  @override
  void dispose() {
    owned.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Ustoz jurnalist',
    debugShowCheckedModeBanner: false,
    navigatorObservers: telegramNavigationObservers(),
    builder: (context, child) => JourneyHost(
      key: ObjectKey(active),
      state: active,
      child: ProductScope(
        limited: productVariant == ProductVariant.miniApp || offline,
        child: telegramSafeArea(context, child ?? const SizedBox.shrink()),
      ),
    ),
    theme: appTheme(),
    // Unknown legacy/deep links never instantiate a feature screen.
    onGenerateRoute: (_) => MaterialPageRoute<void>(
      builder: (_) =>
          const Scaffold(body: Center(child: Text('Bu manzil mavjud emas.'))),
    ),
    home: Builder(
      builder: (context) {
        final c = AccountScope.of(context);
        if (c != null && !introDone) {
          return BrandIntro(onDone: () => setState(() => introDone = true));
        }
        if (c != null && !c.initialized) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (productVariant == ProductVariant.store &&
            c != null &&
            !c.signedIn &&
            !offline) {
          return Scaffold(
            body: SafeArea(
              child: Column(
                children: [
                  Expanded(child: AccountPage(controller: c)),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: TextButton(
                      onPressed: () => setState(() => offline = true),
                      child: const Text('Akkauntsiz til vositalari va darslar'),
                    ),
                  ),
                ],
              ),
            ),
          );
        }
        final limited =
            productVariant == ProductVariant.miniApp ||
            (offline && c?.signedIn != true);
        return ProductScope(
          limited: limited,
          child: limited
              ? LimitedShell(key: ObjectKey(active), state: active)
              : AppShell(key: ObjectKey(active), state: active),
        );
      },
    ),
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
  Widget build(BuildContext context) => ProductScope.limitedOf(context)
      ? LimitedShell(state: state)
      : Scaffold(
          body: SafeArea(
            child: Column(
              children: [
                ListenableBuilder(
                  listenable: state,
                  builder: (context, _) =>
                      state.saveError == null && state.recoveryNotice == null
                      ? const SizedBox.shrink()
                      : MaterialBanner(
                          content: Text(
                            state.saveError ?? state.recoveryNotice!,
                          ),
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
