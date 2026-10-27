import 'dart:js_interop';
import 'dart:math' as math;

import 'package:flutter/material.dart';

@JS('Telegram.WebApp')
external _App? get _app;

@JS()
extension type _App(JSObject _) implements JSObject {
  @JS('BackButton')
  external _Back get backButton;
  external _Insets? get contentSafeAreaInset;
  external _Insets? get safeAreaInset;
}

@JS()
extension type _Insets(JSObject _) implements JSObject {
  external double get top;
  external double get bottom;
  external double get left;
  external double get right;
}

@JS()
extension type _Back(JSObject _) implements JSObject {
  external void show();
  external void hide();
  external void onClick(JSFunction callback);
  external void offClick(JSFunction callback);
}

JSFunction? _registeredBack;
List<NavigatorObserver> telegramNavigationObservers() => [_Observer()];
Widget telegramSafeArea(BuildContext context, Widget child) {
  try {
    final a = _app?.safeAreaInset, b = _app?.contentSafeAreaInset;
    final inset = EdgeInsets.fromLTRB(
      math.max(a?.left ?? 0, b?.left ?? 0),
      math.max(a?.top ?? 0, b?.top ?? 0),
      math.max(a?.right ?? 0, b?.right ?? 0),
      math.max(a?.bottom ?? 0, b?.bottom ?? 0),
    );
    return Padding(padding: inset, child: child);
  } catch (_) {
    return child;
  }
}

class _Observer extends NavigatorObserver {
  late final JSFunction callback = (() {
    navigator?.maybePop();
  }).toJS;
  bool listening = false;
  void update() {
    try {
      final back = _app?.backButton;
      if (back == null) return;
      if (!listening) {
        if (_registeredBack != null) back.offClick(_registeredBack!);
        back.onClick(callback);
        _registeredBack = callback;
        listening = true;
      }
      if (navigator?.canPop() ?? false) {
        back.show();
      } else {
        back.hide();
      }
    } catch (_) {
      /* Ordinary browser preview. */
    }
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    update();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    update();
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    update();
  }
}
