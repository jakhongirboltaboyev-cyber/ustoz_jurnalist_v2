import 'model.dart' show peopleIds;

import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../core/models.dart' show localDay, calendarDay;
import '../../core/journey/catalog.dart';
import '../../core/journey/controller.dart';
import '../../repositories/local_repository_base.dart';

class PeopleCard {
  final Map<String, dynamic> data;
  PeopleCard(this.data) {
    if (!peopleIds.contains(id) ||
        options.length != 4 ||
        correct < 0 ||
        correct > 3) {
      throw const FormatException('Invalid people card');
    }
  }
  String get id => data['id'] as String;
  String get question => data['question'] as String;
  String get name => data['name'] as String;
  List<String> get options => List<String>.from(data['options'] as List);
  int get correct => data['correct_index'] as int;
  String get explanation => data['answer_explanation'] as String;
  String get portrait => 'assets/admission/swipe/${data['portrait']}';
  static Future<List<PeopleCard>> load() async {
    final rows = jsonDecode(
      await rootBundle.loadString(
        'assets/admission/swipe/02_content/daily_people_quiz_10.json',
      ),
    ) as List;
    final cards = rows
        .map((e) => PeopleCard(Map<String, dynamic>.from(e as Map)))
        .toList();
    if (cards.length != 10 || cards.map((c) => c.id).toSet().length != 10) {
      throw const FormatException('Expected 10 unique cards');
    }
    return cards;
  }
}

/// One assignment per local calendar day; committed answers never become tasks again.
/// Device clock and local guest storage cannot establish cross-device uniqueness.
class DailyPeopleController extends ChangeNotifier {
  final LocalRepository repository;
  final String actor;
  final List<PeopleCard> cards;
  final DateTime Function() now;
  JourneyController? journey;
  Map<String, dynamic> data = {};
  bool ready = false, readOnly = false;
  bool _disposed = false;
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    journey = null;
    super.dispose();
  }

  String? error;
  Future<void> _queue = Future.value();
  DailyPeopleController(
    this.repository,
    this.actor,
    this.cards, {
    DateTime Function()? clock,
    this.journey,
  }) : now = clock ?? DateTime.now;
  Map<String, dynamic> get answers =>
      Map<String, dynamic>.from(data['answers'] as Map? ?? {});
  String get day => localDay(now());
  String? get todayId => (data['assignments'] as Map?)?[day] as String?;
  int? answer(String id) => (answers[id] as Map?)?['choice'] as int?;
  List<PeopleCard> get ordered {
    final list = List<PeopleCard>.of(cards);
    String hash(PeopleCard c) =>
        sha256.convert(utf8.encode('$actor:people-v1:${c.id}')).toString();
    list.sort((a, b) => hash(a).compareTo(hash(b)));
    return list;
  }

  Future<void> load() async {
    try {
      final old = await repository.read();
      if (old != null) {
        if (old['version'] != 1 ||
            old['actor'] != actor ||
            old['answers'] is! Map ||
            old['assignments'] is! Map ||
            old['revealed'] is! List ||
            old['courseOpened'] is! List) {
          throw const FormatException('Invalid saved quiz');
        }
        for (final e in (old['answers'] as Map).entries) {
          if (!peopleIds.contains(e.key) || e.value is! Map) {
            throw const FormatException();
          }
          final a = e.value as Map;
          if (a['choice'] is! int ||
              a['choice'] < 0 ||
              a['choice'] > 3 ||
              DateTime.tryParse(a['at']?.toString() ?? '') == null) {
            throw const FormatException();
          }
        }
        for (final e in (old['assignments'] as Map).entries) {
          calendarDay(e.key as String);
          if (!peopleIds.contains(e.value)) throw const FormatException();
        }
        for (final k in ['revealed', 'courseOpened']) {
          if (!(old[k] as List).every((id) => peopleIds.contains(id))) {
            throw const FormatException();
          }
        }
        data = old;
      } else {
        data = {
          'version': 1,
          'actor': actor,
          'answers': <String, dynamic>{},
          'assignments': <String, dynamic>{},
          'revealed': <String>[],
          'courseOpened': <String>[],
        };
      }
      ready = true;
      await refresh();
    } catch (_) {
      readOnly = true;
      error = 'Kunlik test xotirasi ochilmadi. Asl ma’lumot saqlandi.';
    }
    _notify();
  }

  Future<void> _change(void Function() f) {
    final job = _queue.then((_) async {
      if (!ready || readOnly) throw StateError('Quiz storage unavailable');
      final before = jsonDecode(jsonEncode(data)) as Map<String, dynamic>;
      try {
        f();
        if (jsonEncode(data) == jsonEncode(before)) return;
        await repository.write(data);
        error = null;
      } catch (_) {
        data = before;
        error = 'Javob saqlanmadi. Qayta urinib ko‘ring.';
        _notify();
        rethrow;
      }
      _notify();
    });
    _queue = job.catchError((Object _) {});
    return job;
  }

  Future<void> refresh() => _change(() {
    final assignments = Map<String, dynamic>.from(data['assignments'] as Map);
    final last = assignments.keys.toList()..sort();
    if (assignments.containsKey(day) ||
        last.isNotEmpty && day.compareTo(last.last) < 0) {
      return;
    }
    final assigned = assignments.values.toSet();
    final carry = last.isEmpty ? null : assignments[last.last] as String?;
    if (carry != null && !answers.containsKey(carry)) {
      data['assignments'] = {...assignments, day: carry};
      return;
    }
    final next = ordered
        .where((c) => !answers.containsKey(c.id) && !assigned.contains(c.id))
        .firstOrNull;
    // An unanswered previous card stays available as history but does not consume today's slot.
    if (next != null) data['assignments'] = {...assignments, day: next.id};
  });
  bool available(String id) => (data['assignments'] as Map).values.contains(id);
  Future<void> submit(String id, int choice) async {
    if (choice < 0 || choice > 3 || !peopleIds.contains(id)) {
      throw const FormatException();
    }
    bool committed = false;
    await _change(() {
      if (answers.containsKey(id)) return;
      if (todayId != id) throw StateError('Today only');
      data['answers'] = {
        ...answers,
        id: {'choice': choice, 'at': now().toIso8601String()},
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
              choice == cards.firstWhere((c) => c.id == id).correct ? 1 : 0,
        },
      );
    }
  }

  Future<void> reveal(String id, {bool course = false}) async {
    bool added = false;
    await _change(() {
      if (!answers.containsKey(id)) throw StateError('Answer first');
      final key = course ? 'courseOpened' : 'revealed';
      final list = List<String>.from(data[key] as List);
      if (!list.contains(id)) {
        data[key] = [...list, id];
        added = true;
      }
    });
    if (added) {
      journey?.capture(
        course
            ? JourneyAction.abituriyentCourseOpened
            : JourneyAction.dailyProfileRevealed,
        'admission:person:$id',
        identity: 'people-v1:$actor:$id:${course ? 'course' : 'details'}',
      );
    }
  }
}
