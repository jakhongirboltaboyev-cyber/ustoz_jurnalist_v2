import 'dart:js_interop';

@JS('Telegram.WebApp')
external _Telegram? get _telegram;

@JS()
extension type _Telegram(JSObject _) implements JSObject {
  external String get initData;
  external void ready();
  external void expand();
}

String get telegramInitData {
  try {
    return _telegram?.initData ?? '';
  } catch (_) {
    return '';
  }
}

void initializeTelegram() {
  try {
    _telegram?.ready();
    _telegram?.expand();
  } catch (_) {
    /* Normal browser. */
  }
}
