import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:ustoz_jurnalist/main.dart';
import 'package:ustoz_jurnalist/data/catalog.dart';
import 'package:ustoz_jurnalist/pages/courses.dart';
import 'package:ustoz_jurnalist/pages/tools.dart';
import 'package:ustoz_jurnalist/pages/media_profile.dart';

import 'package:ustoz_jurnalist/ui/design.dart';
import 'package:ustoz_jurnalist/features/language_reference.dart';
import 'package:ustoz_jurnalist/features/lesson_one/page.dart';

void main() {
  testWidgets('All main pages remain usable at 320px with large text', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final state = DemoState();
    final failures = <String>[];
    final pages = <Widget>[
      const AppShell(),
      CoursePage(course: courses.first, state: state),
      const TranslationPage(),
      CvPage(state: state),
      const RatingPage(),
      PortfolioPage(state: state),
      ProfilePage(state: state),
      MediaPage(state: state),
      CommunityPage(state: state),
      AnalysisPage(reference: LanguageReference({'kitob'}, [])),
      EditProfilePage(state: state),
      ModulePage(title: 'Intervyu', state: state),
      FirstJournalismLessonPage(state: state),
      FirstLessonGamePage(state: state),
    ];
    for (final page in pages) {
      await tester.pumpWidget(
        MaterialApp(
          theme: appTheme(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(2)),
            child: child!,
          ),
          home: page,
        ),
      );
      await tester.pumpAndSettle();
      final error = tester.takeException();
      if (error != null) failures.add('${page.runtimeType}: $error');
    }
    expect(failures, isEmpty, reason: failures.join('\n'));
  });
}
