import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ustoz_jurnalist/features/accounts/private_cleanup_native.dart';
import 'package:ustoz_jurnalist/repositories/local_repository_native.dart';

void main() {
  test('Explicit account deletion removes only selected scope and blocks late writes', () async {
    final dir = await Directory.systemTemp.createTemp('ustoz-delete-test-');
    const a = '00000000-0000-0000-0000-000000000077',
        b = '00000000-0000-0000-0000-000000000088';
    final old = FileRepository(File('${dir.path}/accounts/$a/chat-draft.json'));
    final other = FileRepository(
      File('${dir.path}/accounts/$b/chat-draft.json'),
    );
    final guest = FileRepository(File('${dir.path}/ecosystem-v1.json'));
    await old.write({'schemaVersion': 1, 'body': 'A qoralama'});
    await other.write({'schemaVersion': 1, 'body': 'B qoralama'});
    await guest.write({'schemaVersion': 1, 'body': 'Mehmon'});
    await purgeAccountLocal(dir.path, a, 'https://fixture.test');
    expect(await Directory('${dir.path}/accounts/$a').exists(), false);
    await expectLater(
      old.write({'schemaVersion': 1, 'body': 'late write'}),
      throwsStateError,
    );
    expect((await other.read())!['body'], 'B qoralama');
    expect((await guest.read())!['body'], 'Mehmon');
    await dir.delete(recursive: true);
  });
}
