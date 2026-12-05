import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ustoz_jurnalist/features/pr_center/api.dart';
import 'package:ustoz_jurnalist/features/pr_center/page.dart';

PrApi api({bool fail = false}) => PrApi(
  base: 'http://127.0.0.1:18906',
  token: () => null,
  demo: true,
  client: MockClient((r) async {
    if (r.url.path.contains('/auth/')) {
      return http.Response(
        jsonEncode({'session_token': 'synthetic-widget-token'}),
        200,
      );
    }
    final op = jsonDecode(r.body)['operation'];
    final data = jsonDecode(r.body)['data'];
    if (fail) throw StateError('Sun’iy uzilish');
    final values = <String, dynamic>{
      'status': {'synthetic': true},
      'monitor.summary': {
        'platforms': [
          for (final p in ['telegram', 'instagram', 'facebook'])
            {'platform': p, 'new_comments': 1},
        ],
      },
      'monitor.post': {
        'platform': data['platform'],
        'post': {
          'body': 'Sun’iy post',
          'published_at': null,
          'confirmed_at': '2026-12-05T00:00:00Z',
          'metrics': {
            for (final k in ['views', 'reactions', 'comments'])
              k: {'value': null},
          },
          'analysis': {
            'labels': {'praise': 0, 'criticism': 0, 'insult': 0, 'neutral': 0},
            'historical_total': 1,
            'unclassified': 1,
          },
        },
      },
      'comments.list': {
        'platform': data['platform'],
        'comments': [
          {'id': 'c1', 'body': 'Sun’iy yangi izoh', 'label_revision': 0},
        ],
      },
      'memory.recommend': {'status': 'abstain', 'suggested_label': null},
      'publish.accounts': {'items': []},
      'memory.samples': {'items': []},
      'work.view': {
        'events': [],
        'metrics': {
          'materials_with_success_in_period': 0,
          'successful_platform_publications': 0,
        },
      },
      'plan.tasks': {'items': []},
      'plan.reminders': {'items': []},
    };
    return http.Response.bytes(
      utf8.encode(jsonEncode(values[op] ?? {})),
      200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  }),
);
void main() {
  testWidgets(
    'Native monitoring two independent zones never mix statistics and comments',
    (t) async {
      final a = api();
      await t.pumpWidget(MaterialApp(home: PrCenterPage(api: a)));
      await t.pumpAndSettle();
      expect(find.text('Monitoring'), findsOneWidget);
      expect(
        find.byType(PrPost),
        findsOneWidget,
        reason: find
            .byKey(const ValueKey('pr-error'))
            .evaluate()
            .map((e) => (e.widget as Text).data)
            .join(),
      );
      expect(find.byKey(const ValueKey('pr-open-publish')), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('pr-facebook-comments')));
      await t.pumpAndSettle();
      expect(find.byType(PrPost), findsNothing);
      expect(find.byType(PrComments), findsOneWidget);
      expect(find.text('Maqtov'), findsOneWidget);
      expect(find.text('Sun’iy yangi izoh'), findsOneWidget);
      expect(t.takeException(), isNull);
      a.close();
    },
  );
  testWidgets(
    'Mobile 320 and large text dark mode preserve three platform cards',
    (t) async {
      t.view.physicalSize = const Size(320, 820);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final a = api();
      await t.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.7)),
            child: PrCenterPage(api: a),
          ),
        ),
      );
      await t.pumpAndSettle();
      for (final p in ['telegram', 'instagram', 'facebook']) {
        expect(find.byKey(ValueKey('pr-$p-post')), findsOneWidget);
        expect(find.byKey(ValueKey('pr-$p-comments')), findsOneWidget);
      }
      expect(t.takeException(), isNull);
      a.close();
    },
  );
  testWidgets(
    'Offline state is visible and does not fabricate monitoring data',
    (t) async {
      final a = api(fail: true);
      await t.pumpWidget(MaterialApp(home: PrCenterPage(api: a)));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('pr-error')), findsOneWidget);
      expect(find.byType(PrPost), findsNothing);
      expect(t.takeException(), isNull);
      a.close();
    },
  );
  test(
    'Release transport boundary refuses public HTTP and URL credentials',
    () {
      for (final base in [
        'http://public.invalid',
        'https://user:secret@example.invalid',
        'https://example.invalid/?x=1',
      ]) {
        expect(
          () => PrApi(base: base, token: () => null),
          throwsFormatException,
        );
      }
    },
  );
  testWidgets('All five native modules open without a WebView', (t) async {
    final a = api();
    for (final kind in ['publish', 'comments', 'press', 'work', 'plan']) {
      await t.pumpWidget(
        MaterialApp(
          home: PrModulePage(api: a, kind: kind, key: ValueKey(kind)),
        ),
      );
      await t.pumpAndSettle();
      expect(find.byType(Scaffold), findsOneWidget);
      expect(t.takeException(), isNull);
    }
    await t.pumpWidget(const SizedBox());
    a.close();
  });
}
