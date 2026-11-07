import 'package:flutter_test/flutter_test.dart';
import 'package:ustoz_jurnalist/data/catalog.dart';
import 'package:ustoz_jurnalist/repositories/local_repository_base.dart';
import 'package:ustoz_jurnalist/features/accounts/module_sync.dart';

void main() {
  test(
    'All three module stores survive snapshot restore on another device',
    () async {
      final disk = MemoryRepository(),
          state = DemoState(repository: MemoryRepository())
            ..moduleSyncConsent = true;
      for (final kind in ['notiqlik', 'admission', 'journey']) {
        final repo = SyncedModuleRepository(
          MemoryRepository(),
          state,
          kind,
          actor: kind == 'notiqlik' ? null : 'same-account',
        );
        await repo.write({
          'schemaVersion': 1,
          'actor': 'same-account',
          'completed': ['lesson-1'],
          'drafts': {'private': 'Shaxsiy qoralama'},
        });
      }
      await disk.write(cloudSnapshot(state.toJson()));
      final restored = await DemoState.restore(disk);
      for (final kind in ['notiqlik', 'admission', 'journey']) {
        final device = SyncedModuleRepository(
          MemoryRepository(),
          restored,
          kind,
          actor: kind == 'notiqlik' ? null : 'same-account',
        );
        expect((await device.read())!['completed'], ['lesson-1']);
      }
      state.dispose();
      restored.dispose();
    },
  );
  test(
    'No consent means drafts stay local and are omitted from cloud outbox',
    () async {
      final owner = DemoState();
      final repo = SyncedModuleRepository(
        MemoryRepository(),
        owner,
        'admission',
      );
      await repo.write({
        'schemaVersion': 1,
        'drafts': {'essay': 'Maxfiy esse'},
      });
      expect(owner.toJson()['moduleStores'], isNotEmpty);
      expect(
        cloudSnapshot(owner.toJson()).containsKey('moduleStores'),
        isFalse,
      );
      owner.dispose();
    },
  );
  test('Old async owner writes cannot enter another account', () async {
    final a = DemoState()..moduleSyncConsent = true,
        b = DemoState()..moduleSyncConsent = true;
    final pending = SyncedModuleRepository(
      MemoryRepository(),
      a,
      'admission',
      actor: 'actor-a',
    );
    await pending.write({
      'schemaVersion': 1,
      'actor': 'actor-a',
      'drafts': {'essay': 'A hisob'},
    });
    expect(b.moduleStores, isEmpty);
    expect(a.moduleStores['admission']!['actor'], 'actor-a');
    a.dispose();
    b.dispose();
  });
  test(
    'Audio paths and device notification consent do not travel to cloud',
    () async {
      final owner = DemoState()..moduleSyncConsent = true;
      final local = MemoryRepository();
      final repo = SyncedModuleRepository(local, owner, 'notiqlik');
      await repo.write({
        'schemaVersion': 1,
        'lessons': [1, 2],
        'reminderEnabled': true,
        'baseline': {
          'path': '/device/private/audio.m4a',
          'createdAt': '2026-11-07',
          'durationMs': 2000,
        },
      });
      expect(
        (await local.read())!['baseline']['path'],
        '/device/private/audio.m4a',
      );
      expect(owner.moduleStores['notiqlik']!['baseline']['path'], '');
      expect(owner.moduleStores['notiqlik']!['reminderEnabled'], false);
      expect(
        (await repo.read())!['baseline']['path'],
        '/device/private/audio.m4a',
      );
      owner.dispose();
    },
  );
  test(
    'Legacy module actor is safely rebound only within the selected owner',
    () async {
      final state = DemoState()..moduleSyncConsent = true;
      state.moduleStores['admission'] = {
        'schemaVersion': 1,
        'actor': 'guest-old',
        'completed': ['essay_01'],
      };
      final repo = SyncedModuleRepository(
        MemoryRepository(),
        state,
        'admission',
        actor: 'account-current',
      );
      expect((await repo.read())!['actor'], 'account-current');
      state.dispose();
    },
  );
}
