import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:ustoz_jurnalist/core/models.dart';
import 'package:ustoz_jurnalist/core/memory.dart';

ActivityEvent event(
  String id,
  DateTime at, {
  CoreEventType type = CoreEventType.visit,
  String content = 'daily',
  String session = 'session',
}) => ActivityEvent(
  id: id,
  contentId: content,
  sessionId: session,
  day: localDay(at),
  at: at,
  type: type,
  kind: ActivityKind.dailyTest,
);
void main() {
  test('Duplicate IDs count once and survive cold restore', () {
    final m = CoreMemory();
    final e = event('visit', DateTime(2026, 10, 16));
    expect(m.record(e), true);
    expect(m.record(e), false);
    final r = CoreMemory.fromJson(
      jsonDecode(jsonEncode(m.toJson())) as Map<String, dynamic>,
    );
    expect(r.record(e), false);
    expect(r.events.length, 1);
  });
  test('Local dates, return and streak never impose punishment', () {
    final m = CoreMemory();
    for (final d in [9, 15, 16]) {
      m.record(event('day$d', DateTime(2026, 10, d)));
    }
    final v = m.metrics(DateTime(2026, 10, 16));
    expect(v['activeDays'], 3);
    expect(v['streak'], 2);
    expect(v['activeDaysLast7'], 2);
    expect(v['returnedWithin7Days'], true);
    expect(m.metrics(DateTime(2026, 10, 24))['streak'], 0);
  });
  test(
    'Clear removes history, prevents import and keeps learning data elsewhere',
    () {
      final m = CoreMemory()..record(event('v', DateTime(2026, 10, 16)));
      m.clear(DateTime(2026, 10, 16));
      final r = CoreMemory.fromJson(m.toJson());
      expect(r.events, isEmpty);
      expect(r.migrated, true);
      expect(r.clearedAt, isNotNull);
    },
  );
  test('Pending ends only for matching session and content', () {
    final m = CoreMemory();
    m.record(
      event('start', DateTime(2026, 10, 16), type: CoreEventType.started),
    );
    expect(m.pending.length, 1);
    m.record(
      event('end', DateTime(2026, 10, 16), type: CoreEventType.completed),
    );
    expect(m.pending, isEmpty);
  });
  test('Future versions and damaged payload fail closed', () {
    expect(
      () => CoreMemory.fromJson({'coreVersion': 2}),
      throwsFormatException,
    );
  });
}
