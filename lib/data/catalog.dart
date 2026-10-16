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
  UserPreferences preferences = UserPreferences();
  CVProfile cv = CVProfile();
  LegoProfile lego = LegoProfile();
  final Set<String> completed = {};
  final Set<String> saved = {};
  final List<TestAttempt> attempts = [];
  final List<LearningProgress> progress = [];
  final List<RatingEvent> ratingEvents = [];
  final List<Achievement> achievements = [];
  final List<Map<String, dynamic>> simulations = [];
  final List<PortfolioItem> portfolioItems = [];
  final ratingPolicy = const RatingPolicy();
  String? saveError;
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
      if (j != null) {
        if (j['schemaVersion'] != 1) {
          throw const FormatException('Snapshot version');
        }
        state.user = User.fromJson(Map<String, dynamic>.from(j['user'] as Map));
        state.cv = CVProfile.fromJson(
          Map<String, dynamic>.from(j['cv'] as Map),
        );
        if (state.cv.userId != state.user.id ||
            state.user.name.trim().isEmpty) {
          throw const FormatException('Invalid user identity');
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
        state.core = j['core'] == null
            ? migrateLegacyCore(j)
            : CoreMemory.fromJson(Map<String, dynamic>.from(j['core'] as Map));
      }
    } catch (_) {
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
      state.achievements.clear();
      state.portfolioItems.clear();
      state.readOnly = true;
      state.saveError = 'Lokal ma’lumotni o‘qib bo‘lmadi. Asl fayl saqlandi; yozish o‘chirilgan.';
    }
    return state;
  }

  Map<String, dynamic> toJson() => {
    'schemaVersion': 1,
    'core': core.toJson(),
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
    final snapshot = toJson();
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

  void retrySave() => changed();
  void event(String id, String source, String kind) {
    if (ratingEvents.any((x) => x.id == id)) {
      return;
    }
    ratingEvents.add(
      RatingEvent(id, userId, source, kind, DateTime.now().toIso8601String()),
    );
  }

  void complete(String lesson) {
    if (!completed.add(lesson)) {
      return;
    }
    progress.add(
      LearningProgress(userId, lesson, DateTime.now().toIso8601String()),
    );
    event('lesson:$userId:$lesson', lesson, 'lesson_completed');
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
    if (primary &&
        attempt.correct == 5 &&
        !achievements.any((a) => a.id == 'first-perfect-demo')) {
      achievements.add(
        Achievement('first-perfect-demo', userId, 'Demo test: 5/5'),
      );
    }
    if (primary) {
      event('daily:$userId:$dateKey', attempt.id, 'daily_completed');
    }
    changed();
    return attempt;
  }

  void recordSimulation(bool correct) {
    simulations.add({
      'userId': userId,
      'correct': correct,
      'completedAt': DateTime.now().toIso8601String(),
    });
    event('simulation:$userId:source-v1', 'source-v1', 'simulation_completed');
    changed();
  }

  void toggleSave(String title) {
    if (!saved.add(title)) {
      saved.remove(title);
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
    cv = value;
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

const demoRanking = [
  PublicProfile('qalam_01', 1, 94, 'Jurnalist'),
  PublicProfile('media_yol', 2, 87, 'Jurnalist'),
  PublicProfile('izlanuvchi', 3, 76, 'Jurnalist'),
  PublicProfile('yosh_muxbir', 4, 62, 'Xabardor'),
  PublicProfile('ilk_qadam', 5, 38, 'O‘rganuvchi'),
];
