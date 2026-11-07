import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ustoz_jurnalist/data/catalog.dart';
import 'package:ustoz_jurnalist/features/accounts/page.dart';
import 'package:ustoz_jurnalist/features/accounts/link_page.dart';
import 'package:ustoz_jurnalist/features/accounts/service.dart';
import 'package:ustoz_jurnalist/features/admin/admin_page.dart';

class VerifiedAccountFixture extends AccountController {
  VerifiedAccountFixture() : super(DemoState());
  @override
  Future<void> fetchAccountDetails() async {}
}

class ExpiredAccountApi extends AccountApi {
  ExpiredAccountApi(super.base);

  @override
  Future<Map<String, dynamic>> call(
    String method,
    String path, {
    String? token,
    Map<String, dynamic>? data,
  }) async {
    throw const AccountExpired();
  }
}

void main() {
  test(
    'Failed account verification removes cached administrator affordances',
    () async {
      final c = AccountController(
        DemoState(),
        apiFactory: ExpiredAccountApi.new,
      );
      c.token = 'fixture-token';
      c.uid = '00000000-0000-0000-0000-000000000001';
      c.roles = ['admin'];
      await c.fetchAccountDetails();
      expect(c.roles, isEmpty);
      expect(c.token, isNull);
      c.dispose();
    },
  );

  test('AccountController role and identity getters evaluate correctly', () {
    final controller = AccountController(DemoState());
    addTearDown(controller.dispose);

    expect(controller.isSuperAdmin, isFalse);
    expect(controller.isAdmin, isFalse);
    expect(controller.isEditor, isFalse);
    expect(controller.isGoogleLinked, isFalse);
    expect(controller.isTelegramLinked, isFalse);
    expect(controller.canLinkGoogle, isFalse);
    expect(controller.canLinkTelegram, isFalse);

    // Editor role
    controller.roles = ['editor'];
    expect(controller.isEditor, isTrue);
    expect(controller.isAdmin, isFalse);
    expect(controller.isSuperAdmin, isFalse);

    // Admin role
    controller.roles = ['admin'];
    expect(controller.isEditor, isTrue);
    expect(controller.isAdmin, isTrue);
    expect(controller.isSuperAdmin, isFalse);

    // Superadmin role
    controller.roles = ['superadmin'];
    expect(controller.isEditor, isTrue);
    expect(controller.isAdmin, isTrue);
    expect(controller.isSuperAdmin, isTrue);

    // Identity checks
    controller.identities = [
      {'provider': 'google', 'linked_at': 1700000000},
    ];
    expect(controller.isGoogleLinked, isTrue);
    expect(controller.isTelegramLinked, isFalse);

    controller.identities = [
      {'provider': 'google', 'linked_at': 1700000000},
      {'provider': 'telegram', 'linked_at': 1700000100},
    ];
    expect(controller.isGoogleLinked, isTrue);
    expect(controller.isTelegramLinked, isTrue);
  });

  test('Unlink rejects if only 1 identity is linked', () async {
    final controller = AccountController(DemoState());
    addTearDown(controller.dispose);
    controller.token = 'test-token';
    controller.identities = [
      {'provider': 'google', 'linked_at': 1700000000},
    ];

    expect(
      () => controller.unlinkIdentity('google'),
      throwsA(isA<AccountBadRequest>()),
    );
  });

  testWidgets(
    'AccountPage displays linked accounts and admin entrance for admin user',
    (tester) async {
      final controller = VerifiedAccountFixture();
      addTearDown(controller.dispose);
      controller.uid = '00000000-0000-0000-0000-000000000001';
      controller.token = 'mock-valid-token';
      controller.bound = true;
      controller.roles = ['admin'];
      controller.identities = [
        {'provider': 'google', 'linked_at': 1700000000},
        {'provider': 'telegram', 'linked_at': 1700000100},
      ];

      await tester.pumpWidget(
        MaterialApp(home: AccountPage(controller: controller)),
      );
      await tester.pumpAndSettle();

      // Verify sections
      expect(find.text('Bog‘langan hisoblar'), findsOneWidget);
      expect(find.text('Google hisobi'), findsOneWidget);
      expect(find.text('Telegram hisobi'), findsOneWidget);
      expect(find.text('Boshqaruv paneli'), findsOneWidget);
      expect(find.text('Administrator'), findsOneWidget);

      // Both are linked, so both have "Uzish" button
      expect(find.text('Uzish'), findsNWidgets(2));
    },
  );

  testWidgets(
    'AccountPage offers safe Telegram handoff without technical token entry',
    (tester) async {
      final controller = VerifiedAccountFixture();
      addTearDown(controller.dispose);
      controller.uid = '00000000-0000-0000-0000-000000000003';
      controller.token = 'mock-valid-token';
      controller.bound = true;

      await tester.pumpWidget(
        MaterialApp(home: AccountPage(controller: controller)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Bog‘lash'), findsOneWidget);
      expect(find.text('Bu ilovada bog‘lash mavjud emas'), findsOneWidget);
      await tester.ensureVisible(find.text('Bog‘lash'));
      await tester.tap(find.text('Bog‘lash'));
      await tester.pumpAndSettle();
      expect(find.byType(LinkRequestPage), findsOneWidget);
      expect(find.text('Google ID Token orqali bog‘lash'), findsNothing);
      expect(find.text('Telegram init_data'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'AdminPage blocks unauthorized user without admin or editor role',
    (tester) async {
      final controller = AccountController(DemoState());
      addTearDown(controller.dispose);
      controller.uid = '00000000-0000-0000-0000-000000000002';
      controller.token = 'mock-user-token';
      controller.roles = ['user']; // not admin, not editor

      await tester.pumpWidget(
        MaterialApp(home: AdminPage(controller: controller)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Ruxsat yo‘q'), findsOneWidget);
      expect(find.text('Foydalanuvchilar'), findsNothing);
    },
  );
}
