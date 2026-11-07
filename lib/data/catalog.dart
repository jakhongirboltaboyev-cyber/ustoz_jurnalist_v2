import '../features/lesson_one/model.dart';

import 'dart:convert';

import '../features/fake_news/solo.dart';
import '../features/fake_news/engine.dart';
import '../features/fake_news/scenarios.dart';
import '../core/models.dart';
import '../core/engine.dart';
import '../core/content_catalog.dart';
import '../core/memory.dart';
import '../core/legacy.dart';

import 'package:flutter/material.dart';

import '../ui/design.dart';
import '../domain/ecosystem.dart';
import '../repositories/local_repository.dart';

class Course {
  final String title, description;
  final Color color;
  final IconData icon;
  final List<String> modules;
  final bool free;
  String get id => switch (title) {
    'Jurnalistika — ilk qadam' => 'course-journalism',
    'Abituriyent jurnalist' => 'course-applicant',
    _ => 'course-media',
  };
  const Course(
    this.title,
    this.description,
    this.color,
    this.icon,
    this.modules,
    this.free,
  );
}

const courses = [
  Course(
    'Jurnalistika — ilk qadam',
    'Jurnalistika asoslari, janrlar va matn yozish.',
    Palette.blue,
    Icons.menu_book_rounded,
    [
      'Jurnalistik darslar',
      'Notiqlik',
      'Reportyorlik',
      'Maqola yozish',
      'Intervyu',
    ],
    true,
  ),
  Course(
    'Abituriyent jurnalist',
    'Ijodiy imtihon va kasbiy suhbatga tayyorgarlik.',
    Palette.red,
    Icons.edit_note_rounded,
    ['Esse', 'Suhbat'],
    false,
  ),
  Course(
    'Ilk qadam media',
    'Amaliy media ko‘nikmalari va shaxsiy brend.',
    Palette.green,
    Icons.videocam_rounded,
    ['Ishonchli gapirish', 'Kamera bilan ishlash'],
    false,
  ),
];

class DemoState extends ChangeNotifier {
  final LocalRepository repository;
  CoreMemory core = CoreMemory();
  User user = User();
  bool moduleSyncConsent = false;
  final Map<String, Map<String, dynamic>> moduleStores = {};
  UserPreferences preferences = UserPreferences();
  CVProfile cv = CVProfile();
  LegoProfile lego = LegoProfile();
  final Set<String> completed = {};
  final Set<String> saved = {};
  final List<TestAttempt> attempts = [];
  final List<FakeRoundResult> fakeNewsRounds = [];
  final List<SoloRecord> soloRecords = [];
  SoloGame? soloSession;
  final List<LearningProgress> progress = [];
  final List<RatingEvent> ratingEvents = [];
  final List<Achievement> achievements = [];
  final List<Map<String, dynamic>> simulations = [];
  FirstLessonProgress firstLesson = FirstLessonProgress();
  final List<PortfolioItem> portfolioItems = [];
  final ratingPolicy = const RatingPolicy();
  String? saveError;
  String? recoveryNotice;
  final Map<String, dynamic> quarantined = {};
  final List<String> discussionReplies = [];
  void acknowledgeRecovery() {
    recoveryNotice = null;
    notifyListeners();
  }

  void addDiscussionReply(String text) {
    final value = text.trim();
    if (value.isEmpty || value.length > 500 || readOnly) return;
    discussionReplies.add(value);
    changed();
  }

