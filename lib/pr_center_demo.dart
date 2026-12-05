// Isolated development entry. Never used by the store/release application.
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'main.dart' show UstozApp;
import 'data/catalog.dart';
import 'features/pr_center/api.dart';

void main() {
  if (!kDebugMode || !prDemo) {
    throw StateError(
      'This entry is only for explicitly enabled synthetic local testing.',
    );
  }
  WidgetsFlutterBinding.ensureInitialized();
  runApp(UstozApp(state: DemoState()));
}
