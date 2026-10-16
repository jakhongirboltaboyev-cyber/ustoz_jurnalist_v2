import 'package:flutter_test/flutter_test.dart';
import 'package:ustoz_jurnalist/data/catalog.dart';
import 'package:ustoz_jurnalist/repositories/local_repository.dart';

void main() {
  test(
    'Legacy snapshot imports true outcomes once without fictitious visits',
    () async {
      final repo = MemoryRepository();
      final old = DemoState();
      old.finishTest([1, 2, 0, 2, 1], now: DateTime(2026, 10, 15));
      old.complete('lesson-source');
      final data = old.toJson()..remove('core');
      await repo.write(data);
      final state = await DemoState.restore(repo);
      expect(state.readOnly, false);
      expect(state.core.events.length, 2);
      expect(state.core.metrics(DateTime(2026, 10, 16))['activeDays'], 0);
      expect(state.cv.fullName, old.cv.fullName);
      state.retrySave();
      await state.flush();
      final again = await DemoState.restore(repo);
      expect(again.core.events.length, 2);
      expect(again.completed, old.completed);
    },
  );
  test(
    'Unknown future core preserves original file with read-only fallback',
    () async {
      final repo = MemoryRepository();
      final old = DemoState().toJson();
      old['core'] = {'coreVersion': 99};
      await repo.write(old);
      final s = await DemoState.restore(repo);
      expect(s.readOnly, true);
      expect((await repo.read())!['core'], {'coreVersion': 99});
    },
  );
}
