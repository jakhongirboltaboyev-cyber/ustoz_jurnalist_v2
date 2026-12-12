import 'package:flutter_test/flutter_test.dart';
import 'package:ustoz_jurnalist/features/workshop.dart';

void main() {
  test('No PR service remains in the product menu', () {
    expect(WorkshopService.values.map((s) => s.name), [
      'analysis',
      'translation',
      'teleprompter',
    ]);
  });
}
