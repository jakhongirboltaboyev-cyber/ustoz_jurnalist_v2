@TestOn('browser')
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:web/web.dart' as web;
import 'package:ustoz_jurnalist/repositories/local_repository_web.dart';

void main() {
  const key = 'ustoz.web-test.repository';
  setUp(() {
    for (final suffix in ['', '.previous', '.recovery']) {
      web.window.localStorage.removeItem('$key$suffix');
    }
  });
  tearDown(() {
    for (final suffix in ['', '.previous', '.recovery']) {
      web.window.localStorage.removeItem('$key$suffix');
    }
  });
  test('Browser persistence reopens and isolates namespaces', () async {
    final repo = FileRepository(key);
    expect(await repo.read(), isNull);
    await repo.write({
      'schemaVersion': 1,
      'nickname': 'Şöhrat',
      'attempts': [1],
    });
    expect((await FileRepository(key).read())!['nickname'], 'Şöhrat');
    expect(await FileRepository('$key.other').read(), isNull);
  });
  test('Corrupt primary recovers without overwriting healthy backup', () async {
    final repo = FileRepository(key);
    await repo.write({'schemaVersion': 1, 'value': 'first'});
    await repo.write({'schemaVersion': 1, 'value': 'second'});
    web.window.localStorage.setItem(key, 'broken');
    expect((await repo.read())!['value'], 'first');
    expect(repo.recoveredFromBackup, isTrue);
    await repo.write({'schemaVersion': 1, 'value': 'recovered'});
    expect(web.window.localStorage.getItem('$key.recovery'), 'broken');
    expect((await FileRepository(key).read())!['value'], 'recovered');
  });
  test('Unsupported future schema is preserved', () async {
    web.window.localStorage.setItem(key, '{"schemaVersion":2}');
    expect(FileRepository(key).read, throwsUnsupportedError);
    expect(web.window.localStorage.getItem(key), '{"schemaVersion":2}');
  });
}
