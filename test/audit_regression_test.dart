import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ustoz_jurnalist/data/catalog.dart';
import 'package:ustoz_jurnalist/data/lesson_content.dart';
import 'package:ustoz_jurnalist/features/fake_news/solo.dart';
import 'package:ustoz_jurnalist/features/fake_news/engine.dart';
import 'package:ustoz_jurnalist/features/fake_news/screen.dart';
import 'package:ustoz_jurnalist/features/language_reference.dart';
import 'package:ustoz_jurnalist/repositories/local_repository.dart';
import 'package:ustoz_jurnalist/ui/design.dart';

SoloGame toCourt({
  FakeRole role = FakeRole.muhbir,
  bool wrong = false,
  int seed = 42,
}) {
  final g = SoloGame(seed: seed, role: role, scenarioId: 'bridge');
  g.act('start');
  g.act('inspect', 'source');
  g.act('inspect', 'audit');
  g.act(
    'prepare',
    role == FakeRole.troll
        ? 'vahima'
        : wrong
        ? 'real'
        : 'fake',
  );
  g.act('publish', 'audit');
  g.act('investigate', '${g.troll == 0 ? 1 : g.troll}');
  g.act('court');
  return g;
}

Future<void> tap(WidgetTester t, String key) async {
  final f = find.byKey(ValueKey(key));
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'Repeated ordinary selections remain bounded and restore entire profile',
    () async {
      final repo = MemoryRepository();
      final s = DemoState(repository: repo);
      s.cv.about = 'CV retained';
      final g = SoloGame(seed: 1, role: FakeRole.muhbir, scenarioId: 'bridge');
      g.act('start');
      for (var i = 0; i < 1000; i++) {
        g.act('prepare', i.isEven ? 'fake' : 'real');
      }
      expect(g.actions.length, 2);
      s.saveSoloSession(g);
      await s.flush();
      final restored = await DemoState.restore(repo);
      expect(restored.readOnly, false);
      expect(restored.cv.about, 'CV retained');
      expect(restored.soloSession!.article, 'real');
    },
  );
  test(
    'Long legitimate v2 history migrates without deleting user information',
    () async {
      final legacy = {
        'version': 2,
        'seed': 1,
        'role': 'muhbir',
        'scenarioId': 'bridge',
        'actions': [
          {'kind': 'start'},
          for (var i = 0; i < 120; i++)
            {'kind': 'prepare', 'value': i.isEven ? 'fake' : 'real'},
        ],
      };
      final g = SoloGame.fromJson(legacy);
      expect(g.article, 'real');
      expect(g.actions.length, 2);
      final repo = MemoryRepository();
      final data = DemoState().toJson()..['soloSession'] = legacy;
      data['cv']['about'] = 'old CV';
      await repo.write(data);
      final r = await DemoState.restore(repo);
      expect(r.cv.about, 'old CV');
      expect(r.soloSession!.rulesVersion, 2);
      expect(r.readOnly, false);
    },
  );
  test('One corrupt match is quarantined while profile CV and healthy history load', () async {
    final repo = MemoryRepository();
    final data = DemoState().toJson();
    data['cv']['about'] = 'safe';
    data['soloSession'] = {'version': 999};
    await repo.write(data);
    final s = await DemoState.restore(repo);
    expect(s.readOnly, false);
    expect(s.cv.about, 'safe');
    expect(s.recoveryNotice, isNotNull);
    expect(s.quarantined['soloSession'], {'version': 999});
    s.changed();
    await s.flush();
    final r = await DemoState.restore(repo);
    expect(r.quarantined['soloSession'], {'version': 999});
    expect(r.cv.about, 'safe');
  });
  test(
    'Valid previous snapshot recovers from corrupt or missing primary',
    () async {
      final dir = await Directory.systemTemp.createTemp('audit-fixed-');
      addTearDown(() => dir.delete(recursive: true));
      final repo = FileRepository(File('${dir.path}/state.json'));
      final s = DemoState(repository: repo);
      s.updateProfile('Saved', 'Jurnalist', 'Toshkent');
      await s.flush();
      s.changed();
      await s.flush();
      await repo.file.writeAsString('{corrupt');
      final r = await DemoState.restore(repo);
      expect(r.readOnly, false);
      expect(r.name, 'Saved');
      expect(r.recoveryNotice, isNotNull);
      r.changed();
      await r.flush();
      expect(
        dir.listSync().where((f) => f.path.contains('.recovery-')),
        isNotEmpty,
      );
      await repo.file.delete();
      expect((await DemoState.restore(repo)).name, 'Saved');
    },
  );
  test('Unknown future snapshot version is never overwritten using an older backup', () async {
    final dir = await Directory.systemTemp.createTemp('future-fixed-');
    addTearDown(() => dir.delete(recursive: true));
    final repo = FileRepository(File('${dir.path}/state.json'));
    await File('${repo.file.path}.previous')
        .writeAsString(jsonEncode(DemoState().toJson()));
    await repo.file.writeAsString('{"schemaVersion":99}');
    final s = await DemoState.restore(repo);
    expect(s.readOnly, true);
    expect(await repo.file.readAsString(), '{"schemaVersion":99}');
  });
  test(
    'Incorrect classification and false accusation lose personal credit',
    () {
      final good = toCourt(), bad = toCourt(wrong: true);
      good.act('vote', '${good.troll}');
      bad.act('vote', '${bad.troll}');
      expect(good.score, 100);
      expect(bad.score, 60);
      expect(bad.errors, contains('wrong-classification'));
      final falselyAccused = toCourt();
      falselyAccused.act('vote', '${falselyAccused.troll == 1 ? 2 : 1}');
      expect(falselyAccused.won, true);
      expect(falselyAccused.errors, contains('wrong-suspect'));
      expect(falselyAccused.score, 70);
    },
  );
  test('Restored match finishes the original core session without phantom abandonment', () async {
    final repo = MemoryRepository();
    final s = DemoState(repository: repo);
    final g = SoloGame(seed: 42, role: FakeRole.muhbir, scenarioId: 'bridge');
    g.coreSessionId = s.beginCoreActivity('fake-news:bridge');
    s.saveSoloSession(g);
    await s.flush();
    final r = await DemoState.restore(repo);
    final completed = toCourt()..coreSessionId = r.soloSession!.coreSessionId;
    completed.act('vote', '${completed.troll}');
    r.saveSoloRecord(
      SoloRecord('one', DateTime.now().toIso8601String(), completed),
    );
    await r.flush();
    expect(r.core.unfinishedStarts, isEmpty);
    expect(r.ratingEvents, isEmpty);
  });
  test(
    'Legacy sessions without saved session IDs attach to pending start',
    () async {
      final repo = MemoryRepository();
      final s = DemoState(repository: repo);
      s.beginCoreActivity('fake-news:bridge');
      await s.flush();
      final data = (await repo.read())!..remove('activitySessions');
      await repo.write(data);
      final r = await DemoState.restore(repo);
      final g = toCourt();
      g.act('vote', '${g.troll}');
      r.saveSoloRecord(
        SoloRecord('legacy', DateTime.now().toIso8601String(), g),
      );
      expect(r.core.unfinishedStarts, isEmpty);
    },
  );
  for (final role in [FakeRole.troll, FakeRole.tahlilchi]) {
    testWidgets('${role.name}: restored match replay preserves role', (
      t,
    ) async {
      final state = DemoState();
      state.saveSoloSession(toCourt(role: role));
      await t.pumpWidget(
        MaterialApp(
          theme: appTheme(),
          home: FakeNewsScreen(state: state),
        ),
      );
      await t.pumpAndSettle();
      await tap(t, 'vote-1');
      await tap(t, 'game-replay');
      expect(state.soloSession!.role, role);
      expect(t.takeException(), null);
    });
  }
  test('Old rules remain frozen after conversion to versioned snapshots', () {
    final old = toCourt();
    old.act('vote', '${old.troll}');
    final archived = old.toJson();
    final restored = SoloGame.fromJson(
      jsonDecode(jsonEncode(archived)) as Map<String, dynamic>,
    );
    final reordered = jsonDecode(jsonEncode(archived)) as Map<String, dynamic>;
    final voteMap = Map<String, dynamic>.from(
      reordered['outcome']['votes'] as Map,
    );
    reordered['outcome']['votes'] = {
      for (final e in voteMap.entries.toList().reversed) e.key: e.value,
    };
    expect(SoloGame.fromJson(reordered).score, old.score);
    expect(restored.score, old.score);
    expect(restored.votes, old.votes);
    expect(restored.scenario.toJson(), old.scenario.toJson());
    final tampered = jsonDecode(jsonEncode(archived)) as Map<String, dynamic>;
    tampered['outcome']['score'] = 3;
    expect(() => SoloGame.fromJson(tampered), throwsFormatException);
    final v2 = {
      'version': 2,
      'seed': 42,
      'role': 'muhbir',
      'scenarioId': 'bridge',
      'actions': [
        {'kind': 'start'},
        {'kind': 'inspect', 'value': 'source'},
        {'kind': 'inspect', 'value': 'audit'},
        {'kind': 'prepare', 'value': 'real'},
        {'kind': 'publish', 'value': 'audit'},
        {'kind': 'investigate', 'value': '1'},
        {'kind': 'court'},
        {'kind': 'vote', 'value': '1'},
      ],
    };
    final legacy = SoloGame.fromJson(v2);
    expect(SoloGame.fromJson(legacy.toJson()).score, legacy.score);
    expect(legacy.rulesVersion, 2);
  });
  test('Role cannot be read from fixed bot phrase or audit name order', () {
    final first = <bool>{};
    for (var seed = 0; seed < 80; seed++) {
      final g = toCourt(seed: seed);
      expect(
        g.messages.any(
          (m) => m.contains('sarlavhani darhol ulashishni taklif qildi'),
        ),
        false,
      );
      final clue = g.publicClues.firstWhere((c) => c.id == 'audit');
      expect(clue.alternatives.length, 1);
      first.add(clue.suspect == g.troll);
    }
    expect(first, {true, false});
  });
  test(
    'All six profiles retain case punctuation layout URLs and apostrophes',
    () async {
      final r = await LanguageReference.load();
      final forms = {
        WritingProfile.cyrillic: 'ЎЗБЕК Шаҳар ғишт чой',
        WritingProfile.latin: 'OʻZBEK Shahar gʻisht choy',
        WritingProfile.proposedLatin: 'ÖZBEK Şahar ğişt çoy',
      };
      for (final from in WritingProfile.values) {
        for (final to in WritingProfile.values) {
          final result = r.convertProfiles(
            '${forms[from]}!\n2026 https://kitob.uz',
            from: from,
            to: to,
            convertUnknown: true,
          );
          expect(result.text, '${forms[to]}!\n2026 https://kitob.uz');
        }
      }
      expect(
        r
            .convertProfiles(
              'café İstanbul',
              from: WritingProfile.latin,
              to: WritingProfile.cyrillic,
              convertUnknown: true,
            )
            .text,
        'café İstanbul',
      );
    },
  );
  test(
    'Discussion replies persist across page close and application restore',
    () async {
      final repo = MemoryRepository();
      final s = DemoState(repository: repo);
      s.addDiscussionReply('  Dalilni tekshiring  ');
      await s.flush();
      final r = await DemoState.restore(repo);
      expect(r.discussionReplies, ['Dalilni tekshiring']);
      expect(r.ratingEvents, isEmpty);
    },
  );
  test('Module lessons have distinct relevant content and versioned IDs', () {
    expect(moduleContent.length, 9);
    expect(moduleContent.values.map((c) => c.concept).toSet().length, 9);
    expect(moduleContent.values.map((c) => c.example).toSet().length, 9);
    expect(moduleContent.values.map((c) => c.exercise).toSet().length, 9);
    expect(
      moduleLessonId('Notiqlik', 'Asosiy tushunchalar'),
      'lesson-v2:Notiqlik:Asosiy tushunchalar',
    );
  });
  test('Morphology only explains source-attested forms without inventing derivatives', () async {
    final r = await LanguageReference.load();
    final forms = r.morphologyFor('yuragim mening');
    expect(forms.map((f) => f['base']), contains('yurak'));
    expect(forms.map((f) => f['suffix']), contains('im'));
    expect(r.morphologyFor('yuragimlarimizcha'), isEmpty);
    expect(r.known('yuragimlarimizcha'), false);
  });
  test(
    'Repeated recoveries never overwrite earlier quarantined originals',
    () async {
      final repo = MemoryRepository();
      final data = DemoState().toJson();
      data['quarantined'] = {
        'soloSession': {'version': 998},
      };
      data['soloSession'] = {'version': 999};
      await repo.write(data);
      final s = await DemoState.restore(repo);
      expect(s.quarantined['soloSession'], {'version': 998});
      expect(s.quarantined['soloSession:recovery:1'], {'version': 999});
      expect(s.readOnly, false);
    },
  );
}
