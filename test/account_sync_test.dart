import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ustoz_jurnalist/features/accounts/service.dart';
import 'package:ustoz_jurnalist/features/accounts/page.dart';
import 'package:ustoz_jurnalist/data/catalog.dart';
import 'package:ustoz_jurnalist/repositories/local_repository.dart';

void main() {
  test('Account transport never accepts cleartext or credential URLs', () {
    for (final base in [
      'http://localhost:8000',
      'https://user:password@server',
      'https://server?token=x',
      'file:///tmp/server',
    ]) {
      expect(() => accountEndpoint(base, '/v1/me'), throwsFormatException);
    }
    expect(
      accountEndpoint('https://server:8443', '/v1/me').toString(),
      'https://server:8443/v1/me',
    );
  });
  test(
    'Durable outbox preserves guest and queues latest full account snapshot',
    () async {
      final dir = await Directory.systemTemp.createTemp('ustoz-account-test-');
      addTearDown(() => dir.delete(recursive: true));
      final guest = FileRepository(File('${dir.path}/guest.json'));
      final local = FileRepository(File('${dir.path}/account.json'));
      final queue = FileRepository(File('${dir.path}/queue.json'));
      var count = 0;
      final repository = QueuedAccountRepository(local, queue, () => count++);
      final original = {
        'schemaVersion': 1,
        'cv': {'name': 'Guest'},
      };
      await guest.write(original);
      await repository.write({
        'schemaVersion': 1,
        'cv': {'name': 'Account'},
        'attempts': [
          {'id': 'one'},
        ],
      });
      final id = (await queue.read())!['mutation'];
      await repository.write({
        'schemaVersion': 1,
        'cv': {'name': 'Account updated'},
        'attempts': [
          {'id': 'one'},
        ],
      });
      expect(await guest.read(), original);
      expect(count, 2);
      final queued = (await queue.read())!;
      expect(queued['mutation'], isNot(id));
      expect(queued['snapshot'], await local.read());
      final reopened = FileRepository(File('${dir.path}/queue.json'));
      expect(await reopened.read(), queued);
    },
  );
  test(
    'Queued writes reject invalid snapshot without changing existing data',
    () async {
      final dir = await Directory.systemTemp.createTemp('ustoz-account-test-');
      addTearDown(() => dir.delete(recursive: true));
      final local = FileRepository(File('${dir.path}/local.json'));
      final queue = FileRepository(File('${dir.path}/queue.json'));
      final repo = QueuedAccountRepository(local, queue, () {});
      await repo.write({
        'schemaVersion': 1,
        'cv': {'name': 'kept'},
      });
      await expectLater(
        repo.write({'schemaVersion': 999}),
        throwsUnsupportedError,
      );
      expect((await local.read())!['cv'], {'name': 'kept'});
    },
  );
  testWidgets('Unconfigured Google account never pretends login succeeded', (
    tester,
  ) async {
    final controller = AccountController(DemoState());
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(home: AccountPage(controller: controller)),
    );
    expect(find.text('Google bilan kirish'), findsNothing);
    await controller.login();
    await tester.pumpAndSettle();
    expect(find.text('DEMO • Namunaviy kontent'), findsNothing);
    expect(controller.signedIn, false);
    expect(controller.active, same(controller.guest));
    expect(find.textContaining('hali sozlanmagan'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
