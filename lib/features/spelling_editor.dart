import 'package:flutter/material.dart';

import 'language_reference.dart';

/// Paints source offsets without altering the user's text or IME composition.
class SpellingEditorController extends TextEditingController {
  List<SpellingFinding> _findings = const [];
  String _checkedText = '';
  List<SpellingFinding> get findings =>
      text == _checkedText ? _findings : const [];
  List<SpellingFinding> get marked =>
      findings.where((f) => f.mixedScript || f.suggestions.isNotEmpty).toList();
  void annotate(List<SpellingFinding> findings) {
    _checkedText = text;
    _findings = List.unmodifiable(findings);
    notifyListeners();
  }

  void clearAnnotations() {
    _findings = const [];
    notifyListeners();
  }

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    if (withComposing &&
        value.composing.isValid &&
        !value.composing.isCollapsed) {
      return super.buildTextSpan(
        context: context,
        style: style,
        withComposing: withComposing,
      );
    }
    final spans = <InlineSpan>[];
    var offset = 0;
    for (final f in marked) {
      if (f.start < offset || f.end > text.length || f.start >= f.end) continue;
      spans.add(TextSpan(text: text.substring(offset, f.start)));
      spans.add(
        TextSpan(
          text: text.substring(f.start, f.end),
          style: const TextStyle(
            color: Color(0xFFB3261E),
            decoration: TextDecoration.underline,
            decorationColor: Color(0xFFB3261E),
            decorationStyle: TextDecorationStyle.wavy,
            decorationThickness: 2,
          ),
        ),
      );
      offset = f.end;
    }
    spans.add(TextSpan(text: text.substring(offset)));
    return TextSpan(style: style, children: spans);
  }
}
