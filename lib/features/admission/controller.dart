import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:crypto/crypto.dart';

import '../../repositories/local_repository_base.dart';
import '../../core/journey/controller.dart';
import '../../core/journey/catalog.dart';
import 'model.dart';

String admissionActor(String owner) =>
    sha256.convert(utf8.encode('admission:$owner')).toString();

class AdmissionController extends ChangeNotifier {
  final LocalRepository repository;
  final String actor;
  JourneyController? journey;
  Map<String, dynamic> data = {
    'schemaVersion': 1,
    'drafts': <String, dynamic>{},
    'completed': <String>[],
    'attempts': <String, dynamic>{},
    'sequence': 0,
  };
  bool ready = false, readOnly = false;
  String? error;
  Future<void> _queue = Future.value();
  AdmissionController(this.repository, this.actor, {this.journey});
  Map<String, dynamic> get drafts =>
      Map<String, dynamic>.from(data['drafts'] as Map);
  Set<String> get completed => Set<String>.from(data['completed'] as List);
  bool get unlocked =>
      completed.contains('esse_nima') || completed.contains('essay_01');
  String draft(String id) => (drafts[id] as Map?)?['text'] as String? ?? '';
  List<bool> checks(String id) => List<bool>.from(
    (drafts[id] as Map?)?['checks'] as List? ??
        List<bool>.filled(checkCount(id), false),
  );
  bool get hasExam =>
      data['examStarted'] != null && data['examCompleted'] != true;
  Duration elapsed(DateTime now) => data['examStarted'] == null
      ? Duration.zero
      : now.difference(DateTime.parse(data['examStarted'] as String));
  Future<void> load() async {
    try {
      final old = await repository.read();
      if (old != null) {
        if (old['schemaVersion'] != 1 ||
            old['actor'] != actor ||
            old['drafts'] is! Map ||
            old['completed'] is! List) {
          throw const FormatException('Unsupported saved data');
        }
        if (old['sequence'] is! int ||
            old['sequence'] < 0 ||
            old['attempts'] is! Map ||
            !(old['completed'] as List).every(
              (id) => admissionIds.contains(id),
            )) {
          throw const FormatException('Invalid progress');
        }
        for (final e in (old['drafts'] as Map).entries) {
          if (e.key is! String ||
              !validDraft(e.key as String) ||
              e.value is! Map) {
            throw const FormatException('Invalid draft');
          }
          final d = e.value as Map;
          if (d['text'] is! String ||
              (d['text'] as String).length > 20000 ||
              d['checks'] is! List ||
              (d['checks'] as List).length != checkCount(e.key as String) ||
              !(d['checks'] as List).every((v) => v is bool) ||
              DateTime.tryParse(d['at']?.toString() ?? '') == null) {
            throw const FormatException('Invalid draft');
          }
        }
        if (old['responses'] != null) {
          if (old['responses'] is! Map) {
            throw const FormatException('Invalid responses');
          }
          for (final e in (old['responses'] as Map).entries) {
            validateResponses(
              e.key as String,
              Map<String, dynamic>.from(e.value as Map),
            );
          }
        }
        if (old['examStarted'] != null &&
            DateTime.tryParse(old['examStarted'].toString()) == null) {
          throw const FormatException('Invalid exam');
        }
        if (old['scores'] != null) {
          AdmissionScores(
            Map<String, dynamic>.from(old['scores'] as Map),
            imported: true,
          );
        }
        data = old;
      }
      ready = true;
    } catch (_) {
      readOnly = true;
      error =
          'Saqlangan ma’lumot o‘qilmadi. Asl fayl saqlandi; ustiga yozilmaydi.';
    }
    notifyListeners();
  }

  Future<void> _change(
    void Function() change, {
    JourneyAction? event,
    String? content,
  }) {
    final job = _queue.then((_) async {
      if (!ready || readOnly) throw StateError('Saqlash tayyor emas');
      final before = jsonDecode(jsonEncode(data)) as Map<String, dynamic>;
      try {
        change();
        data['actor'] = actor;
        data['sequence'] = (data['sequence'] as int) + 1;
        await repository.write(data);
        error = null;
      } catch (_) {
        data = before;
        error = 'Qurilmaga saqlanmadi. Qoralamangizni nusxalab oling va qayta urinib ko‘ring.';
        notifyListeners();
        rethrow;
      }
      if (event != null) {
        journey?.capture(
          event,
          content!,
          identity: '$actor:${data['sequence']}',
          counters: event == JourneyAction.admissionQuizCompleted
              ? {
                  'correctAnswers': (data['quizAnswers'] as List)
                      .where((a) => a == 0)
                      .length,
                  'questionCount': 3,
                }
              : const {},
        );
      }
      notifyListeners();
    });
    _queue = job.catchError((Object _) {});
    return job;
  }

  void guideOpened() =>
      journey?.capture(JourneyAction.admissionGuideOpened, 'admission:guide');
  Future<void> saveDraft(String id, String text, List<bool> reviewed) {
    if (text.length > 20000 ||
        reviewed.length != checkCount(id) ||
        !validDraft(id)) {
      throw const FormatException('Qoralama noto‘g‘ri');
    }
    if (draft(id) == text &&
        listEquals(checks(id), reviewed) &&
        drafts.containsKey(id)) {
      return Future.value();
    }
    return _change(
      () {
        data['drafts'] = {
          ...drafts,
          id: {
            'text': text,
            'checks': List<bool>.of(reviewed),
            'at': DateTime.now().toIso8601String(),
          },
        };
      },
      event: JourneyAction.essayDraftSaved,
      content: coreId(id),
    );
  }

