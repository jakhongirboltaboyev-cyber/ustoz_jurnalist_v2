import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:crypto/crypto.dart';

import '../../repositories/local_repository_base.dart';
import '../memory.dart';
import '../models.dart';
import 'catalog.dart';
import 'planner.dart';

/// Optional future provider; absence never blocks local evidence or routes.
abstract interface class ProfessionalEvidenceGateway {
  bool get available;
  Future<void> submit(List<SkillEvidence> evidence);
}

class SkillEvidence {
  final String eventId, contentId, source;
  final DateTime at;
  const SkillEvidence(this.eventId, this.contentId, this.source, this.at);
}

class JourneyController extends ChangeNotifier {
  final LocalRepository repository;
  final String actor;
  final Future<void> Function(Map<String, dynamic>)? purge;
  final DateTime Function() now;
  final List<ContentMetadata> catalog;
  final List<VerifiedCourseOffer> offers;
  bool allowPaid = false;
  CoreMemory memory = CoreMemory();
  final Set<String> completed = {}, hidden = {}, interests = {};
  final Map<String, bool> links = {};
  bool ready = false, readOnly = false, _disposed = false;
  String? error, requested;
  Future<void> _queue = Future.value();
  JourneyController({
    required this.repository,
    required this.actor,
    this.purge,
    DateTime Function()? now,
    List<ContentMetadata>? catalog,
    this.offers = const [],
  }) : now = now ?? DateTime.now,
       catalog =
           catalog ??
           [
             ...journeyCatalog(),
             ...offers.where((o) => o.usable).map((o) => o.content),
           ];
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Map<String, dynamic> toJson() => {
    'schemaVersion': 1,
    'journeyVersion': 2,
    'actor': actor,
    'memory': memory.toJson(),
    'completed': completed.toList(),
    'hidden': hidden.toList(),
    'interests': interests.toList(),
    'links': links,
    'requested': requested,
    'allowPaid': allowPaid,
  };
  void _restore(Map<String, dynamic> j) {
    if (j['schemaVersion'] != 1 ||
        j['journeyVersion'] != 2 ||
        j['actor'] != actor) {
      throw const FormatException('Journey schema/owner');
    }
    memory = CoreMemory.fromJson(Map<String, dynamic>.from(j['memory'] as Map));
    completed
      ..clear()
      ..addAll(List<String>.from(j['completed'] as List));
    hidden
      ..clear()
      ..addAll(List<String>.from(j['hidden'] as List));
    interests
      ..clear()
      ..addAll(List<String>.from(j['interests'] as List));
    links
      ..clear()
      ..addAll(Map<String, bool>.from(j['links'] as Map));
    requested = j['requested'] as String?;
    allowPaid = j['allowPaid'] == true;
  }

  Future<void> load({CoreMemory? legacy}) async {
    try {
      final old = await repository.read();
      if (old != null) {
        _restore(old);
      } else if (legacy != null) {
        // No text, audio URI, game article, CV or account credentials cross migration.
        memory.preferences = CorePreferences(
          enabled: legacy.preferences.enabled,
          maxMinutes: legacy.preferences.maxMinutes,
        );
        final eventIds = <String, String>{};
        String hash(String value) =>
            sha256.convert(utf8.encode(value)).toString();
        for (final e in legacy.events.values) {
          if (!catalog.any((c) => c.id == e.contentId)) continue;
          final id = 'legacy:${hash(e.id)}';
          eventIds[e.id] = id;
          final action = e.type == CoreEventType.completed
              ? (e.kind == ActivityKind.dailyTest
                    ? 'quiz_completed'
                    : e.kind == ActivityKind.fakeNews
                    ? 'game_completed'
                    : 'lesson_completed')
              : 'opened';
          memory.record(
            ActivityEvent(
              id: id,
              contentId: e.contentId,
              sessionId: 'legacy:${hash(e.sessionId)}',
              day: e.day,
              at: e.at,
              type: e.type,
              kind: e.kind,
              outcomes: {
                for (final topic in e.outcomes.entries)
                  if (catalog.expand((c) => c.topics).contains(topic.key))
                    topic.key: topic.value,
              },
              actor: actor,
              action: action,
            ),
          );
          if (e.type == CoreEventType.completed &&
              e.kind == ActivityKind.lesson) {
            completed.add(e.contentId);
          }
        }
        for (final d in legacy.decisions.values) {
          if (!catalog.any((c) => c.id == d.contentId && c.available)) continue;
          final id = 'legacy-decision:${hash(d.id)}';
          memory.decisions[id] = RecommendationDecision(
            id: id,
            contentId: d.contentId,
            day: d.day,
            reason: 'Oldingi lokal tavsiya.',
            score: 0,
            evidence: d.evidence
                .where(eventIds.containsKey)
                .map((e) => eventIds[e]!)
                .toList(),
            factors: const {},
            ruleVersion: 'legacy-import',
          );
          for (final f in legacy.feedback.values.where(
            (f) => f.decisionId == d.id,
          )) {
            final fid = '$id:${f.kind.name}';
            memory.feedback[fid] = RecommendationFeedback(
              fid,
              id,
              f.day,
              f.kind,
            );
          }
          if (legacy.currentDecisionId == d.id) memory.currentDecisionId = id;
        }
        memory.migrated = true;
        memory.clearedAt = legacy.clearedAt;
      }
      ready = true;
      memory.prune(now());
      _plan();
      await repository.write(toJson());
    } catch (_) {
      readOnly = true;
      ready = true;
      error = 'Yadro xotirasi ochilmadi. Asl nusxa saqlandi; boshqa bo‘limlar ochiq.';
    }
    _notify();
  }

