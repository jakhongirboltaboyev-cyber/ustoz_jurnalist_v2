import 'dart:js_interop';

import 'package:url_launcher/url_launcher.dart';

@JS('Telegram.WebApp')
external _App? get _app;

@JS()
extension type _App(JSObject _) implements JSObject {
  external bool isVersionAtLeast(String version);
  external void downloadFile(_File parameters);
}

@JS()
@anonymous
extension type _File._(JSObject _) implements JSObject {
  external factory _File({String url, @JS('file_name') String fileName});
}

Future<void> openTelegramDownload(String url, String filename) async {
  try {
    final app = _app;
    if (app != null && app.isVersionAtLeast('8.0')) {
      app.downloadFile(_File(url: url, fileName: filename));
      return;
    }
  } catch (_) {
    /* Older Telegram uses HTTPS browser download. */
  }
  if (!await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication)) {
    throw StateError('Download unavailable');
  }
}
