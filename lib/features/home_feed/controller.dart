import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../repositories/local_repository_base.dart';
import 'catalog.dart';
import '../../core/journey/controller.dart';
import '../../core/journey/catalog.dart';

/// Separate storage namespace: the legacy course and quiz snapshots remain intact.
/// Calendar uses the device's local day, with a high-water mark on clock rollback.
class HomeFeedController extends ChangeNotifier {
  final LocalRepository repository;
  final LocalRepository? legacy;
  final String actor;
  final List<FeedPerson> people;
  final DateTime Function() clock;
  Map<String, dynamic> data = {};
  bool ready = false, readOnly = false, _disposed = false;
  String? error;
  JourneyController? journey;
  Future<void> _queue = Future.value();
  HomeFeedController(
    this.repository,
    this.actor,
    this.people, {
    this.legacy,
    DateTime Function()? clock,
  }) : clock = clock ?? DateTime.now {
    if (people.isEmpty ||
        people.map((p) => p.id).toSet().length != people.length) {
      throw const FormatException('Unique journalists required');
    }
  }
  String get calendarDay {
    final n = clock().toLocal();
    return '${n.year.toString().padLeft(4, '0')}-${n.month.toString().padLeft(2, '0')}-${n.day.toString().padLeft(2, '0')}';
  }

  Map<String, dynamic> get assignments =>
      Map<String, dynamic>.from(data['assignments'] as Map? ?? {});
  Map<String, dynamic> get answers =>
      Map<String, dynamic>.from(data['answers'] as Map? ?? {});
  String get day => calendarDay.compareTo(data['lastDay'] as String? ?? '') < 0
      ? data['lastDay'] as String
      : calendarDay;
  FeedPerson? get today =>
      people.where((p) => p.id == assignments[day]).firstOrNull;
  int? answer(String id) => (answers[id] as Map?)?['choice'] as int?;
  void _validate(Map<String, dynamic> d) {
    if ((d['schemaVersion'] != null && d['schemaVersion'] != 1) ||
        d['version'] != 1 ||
        d['actor'] != actor ||
        d['assignments'] is! Map ||
        d['answers'] is! Map) {
      throw const FormatException('Invalid feed snapshot');
    }
    final last = d['lastDay'];
    if (last != null && !_validDay(last)) {
      throw const FormatException('Invalid calendar');
    }
    for (final e in (d['assignments'] as Map).entries) {
      if (!_validDay(e.key) || e.value is! String) {
        throw const FormatException('Invalid assignment');
      }
    }
    for (final e in (d['answers'] as Map).entries) {
      if (e.key is! String || e.value is! Map) {
        throw const FormatException('Invalid answer');
      }
      final v = e.value as Map,
          p = people.where((p) => p.id == e.key).firstOrNull;
      if (v['choice'] is! int ||
          v['choice'] < 0 ||
          (p != null && v['choice'] >= p.options.length) ||
          DateTime.tryParse(v['at']?.toString() ?? '') == null) {
        throw const FormatException('Invalid answer');
      }
    }
  }

  bool _validDay(dynamic d) {
    if (d is! String || !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(d)) {
      return false;
    }
    final parsed = DateTime.tryParse(d);
    return parsed != null && parsed.toIso8601String().startsWith(d);
  }

  Future<void> load() async {
    try {
      final saved = await repository.read();
      final old = saved == null ? await legacy?.read() : null;
      if (saved != null) {
        _validate(saved);
        data = saved;
      } else {
        if (old != null) _validate(old);
        // Deep copy all legacy fields, including revealed/courseOpened, no legacy writes.
        data = old == null
            ? {
                'version': 1,
                'actor': actor,
                'answers': <String, dynamic>{},
                'assignments': <String, dynamic>{},
              }
            : Map<String, dynamic>.from(jsonDecode(jsonEncode(old)) as Map);
        final days = assignments.keys.toList()..sort();
        if (days.isNotEmpty) data['lastDay'] = days.last;
      }
      data['schemaVersion'] = 1;
      ready = true;
      await refresh();
    } catch (_) {
      readOnly = true;
      error = 'Saqlangan ma’lumot o‘qilmadi. Asl progress o‘zgartirilmadi.';
      _notify();
    }
  }

  Future<void> _change(void Function() change) {
    final next = _queue.then((_) async {
      if (!ready || readOnly) throw StateError('Feed is read-only');
      final before = jsonEncode(data);
      try {
        change();
        await repository.write(data);
        error = null;
      } catch (_) {
        data = Map<String, dynamic>.from(jsonDecode(before) as Map);
        error = 'Saqlanmadi. Qayta urinib ko‘ring.';
        rethrow;
      } finally {
        _notify();
      }
    });
    _queue = next.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return next;
  }

  Future<void> refresh() => _change(() {
    final current = day;
    if (today != null) return;
    final used = assignments.values.toSet();
    final unseen = people
        .where((p) => !used.contains(p.id) && !answers.containsKey(p.id))
        .firstOrNull;
    // Once exhausted, cycle existing cards without resetting answers or awarding points.
    final chosen = unseen ?? people[assignments.length % people.length];
    data['assignments'] = {...assignments, current: chosen.id};
    data['lastDay'] = current;
  });
  Future<void> submit(String id, int choice) async {
    bool committed = false;
    await _change(() {
      final person = today;
      if (person == null ||
          person.id != id ||
          choice < 0 ||
          choice >= person.options.length) {
        throw StateError('Today only');
      }
      if (answer(id) != null) return;
      data['answers'] = {
        ...answers,
        id: {'choice': choice, 'at': clock().toIso8601String()},
      };
      committed = true;
    });
    if (committed) {
      journey?.capture(
        JourneyAction.dailyQuizAnswered,
        'admission:person:$id',
        identity: 'people-v1:$actor:$id:answer',
        counters: {
          'questionCount': 1,
          'correctAnswers':
              choice == people.singleWhere((p) => p.id == id).correct ? 1 : 0,
        },
      );
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    journey = null;
    super.dispose();
  }
}
