const firstJournalismLessonId = 'lesson-journalism-01';
const firstJournalismGameId = 'lesson-journalism-01:practice';
const firstJournalismVideo = 'https://www.youtube.com/watch?v=qjmt9NFW__0';
const firstJournalismChapterIds = {
  'photo',
  'reputation',
  'history',
  'profession',
  'responsibility',
  'pentagon',
  'watergate',
  'truth',
  'conclusion',
};

class LessonEvidence {
  final String id, title, detail;
  final bool primary;
  const LessonEvidence(this.id, this.title, this.detail, this.primary);
}

const lessonEvidence = [
  LessonEvidence(
    'original',
    'Asl surat',
    'Tadbir albomidagi to‘liq kadr. Surat tagida ochiq media uchrashuvi sanasi va joyi bor. Bu shaxsiy munosabatni isbotlamaydi.',
    true,
  ),
  LessonEvidence(
    'program',
    'Tadbir dasturi',
    'Tashkilotchining ochiq dasturida ikkala inson ham tadbir ishtirokchisi sifatida ko‘rsatilgan. Joy va sana albom bilan mos.',
    true,
  ),
  LessonEvidence(
    'reply',
    'Tomonlarning izohi',
    'Tashkilotchi va suratdagi ishtirokchilar bu umumiy tadbir ekanini aytishdi. Izohni dalil va sana bilan solishtiramiz; uni yolg‘iz o‘zi yakuniy isbot demaymiz.',
    true,
  ),
  LessonEvidence(
    'comments',
    'Minglab izohlar',
    'Izohlar odamlarning munosabatini ko‘rsatadi. Ularning soni da’voning rostligini isbotlamaydi.',
    false,
  ),
  LessonEvidence(
    'repost',
    'Anonim qayta ulashish',
    'Sahifa asl suratga havola bermagan, sanani ham ko‘rsatmagan. Bir postni ko‘p takrorlash mustaqil tasdiq emas.',
    false,
  ),
];

class LessonDecision {
  final String title, question, explanation, topic;
  final List<String> options;
  final int correct;
  const LessonDecision(
    this.title,
    this.question,
    this.options,
    this.correct,
    this.explanation,
    this.topic,
  );
}

const lessonDecisions = [
  LessonDecision(
    'Faktni ajrating',
    'Bir tadbirda yonma-yon tushilgan surat nimani tasdiqlaydi?',
    [
      'Ular shu kadrda birga ko‘ringanini',
      'Ular o‘rtasida yashirin munosabat borligini',
      'Vazir qonunni buzganini',
    ],
    0,
    'Suratda ko‘ringan holat — kuzatuv. Insonlarning shaxsiy munosabati haqidagi gap esa qo‘shimcha dalilsiz taxmin.',
    'facts',
  ),
  LessonDecision(
    'Dalilga qarab xulosa',
    'Endi qanday xulosa adolatli?',
    [
      'Vazirning aybsizligi barcha masalada isbotlandi',
      'Surat tadbir kontekstiga ega; shaxsiy munosabat haqidagi da’voga yetarli dalil yo‘q',
      'Ko‘pchilik shubhalansa, ayblov rost bo‘ladi',
    ],
    1,
    'Tadbir konteksti va izohlarni aytamiz. Yetarli dalil yo‘qligi boshqa barcha masalada mutlaq oqlov ham, ayblov ham emas.',
    'source',
  ),
  LessonDecision(
    'Sarlavhani tanlang',
    'Qaysi sarlavha tekshirilgan ma’lumotga mos?',
    [
      'Vazir atrofida yangi janjal!',
      'Vazirning barcha sirlari fosh bo‘ldi',
      'Tadbir surati kontekstsiz tarqaldi: shaxsiy munosabatga dalil keltirilmagan',
    ],
    2,
    'Sarlavha materialdagi dalildan kattaroq da’vo qilmasligi kerak. Savol belgisi ham asossiz ayblovni oqlamaydi.',
    'lead',
  ),
  LessonDecision(
    'Xatoni tuzating',
    'Sahifangiz avval shubhali talqinni ulashgan. Endi nima qilasiz?',
    [
      'Izohsiz o‘chirib, hech narsa bo‘lmagandek davom etaman',
      'Xatoni ochiq ko‘rsatib, asl kontekst va tekshirilgan izohni e’lon qilaman',
      'E’tiborni boshqa shov-shuvga buraman',
    ],
    1,
    'Xatoni yashirish yoki mavzuni almashtirish haqiqatni tiklamaydi. Tuzatish aniq, ko‘rinadigan va manbali bo‘lishi kerak.',
    'ethics',
  ),
];

/// A five-stage fictional exercise. Choices are locked after feedback.
class LessonGame {
  final String id;
  int stage;
  final List<int> answers;
  final Set<String> inspected;
  LessonGame({
    required this.id,
    this.stage = 0,
    List<int>? answers,
    Set<String>? inspected,
  }) : answers = answers ?? List.filled(4, -1),
       inspected = inspected ?? {};
  bool get finished => stage == 5;
  bool get evidenceStage => stage == 1;
  int get questionIndex => stage == 0 ? 0 : stage - 1;
  bool get canAdvance =>
      !finished &&
      (evidenceStage ? inspected.length == 3 : answers[questionIndex] >= 0);
  void choose(int choice) {
    if (finished || evidenceStage || answers[questionIndex] >= 0) {
      throw StateError('Decision unavailable');
    }
    if (choice < 0 || choice >= lessonDecisions[questionIndex].options.length) {
      throw RangeError('Invalid choice');
    }
    answers[questionIndex] = choice;
  }

