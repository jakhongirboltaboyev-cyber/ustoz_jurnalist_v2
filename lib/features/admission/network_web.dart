import 'package:web/web.dart' as web;

Future<bool> admissionOnline() async => web.window.navigator.onLine;
