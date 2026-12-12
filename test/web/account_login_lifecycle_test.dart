@TestOn('browser')
library;

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:ustoz_jurnalist/data/catalog.dart';
import 'package:ustoz_jurnalist/features/accounts/service_web.dart';
import 'package:web/web.dart' as web;

const uidA = '42cd5e36-0264-4595-89b1-48c26dd894a1';
const uidB = '42cd5e36-0264-4595-89b1-48c26dd894a2';

class LoginApi extends AccountApi {
  LoginApi() : super('https://account-test.invalid');

  final pendingA = Completer<Map<String, dynamic>>();
  final revoked = <String>[];
  var providerRequests = 0;
  var rejectIdentities = false;
  var offline = false;

  @override
  Future<Map<String, dynamic>> call(
    String method,
    String path, {
    String? token,
    Map<String, dynamic>? data,
  }) async {
    switch (path) {
      case '/v1/auth/google':
        providerRequests++;
        if (data?['id_token'] == 'fixture-a') return pendingA.future;
        return {'user_id': uidB, 'session_token': 'session-b'};
      case '/v1/me/account':
        return {
          'user_id': uidB,
          'nickname': 'fixture_b',
          'roles': ['user'],
          'status': 'active',
        };
      case '/v1/me/identities':
        if (rejectIdentities) throw StateError('Fixture unavailable');
        return {
          'identities': [
            {'provider': 'google', 'linked_at': 1},
          ],
        };
      case '/v1/auth/logout':
        if (offline) throw StateError('Fixture offline');
        revoked.add(token!);
        return {};
      default:
        throw StateError('Unexpected test endpoint');
    }
  }
}

void main() {
  late AccountController controller;
  late LoginApi api;
  late DemoState guest;

  setUp(() async {
    expect(
      AccountController.base,
      'https://account-test.invalid',
      reason:
          'Run with --dart-define=USTOZ_API_URL=https://account-test.invalid',
    );
    expect(
      AccountController.clientId,
      isNotEmpty,
      reason: 'Run with --dart-define=GOOGLE_WEB_CLIENT_ID=account-test',
    );
    api = LoginApi();
    guest = DemoState();
    controller = AccountController(guest, apiFactory: (_) => api);
    await controller.initialize();
  });

  tearDown(() {
    controller.dispose();
    guest.dispose();
    for (final suffix in ['', '.previous', '.recovery']) {
      web.window.localStorage.removeItem('ustoz.account.$uidB.meta$suffix');
    }
  });

  test(
    'cancelled A cannot publish over B and duplicate taps are ignored',
    () async {
      final old = controller.loginGoogleCredential('fixture-a');
      await Future.wait(
        List.generate(10, (_) => controller.loginGoogleCredential('fixture-a')),
      );
      expect(api.providerRequests, 1);
      expect(controller.signedIn, isFalse);
      controller.cancelLogin();
      await controller.loginGoogleCredential('fixture-b');
      expect(controller.uid, uidB);
      expect(controller.token, 'session-b');
      api.pendingA.complete({'user_id': uidA, 'session_token': 'session-a'});
      await old;
      expect(controller.uid, uidB);
      expect(controller.token, 'session-b');
      expect(api.revoked, ['session-a']);
    },
  );

  test('a pending session is revoked when identities cannot be read', () async {
    api.rejectIdentities = true;
    await controller.loginGoogleCredential('fixture-b');
    expect(controller.signedIn, isFalse);
    expect(controller.active, same(guest));
    expect(api.revoked, ['session-b']);
  });

  test(
    'offline logout clears the Web session without persisting its token',
    () async {
      await controller.loginGoogleCredential('fixture-b');
      api.offline = true;
      await controller.logout();
      expect(controller.token, isNull);
      expect(controller.active, same(guest));
      expect(controller.message, contains('tasdiqlanmadi'));
      expect(
        web.window.localStorage.getItem('ustoz.account.$uidB.meta'),
        isNot(contains('session-b')),
      );
    },
  );
}
