import 'dart:async';

import 'product/config.dart';
import 'product/intro.dart';
import 'product/shell.dart';
import 'features/accounts/page.dart';
import 'features/accounts/link_page.dart';
import 'features/accounts/module_sync.dart';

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
  runApp(const StartupBootstrap());
}

/// Render a real Flutter frame before awaiting plugins or app-private storage.
/// A stalled platform channel must never leave the native logo indefinitely.
class StartupBootstrap extends StatefulWidget {
  final Future<DemoState> Function()? load;
  final Duration timeout;
  const StartupBootstrap({
    super.key,
    this.load,
    this.timeout = const Duration(seconds: 15),
  });
  @override
  State<StartupBootstrap> createState() => _StartupBootstrapState();
}

class _StartupBootstrapState extends State<StartupBootstrap> {
  DemoState? state;
  AccountController? accounts;
  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<DemoState> _local() async {
    final restored = await DemoState.restore(await FileRepository.open());
    await captureExistingModules(restored, 'guest-local', localOnly: true);
    return restored;
  }

  Future<void> _load() async {
    DemoState restored;
    try {
      restored = await (widget.load?.call() ?? _local()).timeout(
        widget.timeout,
      );
    } catch (_) {
      restored = DemoState()
        ..readOnly = true
        ..saveError = 'Lokal xotira ochilmadi. Asl ma’lumotlar o‘zgartirilmadi. Hozirgi natijalar faqat ushbu sessiyada.';
    }
    if (!mounted) {
      restored.dispose();
      return;
    }
    final controller = AccountController(restored);
    setState(() {
      state = restored;
      accounts = controller;
    });
    unawaited(controller.initialize().catchError((Object _) {}));
  }

  @override
  void dispose() {
    accounts?.dispose();
    state?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = accounts;
    if (c == null) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: appTheme(),
        home: Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Brand(),
                  const SizedBox(height: 24),
                  const CircularProgressIndicator(),
                  const SizedBox(height: 16),
                  Text(
                    'Ilova ochilmoqda…',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) => AccountScope(
        controller: c,
        child: UstozApp(state: c.active),
      ),
    );
  }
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
    key: ObjectKey(active),
    title: 'Ustoz jurnalist',
    debugShowCheckedModeBanner: false,
    navigatorObservers: telegramNavigationObservers(),
    builder: (context, child) => JourneyHost(
      key: ObjectKey(active),
      state: active,
      child: ProductScope(
        limited:
            productVariant == ProductVariant.miniApp ||
            (offline && AccountScope.of(context)?.accountActive != true),
        child: telegramSafeArea(context, child ?? const SizedBox.shrink()),
      ),
    ),
    theme: appTheme(),
    // Unknown legacy/deep links never instantiate a feature screen.
    onGenerateRoute: (settings) {
      final uri = Uri.tryParse(settings.name ?? '');
      final parts = uri?.pathSegments ?? const <String>[];
      String? id;
      if (parts.length == 2 && ['account-link', 'link'].contains(parts.first)) {
        id = parts.last;
      }
      if (uri?.scheme == 'ustozjurnalist' &&
          uri?.host == 'link' &&
          parts.length == 1) {
        id = parts.first;
      }
      if (id != null && RegExp(r'^[A-Za-z0-9_-]{32,64}$').hasMatch(id)) {
        return MaterialPageRoute<void>(
          builder: (_) => LinkOfferPage(requestId: id!),
        );
      }
      return MaterialPageRoute<void>(
        builder: (_) =>
            const Scaffold(body: Center(child: Text('Bu manzil mavjud emas.'))),
      );
    },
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
            (!c.signedIn || !c.bound) &&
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
            (offline && c?.accountActive != true);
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
