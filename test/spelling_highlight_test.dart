import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ustoz_jurnalist/features/language_reference.dart';
import 'package:ustoz_jurnalist/features/spelling_editor.dart';
import 'package:ustoz_jurnalist/pages/tools.dart';
import 'package:ustoz_jurnalist/ui/design.dart';

void main() {
  final reference = LanguageReference({'kitob', 'shahar'}, []);
  testWidgets(
    'Neutral spans preserve exact original text and UTF16 offsets after emoji',
    (tester) async {
      final editor = SpellingEditorController()..text = '😊 kitb, kitb! Chrome';
      addTearDown(editor.dispose);
      editor.annotate(reference.analyze(editor.text));
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: TextField(controller: editor)),
        ),
      );
      final span = editor.buildTextSpan(
        context: tester.element(find.byType(TextField)),
        withComposing: true,
      );
      expect(span.toPlainText(), editor.text);
      final neutral = span.children!
          .whereType<TextSpan>()
          .where((s) => s.style?.decorationStyle == TextDecorationStyle.dotted)
          .toList();
      expect(neutral.map((s) => s.text), ['kitb', 'kitb', 'Chrome']);
      expect(editor.findings.first.start, 3);
      expect(editor.marked, isEmpty);
      expect(neutral.first.style?.decoration, TextDecoration.underline);
      expect(neutral.first.style?.color, isNull);
      editor.text = 'kitob';
      expect(editor.marked, isEmpty);
    },
  );
  testWidgets('Unknown names are not red; mixed alphabet is marked', (
    tester,
  ) async {
    final editor = SpellingEditorController()..text = 'kitob Chrome shaҳar';
    addTearDown(editor.dispose);
    editor.annotate(reference.analyze(editor.text));
    expect(editor.marked.map((s) => s.word), ['shaҳar']);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: TextField(controller: editor)),
      ),
    );
    final span = editor.buildTextSpan(
      context: tester.element(find.byType(TextField)),
      withComposing: true,
    );
    expect(span.toPlainText(), 'kitob Chrome shaҳar');
    editor.value = editor.value.copyWith(
      composing: const TextRange(start: 0, end: 5),
    );
    expect(
      editor
          .buildTextSpan(
            context: tester.element(find.byType(TextField)),
            withComposing: true,
          )
          .toPlainText(),
      editor.text,
    );
  });
  testWidgets(
    'Selecting a correction changes only its occurrence and rechecks others',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: appTheme(),
          home: AnalysisPage(reference: reference),
        ),
      );
      await tester.enterText(find.byType(TextField), 'kitb, kitb');
      await tester.ensureVisible(find.text('Imlo tekshirish'));
      await tester.tap(find.text('Imlo tekshirish'));
      await tester.pumpAndSettle();
      final editor =
          (tester.widget<TextField>(find.byType(TextField))).controller!
              as SpellingEditorController;
      expect(editor.findings.length, 2);
      expect(editor.marked, isEmpty);
      await tester.ensureVisible(find.byType(ActionChip).first);
      await tester.tap(find.byType(ActionChip).first);
      await tester.pumpAndSettle();
      expect(editor.text, 'kitob, kitb');
      expect(editor.findings.single.word, 'kitb');
      expect(editor.findings.single.start, 7);
      await tester.enterText(find.byType(TextField), 'kitob');
      await tester.pump();
      expect(editor.marked, isEmpty);
      expect(find.text('Taxminiy matn'), findsNothing);
    },
  );
  testWidgets(
    'Spelling explanation states offline review and manual acceptance',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: appTheme(),
          home: AnalysisPage(reference: reference),
        ),
      );
      await tester.tap(find.text('Tekshiruv qanday ishlaydi?'));
      await tester.pumpAndSettle();
      expect(find.text('Imlo tekshiruvi haqida'), findsOneWidget);
      expect(
        find.textContaining('Taklif faqat o‘zingiz tanlasangiz qo‘llanadi'),
        findsOneWidget,
      );
    },
  );
  testWidgets('Real spelling page visual preview with red inline source', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 1200);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.runAsync(() async {
      await (FontLoader(
        'Roboto',
      )..addFont(rootBundle.load('assets/fonts/Roboto-Regular.ttf'))).load();
      await (FontLoader(
        'MaterialIcons',
      )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    });
    final actual = await tester.runAsync(LanguageReference.load);
    final key = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: MaterialApp(
          theme: appTheme(),
          home: AnalysisPage(reference: actual),
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), 'kitobʻ, kitob.');
    await tester.ensureVisible(find.text('Imlo tekshirish'));
    await tester.tap(find.text('Imlo tekshirish'));
    await tester.pumpAndSettle();
    final editor =
        (tester.widget<TextField>(find.byType(TextField))).controller!
            as SpellingEditorController;
    expect(editor.marked.single.word, 'kitobʻ');
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    await tester.runAsync(() async {
      final image = await boundary.toImage();
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await File('${Directory.systemTemp.path}/ustoz-spelling-highlight.png')
          .writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    });
  });
  testWidgets(
    'Only explicit rule violations are red, including without fixes',
    (tester) async {
      final editor = SpellingEditorController()
        ..text = 'shahar yangiTerm kitobʻ abcҳ';
      addTearDown(editor.dispose);
      editor.annotate(
        reference.analyze(editor.text, profile: WritingProfile.proposedLatin),
      );
      expect(editor.findings.map((f) => f.kind), [
        SpellingKind.alphabetSuggestion,
        SpellingKind.unknownWord,
        SpellingKind.error,
        SpellingKind.error,
      ]);
      expect(editor.marked.last.suggestions, isEmpty);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: TextField(controller: editor)),
        ),
      );
      final span = editor.buildTextSpan(
        context: tester.element(find.byType(TextField)),
        withComposing: true,
      );
      expect(
        span.children!
            .whereType<TextSpan>()
            .where((s) => s.style?.color == const Color(0xFFB3261E))
            .map((s) => s.text),
        ['kitobʻ', 'abcҳ'],
      );
      expect(span.toPlainText(), editor.text);
    },
  );

  testWidgets(
    'Changing spelling profile clears annotations and preserves text',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: appTheme(),
          home: AnalysisPage(reference: reference),
        ),
      );
      await tester.enterText(find.byType(TextField), 'Shahar Шаҳар');
      await tester.ensureVisible(find.text('Imlo tekshirish'));
      await tester.tap(find.text('Imlo tekshirish'));
      await tester.pumpAndSettle();
      final editor =
          tester.widget<TextField>(find.byType(TextField)).controller!
              as SpellingEditorController;
      expect(editor.findings, isEmpty);

      final selector = find.byType(DropdownButton<WritingProfile>);
      await tester.ensureVisible(selector);
      await tester.tap(selector);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Yangi lotin (Ş, Ğ, Ö, Ç)').last);
      await tester.pumpAndSettle();
      expect(editor.findings, isEmpty);
      await tester.ensureVisible(find.text('Imlo tekshirish'));
      await tester.tap(find.text('Imlo tekshirish'));
      await tester.pumpAndSettle();
      expect(editor.findings.single.kind, SpellingKind.alphabetSuggestion);
      expect(editor.findings.single.suggestions, ['Şahar']);
      expect(editor.marked, isEmpty);
      expect(editor.text, 'Shahar Шаҳар');
    },
  );
}