  String _safeId(String value) =>
      RegExp(
        r'^(?:stable:[a-f0-9]{64}|live:[0-9]+:e:[0-9]+|legacy:[a-f0-9]{64}|module-snapshot:[1-5]:[a-f0-9]{64}|safe:[a-f0-9]{64})$',
      ).hasMatch(value)
      ? value
      : 'safe:${sha256.convert(utf8.encode(value))}';
  ActivityEvent _sanitize(ActivityEvent e, {String? action}) => ActivityEvent(
    id: _safeId(e.id),
    contentId: e.contentId,
    sessionId: _safeId(e.sessionId),
    day: e.day,
    at: e.at,
    type: e.type,
    kind: e.kind,
    outcomes: Map.unmodifiable(e.outcomes),
    actor: actor,
    action:
        action ??
        (JourneyAction.values.map(eventName).contains(e.action) ||
                e.action == 'module_progress_restored'
            ? e.action
            : 'observed'),
    counters: Map.unmodifiable(e.counters),
  );
  Future<void> _change(void Function() change) {
    final task = _queue.then((_) async {
      if (!ready || readOnly) throw StateError('Journey unavailable');
      final before = jsonDecode(jsonEncode(toJson())) as Map<String, dynamic>;
      try {
        change();
        memory.prune(now());
        _plan();
        await repository.write(toJson());
        error = null;
        _notify();
      } catch (_) {
        _restore(before);
        error = 'Tavsiya xotiraga yozilmadi. Qayta urinib ko‘ring.';
        _notify();
        rethrow;
      }
    });
    _queue = task.catchError((Object _) {});
    return task;
  }

  void capture(
    JourneyAction action,
    String content, {
    String? identity,
    Map<String, int> counters = const {},
    Map<String, bool> outcomes = const {},
    DateTime? occurredAt,
  }) {
    if (!ready ||
        readOnly ||
        !memory.preferences.enabled ||
        links[moduleFor(content)] == false ||
        !catalog.any((c) => c.id == content)) {
      return;
    }
    const allowed = {
      'mixedScripts',
      'apostropheSuggestions',
      'findings',
      'reviewCount',
      'direction',
      'exercise',
      'cycles',
      'seconds',
      'durationMs',
      'correctAnswers',
      'questionCount',
    };
    if (counters.keys.any((k) => !allowed.contains(k)) ||
        counters.values.any((v) => v < 0 || v > 601000)) {
      return;
    }
    final at = occurredAt ?? now();
    final id = identity == null
        ? 'live:${at.microsecondsSinceEpoch}:${memory.nextId('e')}'
        : 'stable:${sha256.convert(utf8.encode('${eventName(action)}:$content:$identity'))}';
    final c = catalog.firstWhere((c) => c.id == content);
    final event = ActivityEvent(
      id: id,
      contentId: content,
      sessionId: id,
      day: localDay(at),
      at: at,
      type: eventType(action),
      kind: c.kind,
      actor: actor,
      action: eventName(action),
      counters: counters,
      outcomes: outcomes,
    );
    unawaited(record(event).catchError((Object _) {}));
  }

