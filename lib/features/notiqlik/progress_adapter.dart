import 'model.dart';
import 'storage.dart';

/// Only non-content identifiers leave the Notiqlik privacy boundary.
class NotiqlikSummary {
  final Set<int> lessons;
  final Set<String> exercises;
  final int breathingCycles;
  const NotiqlikSummary(this.lessons, this.exercises, this.breathingCycles);
}

Future<NotiqlikSummary?> readNotiqlikSummary(String accountKey) async {
  try {
    final j = await (await openNotiqlikRepository(privateScope(accountKey)))
        .read();
    if (j == null) return null;
    final data = NotiqlikData.fromJson(j);
    return NotiqlikSummary(
      Set.unmodifiable(data.lessons),
      Set.unmodifiable(data.exercises),
      data.breath.values.fold(0, (a, b) => a + b),
    );
  } catch (_) {
    return null;
  }
}
