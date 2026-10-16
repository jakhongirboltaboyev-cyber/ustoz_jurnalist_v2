import 'package:flutter_test/flutter_test.dart';
import 'package:ustoz_jurnalist/core/models.dart';

void main() {
  test(
    'Calendar days use supplied local components across DST and offsets',
    () {
      expect(dayDistance('2026-03-08', '2026-03-09'), 1);
      expect(localDay(DateTime.parse('2026-10-16T23:50:00')), '2026-10-16');
    },
  );
  test('Typed event roundtrip has no private text payload', () {
    final e = ActivityEvent(
      id: '1',
      contentId: 'daily',
      sessionId: 's',
      day: '2026-10-16',
      at: DateTime(2026, 10, 16),
      type: CoreEventType.completed,
      kind: ActivityKind.dailyTest,
      outcomes: {'facts': false},
    );
    expect(ActivityEvent.fromJson(e.toJson()).outcomes, {'facts': false});
    expect(e.toJson().containsKey('text'), false);
  });
}