  Future<void> record(ActivityEvent event) => _change(() {
    const keys = {
      'mixedScripts',
      'apostropheSuggestions',
      'findings',
      'reviewCount',
      'direction',
      'exercise',
      'cycles',
      'seconds',
      'durationMs',
      'correctAnswers',
      'questionCount',
    };
    if (event.counters.keys.any((k) => !keys.contains(k)) ||
        event.counters.values.any((v) => v < 0 || v > 601000)) {
      return;
    }
    if (event.actor != actor ||
        links[moduleFor(event.contentId)] == false ||
        !catalog.any((c) => c.id == event.contentId) ||
        event.game != null) {
      return;
    }
    final topicIds = catalog.expand((c) => c.topics).toSet();
    if (event.outcomes.keys.any((t) => !topicIds.contains(t))) return;
    if (memory.record(_sanitize(event)) &&
        [
          'lesson_completed',
          'admission_lesson_completed',
        ].contains(event.action)) {
      completed.add(event.contentId);
    }
  });
  void legacy(ActivityEvent event) {
    if (event.type != CoreEventType.completed) return;
    final action = event.kind == ActivityKind.dailyTest
        ? JourneyAction.quizCompleted
        : event.kind == ActivityKind.fakeNews
        ? JourneyAction.gameCompleted
        : event.kind == ActivityKind.lesson
        ? JourneyAction.lessonCompleted
        : null;
    if (action != null) {
      capture(
        action,
        event.contentId,
        identity: event.id,
        outcomes: event.kind == ActivityKind.fakeNews
            ? const {}
            : event.outcomes,
        occurredAt: event.at,
      );
    }
  }

  List<RecommendationCandidate> get candidates =>
      const DailyActionPlanner().rank(
        memory,
        catalog,
        completed,
        hidden,
        interests,
        links,
        now(),
        requested: requested,
        offers: offers,
        allowPaid: allowPaid,
      );
  RecommendationDecision? get current => memory.current;
  bool get done =>
      current != null &&
      memory.feedback.containsKey('${current!.id}:completed');
  bool get visible =>
      current != null &&
      !hidden.contains(current!.contentId) &&
      !memory.feedback.containsKey('${current!.id}:dismissed');
  void _plan({bool force = false}) {
    if (!memory.preferences.enabled) {
      memory.currentDecisionId = null;
      return;
    }
    final ranked = candidates, old = current;
    if (!force &&
        old != null &&
        old.day == localDay(now()) &&
        catalog.any((c) => c.id == old.contentId && c.available) &&
        !hidden.contains(old.contentId) &&
        (!completed.contains(old.contentId) || done)) {
      if (done) return;
      if (memory.feedback.containsKey('${old.id}:accepted') &&
          !memory.feedback.containsKey('${old.id}:dismissed')) {
        return;
      }
      if (ranked.isNotEmpty &&
          ranked.first.content.id == old.contentId &&
          !memory.hasResponse(old.id)) {
        return;
      }
    }
    if (ranked.isEmpty) {
      memory.currentDecisionId = null;
      return;
    }
    final c = ranked.first;
    final decision = RecommendationDecision(
      id: memory.nextId('journey'),
      contentId: c.content.id,
      day: localDay(now()),
      reason: c.reason,
      score: c.score,
      evidence: c.evidence,
      factors: c.factors,
      ruleVersion: 'journey-rules-2',
    );
    memory.decisions[decision.id] = decision;
    memory.currentDecisionId = decision.id;
  }

