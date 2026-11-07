import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../../data/catalog.dart';
import '../../repositories/local_repository_base.dart';
import '../notiqlik/storage.dart';
import '../notiqlik/model.dart';
import '../admission/storage.dart';
import '../admission/controller.dart';
import '../../core/journey/repository.dart';

Map<String, dynamic> cloneModule(Map<String, dynamic> data) =>
    Map<String, dynamic>.from(jsonDecode(jsonEncode(data)) as Map);

/// Audio bytes and device file paths never enter the private cloud snapshot.
/// Results/drafts remain private account data; Journey receives no essay text.
Map<String, dynamic> portableModule(String kind, Map<String, dynamic> data) {
  final copy = cloneModule(data);
  if (kind == 'notiqlik') {
    for (final key in ['baseline', 'finalAudio']) {
      if (copy[key] case final Map audio) {
        copy[key] = {...audio, 'path': '', 'deviceLocal': true};
      }
    }
    copy['reminderEnabled'] =
        false; // Notifications are device-specific consent.
  }
  return copy;
}

/// A stable owner reference prevents an old async write from reaching a new
/// account. Existing per-account local files remain backups and audio indexes.
class SyncedModuleRepository implements LocalRepository {
  final LocalRepository local;
  final DemoState owner;
  final String kind;
  final String? actor;
  SyncedModuleRepository(this.local, this.owner, this.kind, {this.actor});
  bool get enabled => !owner.readOnly;
  Map<String, dynamic> normalize(Map<String, dynamic> data) {
    final copy = cloneModule(data);
    if (actor != null) copy['actor'] = actor;
    return copy;
  }

  @override
  Future<Map<String, dynamic>?> read() async {
    final current = await local.read();
    if (!enabled) return current;
    final remote = owner.moduleStores[kind];
    if (remote != null) {
      final incoming = normalize(remote);
      // Preserve this device's audio paths when portable progress is identical.
      if (current != null &&
          jsonEncode(portableModule(kind, normalize(current))) ==
              jsonEncode(portableModule(kind, incoming))) {
        return normalize(current);
      }
      if (kind == 'notiqlik' && current != null) {
        incoming['reminderEnabled'] = current['reminderEnabled'] == true;
        incoming['reminders'] = current['reminders'];
        for (final key in ['baseline', 'finalAudio']) {
          final old = current[key], restored = incoming[key];
          if (old is Map &&
              restored is Map &&
              old['createdAt'] == restored['createdAt']) {
            incoming[key] = {
              ...restored,
              'path': old['path'] ?? '',
              'deviceLocal': false,
            };
          }
        }
      }
      await local.write(incoming); // FileRepository retains the previous copy.
      return incoming;
    }
    if (current != null) await capture(current);
    return current;
  }

  Future<void> capture(Map<String, dynamic> data) async {
    if (!enabled) return;
    owner.moduleStores[kind] = portableModule(kind, normalize(data));
    owner.changed();
    await owner.flush();
  }

  @override
  Future<void> write(Map<String, dynamic> data) async {
    await local.write(data);
    await capture(data);
  }
}

/// Called only after explicit cloud-sync consent. No automatic guest upload.
Future<void> captureExistingModules(
  DemoState state,
  String key, {
  bool localOnly = false,
}) async {
  if (state.readOnly || (!state.moduleSyncConsent && !localOnly)) return;
  final notiqlikKey = key == 'guest-local' ? 'guest:${state.userId}' : key;
  final activityScope = sha256.convert(utf8.encode(key)).toString();
  final sources = <String, LocalRepository>{
    'notiqlik': await openNotiqlikRepository(privateScope(notiqlikKey)),
    'admission': await openAdmissionRepository(admissionActor(key)),
    'journey': await openActivityRepository(activityScope),
  };
  bool added = false;
  for (final entry in sources.entries) {
    if (state.moduleStores.containsKey(entry.key)) continue;
    try {
      final data = await entry.value.read();
      if (data != null) {
        state.moduleStores[entry.key] = portableModule(entry.key, data);
        added = true;
      }
    } catch (_) {
      state.recoveryNotice = 'Ayrim modul xotirasi ochilmadi. Asl fayllar va boshqa natijalar saqlandi.';
    }
  }
  if (added) {
    state.changed();
    await state.flush();
  }
}

/// Local snapshots can contain private drafts before cloud consent. The outbox
/// must omit those sections until the user explicitly opts in.
Map<String, dynamic> cloudSnapshot(Map<String, dynamic> local) {
  final copy = cloneModule(local);
  if (copy['moduleSyncConsent'] != true) copy.remove('moduleStores');
  return copy;
}
