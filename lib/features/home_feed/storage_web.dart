import 'package:web/web.dart' as web;

import '../../repositories/local_repository_base.dart';
import 'storage_base.dart';

Future<LocalRepository> openLegacyFeedReader(String actor) async {
  final key = 'ustoz.admission.$actor-daily-people-v1';
  return LegacyFeedReader(
    () async =>
        web.window.localStorage.getItem(key) ??
        web.window.localStorage.getItem('$key.previous'),
  );
}