  Future<void> accept() => _change(() {
    final d = current;
    if (d != null) {
      memory.respond(d, FeedbackKind.accepted, now());
      requested = d.contentId;
    }
  });
  Future<void> dismiss({bool hide = false}) => _change(() {
    final d = current;
    if (d != null) {
      final id = '${d.id}:dismissed';
      memory.feedback[id] = RecommendationFeedback(
        id,
        d.id,
        localDay(now()),
        FeedbackKind.dismissed,
      );
      if (hide) hidden.add(d.contentId);
      requested = null;
      memory.currentDecisionId = null;
    }
  });
  Future<void> choose(String content) => _change(() {
    if (!catalog.any(
          (c) =>
              c.id == content &&
              c.available &&
              (c.free || candidates.any((r) => r.content.id == content)),
        ) ||
        hidden.contains(content) ||
        links[moduleFor(content)] == false) {
      throw ArgumentError('Unavailable route');
    }
    requested = content;
    memory.currentDecisionId = null;
  });
  Future<void> configure({
    bool? enabled,
    int? minutes,
    String? interest,
    bool? selected,
    String? link,
    bool? linked,
    bool? paid,
  }) => _change(() {
    if (enabled != null) memory.preferences.enabled = enabled;
    if (paid != null) allowPaid = paid;
    if (minutes != null && [5, 10, 20].contains(minutes)) {
      memory.preferences = CorePreferences(
        enabled: memory.preferences.enabled,
        maxMinutes: minutes,
      );
    }
    if (interest != null &&
        [
          'speaking',
          'spelling',
          'source',
          'facts',
          'lead',
          'ethics',
        ].contains(interest)) {
      if (selected == true) {
        interests.add(interest);
      } else {
        interests.remove(interest);
      }
    }
    if (link != null &&
        [
          'notiqlik',
          'spelling',
          'transliteration',
          'teleprompter',
          'quiz',
          'learning',
          'fakeNews',
          'admission',
        ].contains(link)) {
      links[link] = linked ?? true;
    }
    memory.currentDecisionId = null;
  });
  Future<void> clearHistory() async {
    await _change(() {
      memory.clear(now());
      hidden.clear();
      requested = null;
    });
    if (purge != null) {
      await purge!(toJson());
    } else {
      await repository.write(toJson());
    }
  }

  Future<void> reconcileNotiqlik(
    Set<int> lessons,
    Set<String> exercises,
    int cycles,
  ) => _change(() {
    if (links['notiqlik'] == false || !memory.preferences.enabled) return;
    for (final n in lessons.where((n) => n >= 1 && n <= 5)) {
      completed.add('notiqlik:$n');
    }
    if (memory.clearedAt != null) return;
    for (var n = 1; n <= 5; n++) {
      if (lessons.contains(n)) continue;
      final items = exercises.where((x) => x.startsWith('$n:')).toList()
        ..sort();
      if (items.isEmpty && !(n == 2 && cycles > 0)) continue;
      final key = sha256
          .convert(utf8.encode('${items.join(',')}:${n == 2 ? cycles : 0}'))
          .toString();
      final at = now();
      memory.record(
        ActivityEvent(
          id: 'module-snapshot:$n:$key',
          contentId: 'notiqlik:$n',
          sessionId: 'module-snapshot:$n',
          day: localDay(at),
          at: at,
          type: CoreEventType.saved,
          kind: ActivityKind.lesson,
          actor: actor,
          action: 'module_progress_restored',
          counters: {'exercise': items.length},
        ),
      );
    }
  });
  Future<void> refresh() => _change(() {});
  Future<void> flush() => _queue;
  List<SkillEvidence> get evidence => memory.events.values
      .where((e) => e.type == CoreEventType.completed)
      .map(
        (e) => SkillEvidence(e.id, e.contentId, e.action ?? 'observed', e.at),
      )
      .toList();

  /// Explicit, additive transfer boundary. No auto-merging on login.
  Map<String, dynamic> exportForTransfer() =>
      jsonDecode(jsonEncode(toJson())) as Map<String, dynamic>;
  Future<void> importApproved(
    Map<String, dynamic> snapshot, {
    required bool confirmed,
  }) => _change(() {
    if (!confirmed || snapshot['journeyVersion'] != 2) {
      throw StateError('Explicit transfer approval required');
    }
    final source = CoreMemory.fromJson(
      Map<String, dynamic>.from(snapshot['memory'] as Map),
    );
    for (final event in source.events.values) {
      if (catalog.any((c) => c.id == event.contentId)) {
        memory.record(_sanitize(event));
      }
    }
    completed.addAll(
      List<String>.from(snapshot['completed'] as List).where(
        (id) => catalog.any((c) => c.id == id && c.kind == ActivityKind.lesson),
      ),
    );
  });
  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
