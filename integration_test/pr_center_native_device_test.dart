import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:ustoz_jurnalist/main.dart';
import 'package:ustoz_jurnalist/data/catalog.dart';
import 'package:ustoz_jurnalist/features/pr_center/page.dart';
import 'package:ustoz_jurnalist/features/pr_center/api.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Ustoz app native PR complete synthetic authenticated workday', (
    t,
  ) async {
    final api = PrApi(
      base: const String.fromEnvironment(
        'USTOZ_PR_SERVER',
        defaultValue: 'http://10.0.2.2:18906',
      ),
      token: () => null,
      demo: true,
    );
    await t.runAsync(api.connect);
    final state = DemoState();
    await t.pumpWidget(UstozApp(state: state));
    await t.pump(const Duration(seconds: 1));
    final nav = Navigator.of(t.element(find.byType(AppShell)));
    nav.push(
      MaterialPageRoute<void>(
        builder: (_) => PrCenterPage(
          api: api,
          pickFile: (doc) async => doc
              ? (name: 'regulation.txt', bytes: utf8.encode(regulation))
              : (
                  name: 'logo.png',
                  bytes: (await rootBundle.load('assets/brand/logo.png')).buffer
                      .asUint8List(),
                ),
        ),
      ),
    );
    await t.pumpAndSettle();
    await binding.convertFlutterSurfaceToImage();
    await t.pumpAndSettle();
    final dir = Directory(
      '${(await getApplicationDocumentsDirectory()).path}/pr_native_integration_20261205',
    );
    await dir.create(recursive: true);
    Future<void> shot(String name) async {
      await t.pumpAndSettle();
      final b = await binding.takeScreenshot(name);
      await File('${dir.path}/$name.png').writeAsBytes(b);
    }

    Future<void> tap(Finder f) async {
      await t.ensureVisible(f);
      await t.tap(f);
      await t.pumpAndSettle();
    }

    Future<void> button(String s) async =>
        tap(find.widgetWithText(FilledButton, pt(s)).last);
    Future<void> field(String key, String value) async {
      final f = find.byKey(ValueKey('pr-field-$key'));
      await t.ensureVisible(f);
      await t.enterText(f, value);
      await t.pumpAndSettle();
    }

    await shot('01-pr-home');
    expect(find.byType(PrPost), findsOneWidget);
    await tap(find.byKey(const ValueKey('pr-facebook-comments')));
    expect(find.byType(PrPost), findsNothing);
    expect(find.byType(PrComments), findsOneWidget);
    await shot('02-new-comments');
    final comments =
        (await api.call('comments.list', {'platform': 'facebook'}))['comments']
            as List;
    expect(comments.length, 2);
    await tap(find.widgetWithText(OutlinedButton, 'Maqtov').first);
    await tap(find.widgetWithText(TextButton, pt('Shaxsiy tavsiya')).first);
    expect(find.textContaining(pt('Tavsiya')), findsWidgets);
    await shot('03-personal-advice');
    await tap(find.byKey(const ValueKey('pr-open-comments')));
    await shot('04-comments-module');
    expect(
      find.text(pt('Inson tasdiqlagan shaxsiy namunalar')),
      findsOneWidget,
    );
    await tap(find.byTooltip('Back'));
    await tap(find.byKey(const ValueKey('pr-open-press')));
    await button('PDF, DOCX yoki matnli nizom tanlash');
    await field('participants', participants);
    await button('Manbalardan qoralama tayyorlash');
    await tap(find.byType(CheckboxListTile).last);
    await button('Press-relizni tasdiqlash');
    expect(find.text('DOCX'), findsOneWidget);
    await shot('05-press-approved');
    await tap(find.byTooltip('Back'));
    await tap(find.byKey(const ValueKey('pr-open-publish')));
    await field('source', 'bugungi yangi axborot tayyorlandi.');
    await button('Rasm yoki video tanlash');
    for (var i = 0; i < 3; i++) {
      await tap(find.byType(CheckboxListTile).at(i));
    }
    await button('Yakuniy ko‘rinishni tekshirish');
    await tap(find.byType(CheckboxListTile).last);
    await button('Sun’iy nashrni tasdiqlash');
    expect(find.textContaining('published'), findsNWidgets(3));
    await shot('06-published');
    await tap(find.byTooltip('Back'));
    expect(find.textContaining('bugungi yangi axborot'), findsWidgets);
    await shot('07-monitor-after-publish');
    await tap(find.byKey(const ValueKey('pr-open-plan')));
    final day = DateTime.now().toIso8601String().split('T').first;
    final plan = {
      'version': 1,
      'direction': 'organization',
      'period': 'daily',
      'anchor': day,
      'timezone': 'Asia/Tashkent',
      'tasks': [
        {
          'date': day,
          'time': '00:01',
          'topic': 'alohida jurnalistlar uchrashuvi',
          'type': 'Uchrashuv',
        },
        {
          'date': day,
          'time': '00:02',
          'topic': 'bajarilmagan sinov vazifasi',
          'type': 'Video',
        },
      ],
    };
    await field('raw', jsonEncode(plan));
    await button('Importni oldindan tekshirish');
    await tap(find.byType(CheckboxListTile).last);
    await button('Rejani saqlash');
    await tap(find.byKey(const ValueKey('pr-plan-planned')));
    await tap(find.widgetWithText(OutlinedButton, 'Bajardim').first);
    await tap(find.widgetWithText(OutlinedButton, 'Bajarmadim').first);
    await shot('08-plan-decisions');
    await tap(find.byKey(const ValueKey('pr-plan-monthly')));
    await shot('09-plan-monthly');
    await tap(find.byTooltip('Back'));
    await tap(find.byKey(const ValueKey('pr-open-work')));
    await button('Hisobot tayyorlash');
    final report = await api.call('work.view', {
      'period': 'daily',
      'anchor': day,
    });
    expect(report['events'].length, 5);
    expect(report['metrics']['successful_platform_publications'], 3);
    expect(report['metrics']['materials_with_success_in_period'], 1);
    expect(report['metrics']['approved_press_releases'], 1);
    expect(report['metrics']['completed_tasks'], 1);
    await shot('10-daily-report');
    await File('${dir.path}/result.json').writeAsString(
      jsonEncode({
        'synthetic_only': true,
        'real_platforms': false,
        'native_flutter': true,
        'server_database_shared': true,
        'work_events': 5,
        'metrics': report['metrics'],
        'os_file_picker_stubbed': true,
        'screenshots': 10,
      }),
    );
    await t.pumpWidget(const SizedBox());
    state.dispose();
    api.close();
  });
}

const regulation =
    "Tadbir nomi: Yoshlar kubogi\nTashkilotchi: Sinov sport markazi\nMaqsad: yoshlar ö rtasida sport tajribasini almaşiş\nYangilik qiymati: mahalla jamoalari uçun ilk oçiq saralaş\nSana: 2027-02-17\nVaqt: 10:00\nManzil: Sinov shahri, Ilm zali\nDastur: saralaş va final öyinlari\nQatnashchilar soni: 120\nAloqa: media@example.invalid";
const participants =
    "Ism | Lavozim | Tashkilot | Vazifa\nAziza Karimova | mutaxassis | Sinov sport markazi | spiker\nJahongir Sobirov | muharrir | Sinov media markazi | moderator";
