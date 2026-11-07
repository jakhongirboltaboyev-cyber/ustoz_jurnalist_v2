import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ustoz_jurnalist/product/config.dart';
import 'package:ustoz_jurnalist/main.dart';
import 'package:ustoz_jurnalist/features/accounts/service.dart';
import 'package:ustoz_jurnalist/features/accounts/page.dart';
import 'package:ustoz_jurnalist/product/intro.dart';
import 'package:ustoz_jurnalist/product/shell.dart';
import 'package:ustoz_jurnalist/data/catalog.dart';
import 'package:ustoz_jurnalist/features/community/page.dart';
import 'package:ustoz_jurnalist/pages/media_profile.dart';
import 'package:ustoz_jurnalist/pages/tools.dart';
import 'package:ustoz_jurnalist/ui/design.dart';

void main() {
  test(
    'Build variants are explicit and invalid configuration fails closed',
    () {
      expect(parseProductVariant('miniapp'), ProductVariant.miniApp);
      expect(parseProductVariant('store'), ProductVariant.store);
      expect(() => parseProductVariant('tablet'), throwsStateError);
    },
  );
  test(
    'Limited routes deny shared sensitive pages but keep language tools',
    () {
      final state = DemoState();
      for (final p in <Widget>[
        CvPage(state: state),
        ProfilePage(state: state),
        PortfolioPage(state: state),
        const RatingPage(),
        MediaPage(state: state),
        CommunityPage(state: state),
      ]) {
        expect(limitedPageAllowed(p), isFalse, reason: '$p');
      }
      expect(limitedPageAllowed(const AnalysisPage()), isTrue);
      expect(limitedPageAllowed(const TranslationPage()), isTrue);
      state.dispose();
    },
  );
  testWidgets('Mini App has exactly two destinations and no CV shortcut', (
    t,
  ) async {
    final state = DemoState();
    await t.pumpWidget(
      MaterialApp(
        theme: appTheme(),
        home: ProductScope(limited: true, child: LimitedShell(state: state)),
      ),
    );
    await t.pumpAndSettle();
    expect(find.byType(NavigationDestination), findsNWidgets(2));
    for (final text in ['CV', 'Profil', 'Media', 'Hamjamiyat', 'Bosh sahifa']) {
      expect(find.text(text), findsNothing);
    }
    await t.tap(find.byType(NavigationDestination).at(1));
    await t.pumpAndSettle();
    expect(find.text('Jurnalistika — ilk qadam'), findsWidgets);
    await t.pumpWidget(const SizedBox());
    state.dispose();
  });
  testWidgets(
    'Old programmatic CV navigation is rejected by shared route guard',
    (t) async {
      final state = DemoState();
      await t.pumpWidget(
        MaterialApp(
          home: ProductScope(
            limited: true,
            child: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () => openPage(context, CvPage(state: state)),
                  child: const Text('old route'),
                ),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.text('old route'));
      await t.pumpAndSettle();
      expect(find.byType(CvPage), findsNothing);
      expect(
        find.text('Bu bo‘lim ushbu variantda mavjud emas.'),
        findsOneWidget,
      );
      await t.pumpWidget(const SizedBox());
      state.dispose();
    },
  );
  testWidgets('Brand intro completes once, without network or replay UI', (
    t,
  ) async {
    int completed = 0;
    await t.pumpWidget(
      MaterialApp(home: BrandIntro(onDone: () => completed++)),
    );
    await t.pumpAndSettle();
    expect(completed, 1);
    await t.pump(const Duration(seconds: 3));
    expect(completed, 1);
    expect(find.text('Yana bir qadam.'), findsOneWidget);
    expect(find.text('Qayta ko‘rish'), findsNothing);
  });
  testWidgets('Reduced motion skips animation and still completes once', (
    t,
  ) async {
    int completed = 0;
    await t.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: BrandIntro(onDone: () => completed++),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(completed, 1);
  });
  testWidgets(
    'Store startup shows login, valid session opens shell, expiry preserves drafts',
    (t) async {
      if (productVariant != ProductVariant.store) return;
      final state = DemoState();
      state.user.name = 'Saqlangan ism';
      final c = AccountController(state)..initialized = true;
      await t.pumpWidget(
        AccountScope(
          controller: c,
          child: UstozApp(state: state),
        ),
      );
      await t.pumpAndSettle();
      expect(find.byType(AccountPage), findsOneWidget);
      expect(find.byType(NavigationDestination), findsNothing);
      c.uid = '00000000-0000-0000-0000-000000000001';
      c.token = 'unit-fixture-not-a-real-session';
      c.bound = true;
      c.storageUid = c.uid;
      // Unit state transition only: this does not claim provider login works.
      c.notifyListeners();
      await t.pumpAndSettle();
      expect(find.byType(NavigationDestination), findsNWidgets(5));
      c.token = null;
      c.notifyListeners();
      await t.pumpAndSettle();
      expect(find.byType(AccountPage), findsOneWidget);
      expect(state.name, 'Saqlangan ism');
      await t.tap(find.text('Akkauntsiz til vositalari va darslar'));
      await t.pumpAndSettle();
      expect(find.byType(NavigationDestination), findsNWidgets(2));
      await t.pumpWidget(const SizedBox());
      c.dispose();
      state.dispose();
    },
  );
  test('Chat retry uses the same mutation ID until confirmed', () {
    final pending = ChatSubmission();
    final first = pending.forBody('Salom 👋');
    expect(pending.forBody('Salom 👋'), first);
    expect(pending.forBody('Boshqa matn'), isNot(first));
    final changed = pending.id;
    pending.accepted();
    expect(pending.forBody('Boshqa matn'), isNot(changed));
  });
}