  void inspect(String id) {
    if (!evidenceStage ||
        inspected.length >= 3 ||
        inspected.contains(id) ||
        !lessonEvidence.any((e) => e.id == id)) {
      throw StateError('Evidence unavailable');
    }
    inspected.add(id);
  }

  void advance() {
    if (!canAdvance) throw StateError('Finish current task');
    stage++;
  }

  int get evidenceScore =>
      (lessonEvidence
                  .where((e) => e.primary && inspected.contains(e.id))
                  .length *
              20 /
              3)
          .round();
  int get score =>
      evidenceScore +
      [
        for (var i = 0; i < 4; i++)
          if (answers[i] == lessonDecisions[i].correct) 20,
      ].fold(0, (a, b) => a + b);
  Map<String, bool> get outcomes => {
    for (var i = 0; i < 4; i++)
      lessonDecisions[i].topic: answers[i] == lessonDecisions[i].correct,
    'source': answers[1] == lessonDecisions[1].correct && evidenceScore == 20,
  };
  Map<String, dynamic> toJson() => {
    'id': id,
    'stage': stage,
    'answers': answers,
    'inspected': inspected.toList(),
  };
  factory LessonGame.fromJson(Map<String, dynamic> j) {
    final g = LessonGame(
      id: j['id'] as String,
      stage: j['stage'] as int,
      answers: List<int>.from(j['answers'] as List),
      inspected: Set<String>.from(j['inspected'] as List),
    );
    if (g.id.isEmpty ||
        g.id.length > 160 ||
        g.stage < 0 ||
        g.stage > 5 ||
        g.answers.length != 4 ||
        g.inspected.length > 3 ||
        g.inspected.any((id) => !lessonEvidence.any((e) => e.id == id)) ||
        g.answers.any((a) => a < -1 || a > 2)) {
      throw const FormatException('Invalid lesson game');
    }
    if (g.stage >= 2 && g.inspected.length != 3) {
      throw const FormatException('Missing evidence');
    }
    for (var i = 0; i < 4; i++) {
      final questionStage = i == 0 ? 0 : i + 1;
      if ((questionStage < g.stage && g.answers[i] < 0) ||
          (questionStage > g.stage && g.answers[i] >= 0)) {
        throw const FormatException('Inconsistent lesson stage');
      }
    }
    if (g.stage == 0 && g.inspected.isNotEmpty) {
      throw const FormatException('Premature evidence');
    }
    return g;
  }
}

class LessonAttempt {
  final LessonGame game;
  final String completedAt;
  LessonAttempt(this.game, this.completedAt);
  Map<String, dynamic> toJson() => {
    'game': game.toJson(),
    'completedAt': completedAt,
  };
  factory LessonAttempt.fromJson(Map<String, dynamic> j) {
    final g = LessonGame.fromJson(Map<String, dynamic>.from(j['game'] as Map));
    final at = j['completedAt'] as String;
    if (!g.finished || DateTime.tryParse(at) == null) {
      throw const FormatException('Invalid attempt');
    }
    return LessonAttempt(g, at);
  }
}

class FirstLessonProgress {
  final Set<String> read;
  LessonGame? draft;
  final List<LessonAttempt> attempts;
  FirstLessonProgress({
    Set<String>? read,
    this.draft,
    List<LessonAttempt>? attempts,
  }) : read = read ?? {},
       attempts = attempts ?? [];
  bool get readyToComplete =>
      read.containsAll(firstJournalismChapterIds) && attempts.isNotEmpty;
  int? get bestScore => attempts.isEmpty
      ? null
      : attempts.map((a) => a.game.score).reduce((a, b) => a > b ? a : b);
  Map<String, dynamic> toJson() => {
    'version': 1,
    'read': read.toList(),
    'draft': draft?.toJson(),
    'attempts': attempts.map((a) => a.toJson()).toList(),
  };
  factory FirstLessonProgress.fromJson(Map<String, dynamic> j) {
    if (j['version'] != 1) {
      throw const FormatException('Unknown lesson version');
    }
    final p = FirstLessonProgress(
      read: Set<String>.from(j['read'] as List),
      draft: j['draft'] == null
          ? null
          : LessonGame.fromJson(Map<String, dynamic>.from(j['draft'] as Map)),
      attempts: (j['attempts'] as List)
          .map(
            (a) => LessonAttempt.fromJson(Map<String, dynamic>.from(a as Map)),
          )
          .toList(),
    );
    if (!firstJournalismChapterIds.containsAll(p.read) ||
        p.draft?.finished == true ||
        p.attempts.map((a) => a.game.id).toSet().length != p.attempts.length) {
      throw const FormatException('Invalid lesson progress');
    }
    return p;
  }
}