  static bool validDraft(String id) =>
      admissionIds.contains(id) ||
      ['workshop', 'exam-essay'].contains(id) ||
      RegExp(r'^suhbat_0(?:0[1-9]|[1-3][0-9]|40)$').hasMatch(id) ||
      RegExp(r'^exam-suhbat_00[1-3]$').hasMatch(id);
  static String coreId(String id) => id.startsWith('suhbat_')
      ? 'admission:interview'
      : id.startsWith('exam-')
      ? 'admission:exam'
      : 'admission:$id';
  Future<void> completeLesson(String id) {
    if (!admissionIds.contains(id) ||
        id != 'esse_nima' && id != 'essay_01' && !unlocked ||
        draft(id).trim().isEmpty ||
        !checks(id).every((x) => x) ||
        !responsesReady(id)) {
      throw StateError('Amaliy javob va uchta o‘zini tekshirish mezoni kerak');
    }
    if (completed.contains(id)) return Future.value();
    return _change(
      () => data['completed'] = {...completed, id}.toList(),
      event: JourneyAction.admissionLessonCompleted,
      content: 'admission:$id',
    ).then((_) {
      if (trackIds.contains(id)) {
        journey?.capture(
          id.startsWith('interview_')
              ? JourneyAction.interviewPracticeCompleted
              : JourneyAction.essayPracticeCompleted,
          'admission:$id',
          identity: '$actor:$id:practice',
        );
      }
    });
  }

  static void validateResponses(String id, Map<String, dynamic> values) {
    final types = responseTypes[id] ?? const <String>[];
    for (final entry in values.entries) {
      final index = int.tryParse(entry.key);
      if (index == null || index < 0 || index >= types.length) {
        throw const FormatException('Invalid exercise');
      }
      final value = entry.value;
      if (types[index] == 'text' && (value is! String || value.length > 4000) ||
          types[index] == 'choice' &&
              (value is! int ||
                  value < 0 ||
                  value > (id == 'essay_03' ? 1 : 2)) ||
          types[index] == 'step' && value is! bool) {
        throw const FormatException('Invalid response');
      }
    }
  }

  bool responsesReady(String id) {
    final values = (data['responses'] as Map?)?[id] as Map? ?? {};
    final types = responseTypes[id] ?? const <String>[];
    for (var i = 0; i < types.length; i++) {
      final v = values['$i'];
      if (types[i] == 'text' && (v is! String || v.trim().isEmpty) ||
          types[i] == 'choice' && v is! int ||
          types[i] == 'step' && v != true) {
        return false;
      }
    }
    return true;
  }

  Future<void> saveResponses(String id, Map<String, dynamic> values) {
    validateResponses(id, values);
    final before = (data['responses'] as Map?)?[id];
    if (mapEquals(
      before is Map ? Map<String, dynamic>.from(before) : null,
      values,
    )) {
      return Future.value();
    }
    return _change(
      () => data['responses'] = {
        ...data['responses'] as Map? ?? {},
        id: Map<String, dynamic>.of(values),
      },
    );
  }

  Future<void> completePractice(String id) {
    if (!(id == 'workshop' || id.startsWith('suhbat_')) ||
        !validDraft(id) ||
        !unlocked ||
        draft(id).trim().isEmpty ||
        !checks(id).every((x) => x)) {
      throw StateError('Javobni saqlang va tekshiring');
    }
    final stamp = (drafts[id] as Map)['at'];
    if ((data['attempts'] as Map)[id] == stamp) return Future.value();
    return _change(
      () => data['attempts'] = {...data['attempts'] as Map, id: stamp},
      event: id.startsWith('suhbat_')
          ? JourneyAction.interviewPracticeCompleted
          : JourneyAction.essayPracticeCompleted,
      content: coreId(id),
    );
  }

  Future<void> quiz(List<int> answers) {
    if (answers.length != 3 || answers.any((a) => a < 0 || a > 1)) {
      throw const FormatException('Barcha savollarga javob bering');
    }
    if (listEquals(data['quizAnswers'] as List?, answers)) {
      return Future.value();
    }
    return _change(
      () => data['quizAnswers'] = List<int>.of(answers),
      event: JourneyAction.admissionQuizCompleted,
      content: 'admission:quiz',
    );
  }

  Future<void> startExam() {
    if (!unlocked) throw StateError('Avval bepul darsni yakunlang');
    if (hasExam) return Future.value();
    return _change(() {
      if (data['examCompleted'] == true) {
        data['examHistory'] = [
          ...(data['examHistory'] as List? ?? []),
          {
            'started': data['examStarted'],
            'ended': data['examEnded'],
            'answers': {
              for (final e in drafts.entries)
                if (e.key.startsWith('exam-')) e.key: e.value,
            },
          },
        ];
        data['drafts'] = {
          for (final e in drafts.entries)
            if (!e.key.startsWith('exam-')) e.key: e.value,
        };
      }
      data['examStarted'] = DateTime.now().toIso8601String();
      data['examCompleted'] = false;
    });
  }

  Future<void> finishExam() {
    if (!hasExam ||
        ![
          'exam-essay',
          'exam-suhbat_001',
          'exam-suhbat_002',
          'exam-suhbat_003',
        ].every(
          (id) => draft(id).trim().isNotEmpty && checks(id).every((x) => x),
        )) {
      throw StateError(
        'Esse va uchta suhbat javobini saqlab, o‘zingiz tekshiring',
      );
    }
    return _change(
      () {
        data['examCompleted'] = true;
        data['examEnded'] = DateTime.now().toIso8601String();
      },
      event: JourneyAction.essayPracticeCompleted,
      content: 'admission:exam',
    );
  }

  Future<void> importScores(Map<String, dynamic> json) {
    final scores = AdmissionScores(json, imported: true);
    return _change(() => data['scores'] = scores.json);
  }
}
