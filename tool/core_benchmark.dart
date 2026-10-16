import 'dart:convert';
import 'dart:io';

import 'package:ustoz_jurnalist/core/models.dart';
import 'package:ustoz_jurnalist/core/memory.dart';
import 'package:ustoz_jurnalist/core/engine.dart';
import 'package:ustoz_jurnalist/core/content_catalog.dart';

void main() {
  final now = DateTime(2026, 10, 16, 12);
  final results = <Map<String, Object>>[];
  for (final count in [0, 500, 2000]) {
    final before = ProcessInfo.currentRss;
    final m = CoreMemory();
    final load = Stopwatch()..start();
    for (var i = 0; i < count; i++) {
      final at = now.subtract(Duration(days: i % 80, minutes: i));
      m.record(
        ActivityEvent(
          id: 'benchmark:$i',
          contentId: i % 3 == 0 ? 'source-v1' : 'daily-v1',
          sessionId: 's$i',
          day: localDay(at),
          at: at,
          type: CoreEventType.completed,
          kind: i % 3 == 0 ? ActivityKind.fakeNews : ActivityKind.dailyTest,
          outcomes: {'source': i % 4 == 0, 'facts': i % 2 == 0},
        ),
      );
    }
    final encoded = jsonEncode(m.toJson());
    final restored = CoreMemory.fromJson(
      jsonDecode(encoded) as Map<String, dynamic>,
    );
    load.stop();
    final e = RecommendationEngine(restored);
    final catalog = coreCatalog();
    for (var i = 0; i < 5; i++) {
      e.rank(catalog, now);
    }
    final timings = <int>[];
    for (var i = 0; i < 50; i++) {
      final w = Stopwatch()..start();
      e.rank(catalog, now);
      w.stop();
      timings.add(w.elapsedMicroseconds);
    }
    timings.sort();
    results.add({
      'events': count,
      'jsonBytes': utf8.encode(encoded).length,
      'constructEncodeDecodeMicros': load.elapsedMicroseconds,
      'rankMedianMicros': timings[25],
      'rankP95Micros': timings[47],
      'rankMaxMicros': timings.last,
      'processRssBeforeBytes': before,
      'processRssAfterBytes': ProcessInfo.currentRss,
    });
  }
  stdout.writeln(
    const JsonEncoder.withIndent('  ').convert({
      'runtime': Platform.version,
      'scope': 'Dart CLI JIT on this Mac; not a 4GB phone or release benchmark',
      'runsPerCase': 50,
      'results': results,
    }),
  );
}