  bool readOnly = false;
  bool _disposed = false;
  Future<void> _pending = Future.value();
  DemoState({LocalRepository? repository})
    : repository = repository ?? MemoryRepository();
  String get name => user.name;
  String get profession => user.profession;
  String get city => user.city;
  String get userId => user.id;
  String day(DateTime now) =>
      '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  static Future<DemoState> restore(LocalRepository repository) async {
    final state = DemoState(repository: repository);
    try {
      final j = await repository.read();
      if (repository is FileRepository && repository.recoveredFromBackup) {
        state.recoveryNotice =
            'Oldingi zaxiradan ma’lumotlar tiklandi. Asl fayl saqlab qolinadi.';
      }
      if (j != null) {
        if (j['schemaVersion'] != 1) {
          throw const FormatException('Snapshot version');
        }
        state.moduleSyncConsent = j['moduleSyncConsent'] == true;
        final modules = j['moduleStores'];
        if (modules is Map) {
          for (final name in ['notiqlik', 'admission', 'journey']) {
            if (modules[name] is Map && modules[name]['schemaVersion'] == 1) {
              state.moduleStores[name] = Map<String, dynamic>.from(
                modules[name],
              );
            }
          }
        }
        state.user = User.fromJson(Map<String, dynamic>.from(j['user'] as Map));
        state.cv = CVProfile.fromJson(
          Map<String, dynamic>.from(j['cv'] as Map),
        );
        if (state.cv.userId != state.user.id || state.user.id.trim().isEmpty) {
          throw const FormatException('Invalid user identity');
        }
        state.quarantined.addAll(
          Map<String, dynamic>.from(j['quarantined'] as Map? ?? {}),
        );
        void preserve(String key, dynamic original) {
          if (!state.quarantined.containsKey(key) ||
              jsonEncode(state.quarantined[key]) == jsonEncode(original)) {
            state.quarantined[key] = original;
          } else {
            var index = 1;
            while (state.quarantined.containsKey('$key:recovery:$index')) {
              index++;
            }
            state.quarantined['$key:recovery:$index'] = original;
          }
        }

        if (j['journalismLessonOne'] != null) {
          try {
            state.firstLesson = FirstLessonProgress.fromJson(
              Map<String, dynamic>.from(j['journalismLessonOne'] as Map),
            );
          } catch (_) {
            preserve('journalismLessonOne', j['journalismLessonOne']);
          }
        }

        final replies = j['discussionReplies'];
        if (replies is List) {
          state.discussionReplies.addAll(replies.whereType<String>());
          if (replies.any((r) => r is! String)) {
            preserve('discussionReplies', replies);
          }
        } else if (replies != null) {
          preserve('discussionReplies', replies);
        }
        void isolate(String key, void Function() load, dynamic original) {
          try {
            load();
          } catch (_) {
            preserve(key, original);
            state.recoveryNotice = 'Ayrim o‘yin yozuvlari alohida saqlandi. Profil va CV ochiq; asl yozuvlar o‘chirilmagan.';
          }
        }

        final records = j['soloRecords'];
        if (records is List) {
          for (var i = 0; i < records.length; i++) {
            isolate('soloRecords:$i', () {
              final r = SoloRecord.fromJson(
                Map<String, dynamic>.from(records[i] as Map),
              );
              if (state.soloRecords.any((x) => x.id == r.id)) {
                throw const FormatException('Duplicate SOLO result');
              }
              state.soloRecords.add(r);
            }, records[i]);
          }
        } else if (records != null) {
          preserve('soloRecords', records);
        }
        if (j['soloSession'] != null) {
          isolate(
            'soloSession',
            () => state.soloSession = SoloGame.fromJson(
              Map<String, dynamic>.from(j['soloSession'] as Map),
            ),
            j['soloSession'],
          );
        }
        final old = j['fakeNewsRounds'];
        if (old is List) {
          for (var i = 0; i < old.length; i++) {
            isolate('fakeNewsRounds:$i', () {
              final r = FakeRoundResult.fromJson(
                Map<String, dynamic>.from(old[i] as Map),
              );
              validateResult(r, ScenarioRepository.byId(r.scenarioId));
              if (state.fakeNewsRounds.any((x) => x.id == r.id)) {
                throw const FormatException('Duplicate result');
              }
              state.fakeNewsRounds.add(r);
            }, old[i]);
          }
        } else if (old != null) {
          preserve('fakeNewsRounds', old);
        }
        state.simulations.addAll(
          (j['simulations'] as List? ?? []).map(
            (x) => Map<String, dynamic>.from(x as Map),
          ),
        );
        state.achievements.addAll(
          (j['achievements'] as List? ?? []).map(
            (x) => Achievement(
              x['id'] as String,
              x['userId'] as String,
              x['title'] as String,
            ),
          ),
        );
        state.portfolioItems.addAll(
          (j['portfolioItems'] as List? ?? []).map(
            (x) => PortfolioItem(
              x['id'] as String,
              x['userId'] as String,
              x['title'] as String,
            ),
          ),
        );
        final pref = j['preferences'] as Map;
        state.preferences = UserPreferences(
          publicRanking: pref['publicRanking'] as bool,
          nickname: pref['nickname'] as String,
        );
        final lego = j['lego'] as Map;
        state.lego = LegoProfile(
          abilities: lego['abilities'] as String,
          actions: lego['actions'] as String,
          interests: lego['interests'] as String,
        );
        state.completed.addAll(List<String>.from(j['completed'] as List));
        state.saved.addAll(List<String>.from(j['saved'] as List));
        state.attempts.addAll(
          (j['attempts'] as List).map(
            (x) => TestAttempt.fromJson(Map<String, dynamic>.from(x as Map)),
          ),
        );
        state.progress.addAll(
          (j['progress'] as List).map(
            (x) => LearningProgress(
              x['userId'] as String,
              x['lessonId'] as String,
              x['completedAt'] as String,
            ),
          ),
        );
        state.ratingEvents.addAll(
          (j['ratingEvents'] as List).map(
            (x) => RatingEvent(
              x['id'] as String,
              x['userId'] as String,
              x['sourceId'] as String,
              x['kind'] as String,
              x['createdAt'] as String,
            ),
          ),
        );
        if (state.cv.template < 0 ||
            state.cv.template > 9 ||
            state.attempts.any((a) => a.userId != state.userId) ||
            state.progress.any((p) => p.userId != state.userId) ||
            state.ratingEvents.any((e) => e.userId != state.userId) ||
            state.achievements.any((a) => a.userId != state.userId) ||
            state.portfolioItems.any((p) => p.userId != state.userId)) {
          throw const FormatException('Invalid local identity');
        }
        if (state.quarantined.isNotEmpty) {
          state.recoveryNotice ??=
              'Ayrim yozuvlar alohida saqlandi; asosiy ma’lumotlar tiklandi.';
        }
        state._coreActivities.addAll(
          Map<String, String>.from(j['activitySessions'] as Map? ?? {}),
        );
        state.core = j['core'] == null
            ? migrateLegacyCore(j)
            : CoreMemory.fromJson(Map<String, dynamic>.from(j['core'] as Map));
      }
    } catch (_) {
      state.firstLesson = FirstLessonProgress();
      state.core = CoreMemory();
      state.user = User();
      state.cv = CVProfile();
      state.preferences = UserPreferences();
      state.lego = LegoProfile();
      state.completed.clear();
      state.saved.clear();
      state.attempts.clear();
      state.progress.clear();
      state.ratingEvents.clear();
      state.simulations.clear();
      state.fakeNewsRounds.clear();
      state.soloRecords.clear();
      state.soloSession = null;
      state.achievements.clear();
      state.portfolioItems.clear();
      state.readOnly = true;
      state.saveError = 'Lokal ma’lumotni o‘qib bo‘lmadi. Asl fayl saqlandi; yozish o‘chirilgan.';
    }
    return state;
  }

  Map<String, dynamic> toJson() => {
    'schemaVersion': 1,
    'moduleSyncConsent': moduleSyncConsent,
    'moduleStores': moduleStores,
    'journalismLessonOne': firstLesson.toJson(),
    'quarantined': quarantined,
    'discussionReplies': discussionReplies.toList(),
    'activitySessions': Map<String, String>.from(_coreActivities),
    'core': core.toJson(),
    'soloRecords': soloRecords.map((r) => r.toJson()).toList(),
    'soloSession': soloSession?.toJson(),
    'fakeNewsRounds': fakeNewsRounds.map((r) => r.toJson()).toList(),
    'user': user.toJson(),
    'cv': cv.toJson(),
    'preferences': preferences.toJson(),
    'lego': lego.toJson(),
    'completed': completed.toList(),
    'saved': saved.toList(),
    'attempts': attempts.map((x) => x.toJson()).toList(),
    'progress': progress.map((x) => x.toJson()).toList(),
    'simulations': simulations
        .map((s) => Map<String, dynamic>.from(s))
        .toList(),
    'achievements': achievements
        .map(
          (a) => {
            'id': a.id,
            'userId': a.userId,
            'title': a.title,
            'serverVerified': false,
          },
        )
        .toList(),
    'portfolioItems': portfolioItems
        .map(
          (p) => {
            'id': p.id,
            'userId': p.userId,
            'title': p.title,
            'serverVerified': false,
          },
        )
        .toList(),
    'ratingEvents': ratingEvents.map((x) => x.toJson()).toList(),
  };
  void changed() {
    if (!_disposed) {
      notifyListeners();
    }
    if (readOnly) {
      return;
    }
    final snapshot = jsonDecode(jsonEncode(toJson())) as Map<String, dynamic>;
    _pending = _pending
        .then((_) => repository.write(snapshot))
        .then((_) {
          if (saveError != null) {
            saveError = null;
            if (!_disposed) {
              notifyListeners();
            }
          }
        })
        .catchError((Object error) {
          saveError = 'Saqlash bajarilmadi. Ma’lumot hozir xotirada; qayta urinib ko‘ring.';
          if (!_disposed) {
            notifyListeners();
          }
        });
  }

  Future<void> flush() async {
    await _pending;
    if (saveError != null) {
      throw StateError(saveError!);
    }
  }

  /// Read only the legacy activity section even when an unrelated CV field fails.
  Future<CoreMemory?> recoverActivityMemory() async {
    try {
      final snapshot = await repository.read();
      final raw = snapshot?['core'];
      if (raw is Map) {
        return CoreMemory.fromJson(Map<String, dynamic>.from(raw));
      }
    } catch (_) {
      /* Keep the original repository untouched. */
    }
    return null;
  }

  bool journeyManaged = false;
  void Function(ActivityEvent)? _journeyObserver;
  final List<ActivityEvent> _journeyPending = [];
  void Function(ActivityEvent)? get journeyObserver => _journeyObserver;
  set journeyObserver(void Function(ActivityEvent)? value) {
    _journeyObserver = value;
    if (value != null) {
      final pending = List<ActivityEvent>.of(_journeyPending);
      _journeyPending.clear();
      for (final e in pending) {
        try {
          value(e);
        } catch (_) {}
      }
    }
  }

  String _coreSession = '';
  final Map<String, String> _coreActivities = {};
  List<ContentMetadata> get recommendationCatalog => coreCatalog(
    cvIncomplete: [
      cv.about,
      cv.experience,
      cv.education,
      cv.skills,
    ].any((x) => x.trim().isEmpty),
  );
  RecommendationDecision? get todayStep => core.current;
  void startCoreSession({DateTime? now}) {
    if (journeyManaged || _coreSession.isNotEmpty || readOnly) return;
    final at = now ?? DateTime.now();
    _coreSession =
        'session:${at.microsecondsSinceEpoch}:${core.nextId('launch')}';
    core.record(
      ActivityEvent(
        id: _coreSession,
        contentId: 'app',
        sessionId: _coreSession,
        day: localDay(at),
        at: at,
        type: CoreEventType.visit,
        kind: ActivityKind.dailyTest,
      ),
    );
    refreshCore(now: at);
  }

  void refreshCore({DateTime? now}) {
    if (journeyManaged || readOnly) return;
    RecommendationEngine(core)
        .decide(recommendationCatalog, now ?? DateTime.now());
    changed();
  }

  bool recordCoreEvent(ActivityEvent event) {
    if (journeyManaged) {
      if (journeyObserver != null) {
        try {
          journeyObserver!(event);
        } catch (_) {}
      } else {
        _journeyPending.add(
          ActivityEvent(
            id: event.id,
            contentId: event.contentId,
            sessionId: event.sessionId,
            day: event.day,
            at: event.at,
            type: event.type,
            kind: event.kind,
            outcomes: event.outcomes,
          ),
        );
      }
      return true;
    }
    try {
      journeyObserver?.call(event);
    } catch (_) {}
    if (readOnly ||
        !recommendationCatalog.any((c) => c.id == event.contentId)) {
      return false;
    }
    final metadata = recommendationCatalog.firstWhere(
      (c) => c.id == event.contentId,
    );
    final knownTopics = {
      ...demoTopics.map((t) => t.id),
      ...recommendationCatalog.expand((c) => c.topics),
    };
    if (event.kind != metadata.kind ||
        event.outcomes.keys.any((k) => !knownTopics.contains(k))) {
      return false;
    }
    final added = core.record(event);
    if (added) changed();
    return added;
  }

  String beginCoreActivity(String contentId, {DateTime? now}) {
    if (journeyManaged) {
      return 'journey:${(now ?? DateTime.now()).microsecondsSinceEpoch}';
    }
    final at = now ?? DateTime.now();
    final content = recommendationCatalog.where((c) => c.id == contentId);
    if (readOnly || content.isEmpty || !core.preferences.enabled) return '';
    final session = core.nextId('activity');
    _coreActivities[contentId] = session;
    final c = content.first;
    recordCoreEvent(
      ActivityEvent(
        id: '$session:start',
        contentId: contentId,
        sessionId: session,
        day: localDay(at),
        at: at,
        type:
            (c.kind == ActivityKind.lesson && core.completed(contentId)) ||
                c.kind == ActivityKind.course ||
                c.kind == ActivityKind.media ||
                [
                  ActivityKind.lego,
                  ActivityKind.spelling,
                  ActivityKind.transliteration,
                ].contains(c.kind)
            ? CoreEventType.opened
            : CoreEventType.started,
        kind: c.kind,
      ),
    );
    return session;
  }

  void _finishCore(
    String contentId, {
    String? id,
    DateTime? now,
    Map<String, bool> outcomes = const {},
    FictionalGameDetails? game,
  }) {
    final c = recommendationCatalog.where((x) => x.id == contentId);
    if (c.isEmpty) return;
    final at = now ?? DateTime.now();
    if (journeyManaged) {
      recordCoreEvent(
        ActivityEvent(
          id: id ?? 'completion:${at.microsecondsSinceEpoch}',
          contentId: contentId,
          sessionId: 'direct:${at.microsecondsSinceEpoch}',
          day: localDay(at),
          at: at,
          type: CoreEventType.completed,
          kind: c.first.kind,
          outcomes: outcomes,
        ),
      );
      return;
    }
    final pending = core.pending
        .where((e) => e.contentId == contentId)
        .toList();
    final session =
        _coreActivities.remove(contentId) ??
        (pending.isEmpty ? core.nextId('direct') : pending.last.sessionId);
    recordCoreEvent(
      ActivityEvent(
        id: id ?? '$session:end',
        contentId: contentId,
        sessionId: session,
        day: localDay(at),
        at: at,
        type: CoreEventType.completed,
        kind: c.first.kind,
        outcomes: outcomes,
        game: game,
      ),
    );
    refreshCore(now: at);
  }

  void acceptStep(RecommendationDecision decision, {DateTime? now}) {
    if (readOnly) return;
    if (core.respond(decision, FeedbackKind.accepted, now ?? DateTime.now())) {
      changed();
    }
  }

  void dismissStep({DateTime? now}) {
    if (readOnly || core.current == null) return;
    core.respond(core.current!, FeedbackKind.dismissed, now ?? DateTime.now());
    refreshCore(now: now);
  }

  void courseInterest(String id) {
    if (readOnly ||
        !recommendationCatalog.any(
          (c) => c.id == id && c.kind == ActivityKind.course,
        )) {
      return;
    }
    final at = DateTime.now();
    recordCoreEvent(
      ActivityEvent(
        id: 'interest:$id:${localDay(at)}',
        contentId: id,
        sessionId: _coreActivities[id] ?? core.nextId('interest'),
        day: localDay(at),
        at: at,
        type: CoreEventType.interest,
        kind: ActivityKind.course,
      ),
    );
  }

  void setCoreEnabled(bool value) {
    if (readOnly) return;
    core.preferences.enabled = value;
    core.currentDecisionId = null;
    if (value) {
      refreshCore();
    } else {
      changed();
    }
  }

  Future<void> clearPersonalization() async {
    if (readOnly) throw StateError('Read-only snapshot');
    core.clear(DateTime.now());
    _coreActivities.clear();
    // Two snapshots remove old personalization from .previous as well.
    changed();
    await flush();
    changed();
    await flush();
  }

  void retrySave() => changed();

  void event(String id, String source, String kind) {
    if (ratingEvents.any((x) => x.id == id)) {
      return;
    }
    ratingEvents.add(
      RatingEvent(id, userId, source, kind, DateTime.now().toIso8601String()),
    );
  }

  void readFirstLessonChapter(String id) {
    if (readOnly || !firstJournalismChapterIds.contains(id)) return;
    if (firstLesson.read.add(id)) changed();
  }

  void saveFirstLessonGame(LessonGame game) {
    if (readOnly) throw StateError('Local storage is read-only');
    // Re-validate a snapshot; old attempts can never mutate with a replay.
    final snapshot = LessonGame.fromJson(game.toJson());
    if (snapshot.finished) {
      firstLesson.draft = null;
      if (!firstLesson.attempts.any((a) => a.game.id == snapshot.id)) {
        firstLesson.attempts.add(
          LessonAttempt(snapshot, DateTime.now().toIso8601String()),
        );
        _finishCore(
          firstJournalismGameId,
          id: 'lesson-practice:${snapshot.id}',
          outcomes: snapshot.outcomes,
        );
      }
    } else {
      firstLesson.draft = snapshot;
    }
    changed();
  }

  void completeFirstLesson() {
    if (readOnly || !firstLesson.readyToComplete) return;
    complete(firstJournalismLessonId);
  }

  void complete(String lesson) {
    if (!completed.add(lesson)) {
      return;
    }
    progress.add(
      LearningProgress(userId, lesson, DateTime.now().toIso8601String()),
    );
    event('lesson:$userId:$lesson', lesson, 'lesson_completed');
    _finishCore(lesson, id: 'lesson:$lesson');
    changed();
  }

  TestAttempt finishTest(
    List<int> answers, {
    DateTime? now,
    String kind = 'daily',
  }) {
    if (answers.length != dailyQuestions.length ||
        answers.asMap().entries.any(
          (e) => e.value < 0 || e.value >= dailyQuestions[e.key].options.length,
        )) {
      throw ArgumentError('Answer every question once');
    }
    final date = now ?? DateTime.now();
    final dateKey = day(date);
    final primary =
        kind == 'daily' &&
        !attempts.any(
          (x) => x.day == dateKey && x.primary && x.kind == 'daily',
        );
    final attempt = TestAttempt(
      id: '$userId:${date.microsecondsSinceEpoch}:${attempts.length}',
      userId: userId,
      day: dateKey,
      kind: kind,
      questionIds: dailyQuestions.map((x) => x.id).toList(),
      answers: List.unmodifiable(answers),
      correct: answers
          .asMap()
          .entries
          .where((e) => e.value == dailyQuestions[e.key].correct)
          .length,
      primary: primary,
      completedAt: date.toIso8601String(),
    );
    attempts.add(attempt);
    _finishCore(
      'daily-v1',
      id: 'attempt:${attempt.id}',
      now: date,
      outcomes: {
        for (var i = 0; i < dailyQuestions.length; i++)
          dailyQuestions[i].topicId: answers[i] == dailyQuestions[i].correct,
      },
    );
    if (primary &&
        attempt.correct == 5 &&
        !achievements.any((a) => a.id == 'first-perfect-demo')) {
      achievements.add(Achievement('first-perfect-demo', userId, 'Test: 5/5'));
    }
    if (primary) {
      event('daily:$userId:$dateKey', attempt.id, 'daily_completed');
    }
    changed();
    return attempt;
  }

  void saveSoloSession(SoloGame? game) {
    if (readOnly) throw StateError('Read-only snapshot');
    soloSession = game;
    changed();
  }

  void saveSoloRecord(SoloRecord record) {
    if (readOnly) throw StateError('Read-only snapshot');
    final r = SoloRecord.fromJson(record.toJson());
    if (soloRecords.any((x) => x.id == r.id)) return;
    soloRecords.add(r);
    soloSession = null;
    if (r.game.coreSessionId != null) {
      _coreActivities['fake-news:${r.game.scenarioId}'] = r.game.coreSessionId!;
    }
    _finishCore(
      'fake-news:${r.game.scenarioId}',
      id: 'solo:${r.id}',
      now: DateTime.parse(r.completedAt),
      outcomes: {
        'source':
            !r.game.errors.contains('wrong-classification') &&
            r.game.checked.isNotEmpty,
      },
      game: FictionalGameDetails(
        role: r.game.role.name,
        scenarioId: r.game.scenarioId,
        decision: 'vote:${r.game.votes[0]}:${r.game.won}',
        checks: r.game.checked,
        mistakes: r.game.errors,
        gameScore: r.game.score,
        impression: r.game.article,
        tactic: r.game.tactic,
      ),
    );
    changed();
  }

  void recordSimulation(bool correct) {
    simulations.add({
      'userId': userId,
      'correct': correct,
      'completedAt': DateTime.now().toIso8601String(),
    });
    event('simulation:$userId:source-v1', 'source-v1', 'simulation_completed');
    _finishCore('source-v1', outcomes: {'source': correct});
    changed();
  }

  void toggleSave(String title) {
    if (!saved.add(title)) {
      saved.remove(title);
    }
    final ids = {
      'Manbani tekshirish: 5 muhim savol': 'media-source',
      'Reportaj tayyorlash uchun qo‘llanma': 'media-report',
      'Media etikasi va mas’uliyat': 'media-ethics',
    };
    final id = ids[title];
    if (id != null) {
      final at = DateTime.now();
      recordCoreEvent(
        ActivityEvent(
          id: core.nextId('save'),
          contentId: id,
          sessionId: _coreActivities[id] ?? 'saved',
          day: localDay(at),
          at: at,
          type: saved.contains(title)
              ? CoreEventType.saved
              : CoreEventType.unsaved,
          kind: ActivityKind.media,
        ),
      );
    }
    changed();
  }

  void updateProfile(String value, String role, String location) {
    if (value.trim().isEmpty) {
      throw ArgumentError('Name required');
    }
    user.name = value;
    user.profession = role;
    user.city = location;
    cv.fullName = value;
    cv.profession = role;
    cv.city = location;
    changed();
  }

  void updateCv(CVProfile value) {
    if (value.fullName.trim().isEmpty ||
        value.profession.trim().isEmpty ||
        value.template < 0 ||
        value.template > 9) {
      throw ArgumentError('Invalid CV');
    }
    if (value.userId != userId) {
      throw ArgumentError('CV owner mismatch');
    }
    portfolioItems.removeWhere((p) => p.id == '$userId:cv-portfolio');
    if (value.portfolio.trim().isNotEmpty) {
      portfolioItems.add(
        PortfolioItem('$userId:cv-portfolio', userId, value.portfolio),
      );
    }
    final wasComplete = [
      cv.about,
      cv.experience,
      cv.education,
      cv.skills,
    ].every((s) => s.trim().isNotEmpty);
    cv = value;
    final isComplete = [
      cv.about,
      cv.experience,
      cv.education,
      cv.skills,
    ].every((s) => s.trim().isNotEmpty);
    if (isComplete && !wasComplete) _finishCore('cv-profile');
    user.name = value.fullName;
    user.profession = value.profession;
    user.city = value.city;
    changed();
  }

  bool setNickname(String value) {
    final nick = value.trim().toLowerCase();
    if (!RegExp(r'^[a-z0-9_]{3,24}$').hasMatch(nick) ||
        demoRanking.any((x) => x.nickname == nick)) {
      return false;
    }
    preferences.nickname = nick;
    changed();
    return true;
  }

  void visibility(bool value) {
    preferences.publicRanking = value;
    changed();
  }

  void updateLego(String abilities, String actions, String interests) {
    lego = LegoProfile(
      abilities: abilities,
      actions: actions,
      interests: interests,
    );
    cv.skills = abilities;
    changed();
  }

  PublicProfile? get ownPublicProfile => preferences.publicRanking
      ? PublicProfile(preferences.nickname, 0, 0, 'Hisoblanmagan')
      : null;
  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

const demoRanking = <PublicProfile>[];
