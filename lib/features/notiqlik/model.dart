import 'dart:convert';

import 'package:crypto/crypto.dart';

const notiqlikTitles = [
  'Nutq mashqlari',
  'To‘g‘ri nafas olish',
  'Harflar talaffuzi',
  'Ifodali o‘qish',
  'Kirib kelgan so‘zlar',
];
String privateScope(String account) =>
    sha256.convert(utf8.encode(account)).toString();
String localDay(DateTime now) =>
    '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
int civilDays(DateTime from, DateTime to) => DateTime.utc(
  to.year,
  to.month,
  to.day,
).difference(DateTime.utc(from.year, from.month, from.day)).inDays;

class NotiqlikData {
  final Set<String> exercises;
  final Set<int> lessons;
  final Map<String, int> breath;
  final Set<String> practice;
  final Map<String, String> drafts;
  Map<String, dynamic>? baseline, finalAudio;
  DateTime? started;
  List<int>? reminders;
  bool reminderEnabled;
  NotiqlikData({
    Set<String>? exercises,
    Set<int>? lessons,
    Map<String, int>? breath,
    Set<String>? practice,
    Map<String, String>? drafts,
    this.baseline,
    this.finalAudio,
    this.started,
    this.reminders,
    this.reminderEnabled = false,
  }) : exercises = exercises ?? {},
       lessons = lessons ?? {},
       breath = breath ?? {},
       practice = practice ?? {},
       drafts = drafts ?? {};
  factory NotiqlikData.fromJson(Map<String, dynamic> j) {
    if (j['schemaVersion'] != 1) {
      throw const FormatException('Notiqlik version');
    }
    final d = NotiqlikData(
      exercises: Set<String>.from(j['exercises'] as List? ?? []),
      lessons: Set<int>.from(j['lessons'] as List? ?? []),
      breath: Map<String, int>.from(j['breath'] as Map? ?? {}),
      practice: Set<String>.from(j['practice'] as List? ?? []),
      drafts: Map<String, String>.from(j['drafts'] as Map? ?? {}),
      baseline: j['baseline'] == null
          ? null
          : Map<String, dynamic>.from(j['baseline'] as Map),
      finalAudio: j['finalAudio'] == null
          ? null
          : Map<String, dynamic>.from(j['finalAudio'] as Map),
      started: j['started'] == null
          ? null
          : DateTime.parse(j['started'] as String),
      reminders: j['reminders'] == null
          ? null
          : List<int>.from(j['reminders'] as List),
      reminderEnabled: j['reminderEnabled'] == true,
    );
    if (d.lessons.any((v) => v < 1 || v > 5) ||
        d.breath.values.any((v) => v < 0) ||
        d.reminders != null &&
            (d.reminders!.length != 2 ||
                d.reminders!.any((v) => v < 0 || v >= 1440))) {
      throw const FormatException('Notiqlik values');
    }
    for (final a in [
      d.baseline,
      d.finalAudio,
    ].whereType<Map<String, dynamic>>()) {
      if (a['path'] is! String ||
          a['format'] is! String ||
          a['createdAt'] is! String ||
          a['script'] is! String ||
          a['durationMs'] is! int ||
          (a['durationMs'] as int) <= 0 ||
          (a['durationMs'] as int) > 601000) {
        throw const FormatException('Audio metadata');
      }
    }
    return d;
  }
  Map<String, dynamic> toJson() => {
    'schemaVersion': 1,
    'exercises': exercises.toList(),
    'lessons': lessons.toList(),
    'breath': breath,
    'practice': practice.toList(),
    'drafts': drafts,
    'baseline': baseline,
    'finalAudio': finalAudio,
    'started': started?.toIso8601String(),
    'reminders': reminders,
    'reminderEnabled': reminderEnabled,
  };
  bool finalEligible(DateTime now) =>
      baseline != null &&
      started != null &&
      !now.isBefore(started!) &&
      civilDays(started!.toLocal(), now.toLocal()) >= 30 &&
      lessons.containsAll([1, 2, 3, 4, 5]);
  int elapsedDays(DateTime now) => started == null
      ? 0
      : civilDays(started!.toLocal(), now.toLocal()).clamp(0, 9999);
}

/// A foreground-only elapsed clock. Pauses never contribute breathing cycles.
class BreathClock {
  final Duration Function() now;
  Duration elapsed = Duration.zero;
  Duration? _last;
  bool running = false;
  BreathClock(this.now);
  void start() {
    if (!running) {
      running = true;
      _last = now();
    }
  }

  int tick() {
    if (!running) return 0;
    final current = now();
    final delta = current - _last!;
    _last = current;
    if (delta > const Duration(seconds: 2)) {
      running = false;
      _last = null;
      return 0;
    }
    final old = elapsed.inMicroseconds ~/ 13000000;
    if (!delta.isNegative) elapsed += delta;
    return elapsed.inMicroseconds ~/ 13000000 - old;
  }

  int pause() {
    final n = tick();
    running = false;
    _last = null;
    return n;
  }

  void reset() {
    running = false;
    _last = null;
    elapsed = Duration.zero;
  }

  double get phase => elapsed.inMicroseconds % 13000000 / 1000000;
  bool get inhale => phase < 8;
  int get countdown => (inhale ? 8 - phase : 13 - phase).ceil().clamp(1, 8);
  double get expansion => inhale ? phase / 8 : 1 - (phase - 8) / 5;
}

List<String> phraseWords(String text) =>
    text.trim().split(RegExp(r'\s+')).where((x) => x.isNotEmpty).toList();
List<String> splitPhrase(String text, Set<int> breaks) {
  final words = phraseWords(text);
  final result = <String>[];
  var buffer = <String>[];
  for (var i = 0; i < words.length; i++) {
    buffer.add(words[i]);
    if (breaks.contains(i) || i == words.length - 1) {
      result.add(buffer.join(' '));
      buffer = [];
    }
  }
  return result;
}
