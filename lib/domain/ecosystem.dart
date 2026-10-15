/// IDs are stable across UI, repositories and future server adapters.
class Topic {
  final String id, title;
  const Topic(this.id, this.title);
}

class LearningLesson {
  final String id, topicId, courseId, title, text;
  final bool free;
  const LearningLesson(
    this.id,
    this.topicId,
    this.courseId,
    this.title,
    this.text, {
    this.free = true,
  });
}

class Question {
  final String id, topicId, lessonId, text, explanation;
  final List<String> options;
  final int correct;
  const Question(
    this.id,
    this.topicId,
    this.lessonId,
    this.text,
    this.options,
    this.correct,
    this.explanation,
  );
}

const demoTopics = [
  Topic('facts', 'Fakt va fikr'),
  Topic('source', 'Manbani tekshirish'),
  Topic('lead', 'Yangilik tuzilishi'),
  Topic('ethics', 'Media etikasi'),
  Topic('spelling', 'Imlo'),
];
const miniLessons = [
  LearningLesson(
    'lesson-facts',
    'facts',
    'course-journalism',
    'Fakt va fikr',
    'Faktni dalil orqali tekshirish mumkin. Fikr shaxsiy baho yoki munosabatni ifodalaydi. “Kutubxona ochildi” — tekshiriladigan da’vo. “Bu eng yaxshi kutubxona” — baho.',
  ),
  LearningLesson(
    'lesson-source',
    'source',
    'course-journalism',
    'Manbani tekshirish',
    'Muallif, sana va birlamchi manbani tekshiring. Xabarni mustaqil manbalar bilan solishtiring. Havolaning o‘zi da’voning rostligini isbotlamaydi.',
  ),
  LearningLesson(
    'lesson-lead',
    'lead',
    'course-journalism',
    'Yangilikning kirish qismi',
    'Lead asosiy yangilikni qisqa va aniq ifodalaydi. Kim, nima, qachon va qayerda savollariga javoblar voqeani tushunishga yordam beradi.',
  ),
  LearningLesson(
    'lesson-ethics',
    'ethics',
    'course-journalism',
    'Jurnalistik mas’uliyat',
    'Faktni tasdiqlamasdan qat’iy xulosa chiqarmang. Xatoni ochiq tuzating. Manba xavfsizligi va shaxsiy ma’lumotlarning daxlsizligini hisobga oling.',
  ),
  LearningLesson(
    'lesson-spelling',
    'spelling',
    'course-journalism',
    'Tutuq belgisi',
    'San’at, mas’ul va qat’iy so‘zlarida tutuq yoziladi. O‘ va G‘ harflaridagi belgi bilan tutuq bir vazifa bajarmaydi. Manba: VM 339-son qarori, 32-band.',
  ),
];
const dailyQuestions = [
  Question(
    'q-facts',
    'facts',
    'lesson-facts',
    'Qaysi jumla shaxsiy bahoni bildiradi?',
    [
      'Bugun kutubxona ochildi.',
      'Bu eng yaxshi kutubxona.',
      'Kutubxona soat 9 da ochiladi.',
    ],
    1,
    '“Eng yaxshi” — muallifning bahosi. Boshqa da’volarni tegishli dalil bilan tekshirish mumkin.',
  ),
  Question(
    'q-source',
    'source',
    'lesson-source',
    'Xabarni tekshirishdagi to‘g‘ri qadam qaysi?',
    [
      'Ko‘p ulashilgani uchun ishonish',
      'Sarlavha bilan cheklanish',
      'Birlamchi manba va sanani tekshirish',
    ],
    2,
    'Ulashish soni dalil emas. Birlamchi manba, sana va mustaqil tasdiqni tekshirish kerak.',
  ),
  Question(
    'q-lead',
    'lead',
    'lesson-lead',
    'Lead qanday vazifani bajaradi?',
    [
      'Asosiy yangilikni qisqa bayon qiladi',
      'Faqat muallifni tanishtiradi',
      'Barcha tafsilotni takrorlaydi',
    ],
    0,
    'Lead o‘quvchiga asosiy voqeani tushunishga yordam beradi.',
  ),
  Question(
    'q-ethics',
    'ethics',
    'lesson-ethics',
    'Chop etilgan xato aniqlansa nima qilish kerak?',
    ['Xatoni yashirish', 'Izohsiz o‘chirish', 'Xatoni ochiq tuzatish'],
    2,
    'Ochiq tuzatish o‘quvchiga aniqlik kiritadi va mas’uliyatni ko‘rsatadi.',
  ),
  Question(
    'q-spelling',
    'spelling',
    'lesson-spelling',
    'Qaysi yozilish to‘g‘ri?',
    ['masul', 'mas’ul', 'ma’sul'],
    1,
    'VM 339-son qarori 32-bandida masʼul so‘zida tutuq ishlatilishi ko‘rsatilgan.',
  ),
];

class User {
  final String id;
  String name, profession, city;
  User({
    this.id = 'local-user-1',
    this.name = 'Jahongir',
    this.profession = 'Jurnalist',
    this.city = 'Toshkent',
  });
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'profession': profession,
    'city': city,
  };
  factory User.fromJson(Map<String, dynamic> j) => User(
    id: j['id'] as String,
    name: j['name'] as String,
    profession: j['profession'] as String,
    city: j['city'] as String,
  );
}

class UserPreferences {
  bool publicRanking;
  String nickname;
  UserPreferences({this.publicRanking = false, this.nickname = 'qadamchi'});
  Map<String, dynamic> toJson() => {
    'publicRanking': publicRanking,
    'nickname': nickname,
  };
}

class PublicProfile {
  final String nickname, level;
  final int rank, score;
  final bool serverVerified;
  const PublicProfile(
    this.nickname,
    this.rank,
    this.score,
    this.level, {
    this.serverVerified = false,
  });
  Map<String, dynamic> toJson() => {
    'nickname': nickname,
    'rank': rank,
    'score': score,
    'level': level,
    'serverVerified': serverVerified,
  };
}

class LegoProfile {
  String abilities, actions, interests;
  LegoProfile({this.abilities = '', this.actions = '', this.interests = ''});
  Map<String, dynamic> toJson() => {
    'abilities': abilities,
    'actions': actions,
    'interests': interests,
  };
}

class CVProfile {
  final String userId;
  String fullName,
      profession,
      city,
      email,
      phone,
      about,
      experience,
      education,
      skills,
      portfolio;
  int template;
  CVProfile({
    this.userId = 'local-user-1',
    this.fullName = 'Jahongir',
    this.profession = 'Jurnalist',
    this.city = 'Toshkent',
    this.email = '',
    this.phone = '',
    this.about = '',
    this.experience = '',
    this.education = '',
    this.skills = '',
    this.portfolio = '',
    this.template = 0,
  });
  Map<String, dynamic> toJson() => {
    'userId': userId,
    'fullName': fullName,
    'profession': profession,
    'city': city,
    'email': email,
    'phone': phone,
    'about': about,
    'experience': experience,
    'education': education,
    'skills': skills,
    'portfolio': portfolio,
    'template': template,
  };
  factory CVProfile.fromJson(Map<String, dynamic> j) => CVProfile(
    userId: j['userId'] as String,
    fullName: j['fullName'] as String,
    profession: j['profession'] as String,
    city: j['city'] as String,
    email: j['email'] as String,
    phone: j['phone'] as String,
    about: j['about'] as String,
    experience: j['experience'] as String,
    education: j['education'] as String,
    skills: j['skills'] as String,
    portfolio: j['portfolio'] as String,
    template: j['template'] as int,
  );
}

class TestAttempt {
  final String id, userId, day, kind, completedAt;
  final List<String> questionIds;
  final List<int> answers;
  final int correct;
  final bool primary;
  const TestAttempt({
    required this.id,
    required this.userId,
    required this.day,
    required this.kind,
    required this.questionIds,
    required this.answers,
    required this.correct,
    required this.primary,
    required this.completedAt,
  });
  Map<String, dynamic> toJson() => {
    'id': id,
    'userId': userId,
    'day': day,
    'kind': kind,
    'questionIds': questionIds,
    'answers': answers,
    'correct': correct,
    'primary': primary,
    'completedAt': completedAt,
  };
  factory TestAttempt.fromJson(Map<String, dynamic> j) => TestAttempt(
    id: j['id'] as String,
    userId: j['userId'] as String,
    day: j['day'] as String,
    kind: j['kind'] as String,
    questionIds: List<String>.from(j['questionIds'] as List),
    answers: List<int>.from(j['answers'] as List),
    correct: j['correct'] as int,
    primary: j['primary'] as bool,
    completedAt: j['completedAt'] as String,
  );
}

class LearningProgress {
  final String userId, lessonId, completedAt;
  const LearningProgress(this.userId, this.lessonId, this.completedAt);
  Map<String, dynamic> toJson() => {
    'userId': userId,
    'lessonId': lessonId,
    'completedAt': completedAt,
  };
}

class Achievement {
  final String id, userId, title;
  final bool serverVerified;
  const Achievement(
    this.id,
    this.userId,
    this.title, {
    this.serverVerified = false,
  });
}

class PortfolioItem {
  final String id, userId, title;
  final bool serverVerified;
  const PortfolioItem(
    this.id,
    this.userId,
    this.title, {
    this.serverVerified = false,
  });
}

class RatingEvent {
  final String id, userId, sourceId, kind, createdAt;
  const RatingEvent(
    this.id,
    this.userId,
    this.sourceId,
    this.kind,
    this.createdAt,
  );
  Map<String, dynamic> toJson() => {
    'id': id,
    'userId': userId,
    'sourceId': sourceId,
    'kind': kind,
    'createdAt': createdAt,
    'status': 'pending_policy_and_server_verification',
    'points': null,
  };
}

class RatingPolicy {
  final int maximum;
  final Map<String, int> weights;
  const RatingPolicy({this.maximum = 100, this.weights = const {}});
  bool get approved =>
      false; // Only a future trusted server policy may activate public scoring.
}

class RatingSummary {
  final int? score;
  final bool serverVerified;
  const RatingSummary({this.score, this.serverVerified = false});
  static String level(int score) {
    if (score < 0 || score > 100) {
      throw RangeError.range(score, 0, 100);
    }
    return score < 40
        ? 'O‘rganuvchi'
        : score < 70
        ? 'Xabardor'
        : 'Jurnalist';
  }
}
