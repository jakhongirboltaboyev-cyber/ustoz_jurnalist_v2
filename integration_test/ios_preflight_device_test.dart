import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:ustoz_jurnalist/data/catalog.dart';
import 'package:ustoz_jurnalist/domain/ecosystem.dart';
import 'package:ustoz_jurnalist/features/cv_pdf.dart';
import 'package:ustoz_jurnalist/features/language_reference.dart';
import 'package:ustoz_jurnalist/features/teleprompter/model.dart';
import 'package:ustoz_jurnalist/features/teleprompter/page.dart';
import 'package:ustoz_jurnalist/features/teleprompter/recording.dart';
import 'package:ustoz_jurnalist/features/teleprompter/storage.dart';
import 'package:ustoz_jurnalist/pages/courses.dart';
import 'package:ustoz_jurnalist/pages/tools.dart';
import 'package:ustoz_jurnalist/ui/design.dart';

class _NoAppNetwork extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      throw StateError('Network is disabled for the iOS offline preflight');
}

// Run only on an isolated Simulator. No provider login or production API writes.
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  final priorNetwork = HttpOverrides.current;
  late Directory temporary;
  late Directory shots;
  const keychain = FlutterSecureStorage();
  final probeKey = 'ios-preflight-${DateTime.now().microsecondsSinceEpoch}';
  setUpAll(() async {
    expect(Platform.isIOS, true);
    HttpOverrides.global = _NoAppNetwork();
    temporary = await (await getTemporaryDirectory()).createTemp(
      'ios-preflight-',
    );
    shots = await Directory(
      '${(await getApplicationDocumentsDirectory()).path}/ios-preflight-screenshots',
    ).create(recursive: true);
  });
  tearDownAll(() async {
    HttpOverrides.global = priorNetwork;
    await keychain.delete(key: probeKey);
    await WakelockPlus.disable();
    await temporary.delete(
      recursive: true,
    ); // Only the unique test-owned folder.
  });
  Future<void> mount(Widget page, WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(theme: appTheme(), home: page));
    await tester.pumpAndSettle();
  }

  Future<void> shot(String name) async {
    final image = await binding.takeScreenshot(name);
    await File('${shots.path}/$name.png').writeAsBytes(image, flush: true);
  }

  testWidgets(
    'iOS Keychain, private Unicode files, local CV PDF, notification initialization and AAC capability',
    (tester) async {
      await mount(
        const Scaffold(body: Text('iOS preflight — local plugin checks')),
        tester,
      );
      await keychain.write(
        key: probeKey,
        value: 'local-probe-not-an-auth-session',
      );
      expect(
        await keychain.read(key: probeKey),
        'local-probe-not-an-auth-session',
      );
      await keychain.delete(key: probeKey);
      expect(await keychain.read(key: probeKey), isNull);

      final file = File('${temporary.path}/unicode.json');
      await file.writeAsString(
        jsonEncode({'text': 'Özbek, Şahar, Ğ, Ç. Ўзбекистон.'}),
        flush: true,
      );
      expect(
        jsonDecode(await File(file.path).readAsString())['text'],
        'Özbek, Şahar, Ğ, Ç. Ўзбекистон.',
      );

      final exporter = await CvPdfExporter.fromAssets();
      final pdf = await exporter.generate(
        CVProfile(
          fullName: 'SINOV — shaxsiy ma’lumot emas',
          about: 'Ö Ğ Ş Ç Ў Қ Ҳ Ғ. Yana bir qadam.',
        ),
      );
      final saved = File('${temporary.path}/cv-preflight.pdf');
      await saved.writeAsBytes(pdf, flush: true);
      expect(
        utf8.decode((await saved.readAsBytes()).take(5).toList()),
        '%PDF-',
      );
      expect(await saved.length(), greaterThan(10000));

      final notifications = FlutterLocalNotificationsPlugin();
      expect(
        await notifications.initialize(
          settings: const InitializationSettings(
            iOS: DarwinInitializationSettings(
              requestAlertPermission: false,
              requestBadgePermission: false,
              requestSoundPermission: false,
            ),
          ),
        ),
        false, // No notification permission was requested.
      );
      expect(await notifications.pendingNotificationRequests(), isEmpty);
      expect(
        await notifications
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >()!
            .checkPermissions(),
        isNotNull,
      );
      final audio = AudioRecorder();
      try {
        expect(await audio.isEncoderSupported(AudioEncoder.aacLc), true);
      } finally {
        await audio.dispose();
      }
      // Recording and permission prompts intentionally require separate consent.
    },
  );

  testWidgets(
    'iOS offline spelling and transliteration widgets use bundled assets',
    (tester) async {
      final reference = await LanguageReference.load();
      expect(reference.draft('kitb').text, 'kitob');
      await mount(AnalysisPage(reference: reference), tester);
      await tester.enterText(find.byType(TextField), 'kitb');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.widgetWithText(FilledButton, 'Imlo tekshirish'),
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Imlo tekshirish'));
      await tester.pumpAndSettle();
      expect(find.textContaining('qizil bilan belgilandi'), findsOneWidget);
      await shot('ios-spelling');

      await mount(const TranslationPage(), tester);
      await tester.enterText(find.byType(TextField), 'Ўзбекистон, шаҳар!');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.widgetWithText(FilledButton, 'Yozuvni o‘girish'),
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Yozuvni o‘girish'));
      await tester.pumpAndSettle();
      expect(find.text('Özbekiston, şahar!'), findsOneWidget);
      await shot('ios-transliteration');
    },
  );

  testWidgets(
    'iOS all four suflyor directions, pause, local wake lock and return',
    (tester) async {
      final recorder = VoiceRecorder(
        store: DeviceVoiceStore(directory: () async => temporary),
      );
      try {
        await mount(
          TeleprompterPage(
            recorder: recorder,
            initialText: 'Yana bir qadam. Bu faqat suflyor sinovi. ' * 30,
          ),
          tester,
        );
        for (final direction in PromptDirection.values) {
          final select = find.byType(DropdownButtonFormField<PromptDirection>);
          await tester.ensureVisible(select);
          await tester.tap(select);
          await tester.pumpAndSettle();
          await tester.tap(find.text(direction.label).last);
          await tester.pumpAndSettle();
          final open = find.byKey(const ValueKey('open-prompter'));
          await tester.ensureVisible(open);
          await tester.tap(open);
          await tester.pumpAndSettle();
          final scroll = tester
              .widget<SingleChildScrollView>(
                find.byKey(const ValueKey('prompt-scroll')),
              )
              .controller!;
          final before = scroll.offset;
          expect(await WakelockPlus.enabled, true);
          await tester.tap(find.byTooltip('Boshlash'));
          await tester.pump(const Duration(seconds: 1));
          expect((scroll.offset - before) * direction.sign, greaterThan(0));
          await tester.tap(find.byTooltip('Pauza'));
          await tester.pumpAndSettle();
          final paused = scroll.offset;
          await tester.pump(const Duration(milliseconds: 300));
          expect(scroll.offset, paused);
          expect(recorder.recording, false);
          if (direction == PromptDirection.up) await shot('ios-suflyor');
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
          expect(await WakelockPlus.enabled, false);
        }
        await mount(const Scaffold(), tester);
      } finally {
        recorder.dispose();
      }
    },
  );

  testWidgets('iOS actual course navigation retains published lessons', (
    tester,
  ) async {
    final state = DemoState()..readOnly = true;
    try {
      await mount(CoursesPage(state: state), tester);
      await tester.tap(find.text('Jurnalistika — ilk qadam'));
      await tester.pumpAndSettle();
      expect(find.text('Notiqlik'), findsOneWidget);
      expect(find.text('Reportyorlik'), findsOneWidget);
      await shot('ios-courses');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Abituriyent jurnalist'), findsOneWidget);
    } finally {
      state.dispose();
    }
  });
  testWidgets(
    'iOS native Files export and share dialog with a synthetic local PDF',
    (tester) async {
      await mount(
        const Scaffold(
          body: Center(child: Text('iOS — lokal PDF eksport sinovi')),
        ),
        tester,
      );
      final bytes = await File('${temporary.path}/cv-preflight.pdf')
          .readAsBytes();
      // ignore: avoid_print
      print('IOS_PREFLIGHT:EXPORT_DIALOG');
      final saved = await FilePicker.saveFile(
        fileName: 'ustoz-ios-preflight.pdf',
        bytes: bytes,
        mimeType: 'application/pdf',
        dialogTitle: 'Sinov PDF saqlash',
      ).timeout(const Duration(minutes: 3));
      if (saved != null) {
        expect(saved.path, isNotEmpty);
      }
      // A cancelled dialog is recorded separately, never claimed as a saved file.
      // ignore: avoid_print
      print(
        saved == null
            ? 'IOS_PREFLIGHT:EXPORT_CANCELLED'
            : 'IOS_PREFLIGHT:EXPORT_SAVED',
      );
      // ignore: avoid_print
      print('IOS_PREFLIGHT:SHARE_DIALOG');
      final shared = await SharePlus.instance
          .share(
            ShareParams(
              files: [
                XFile.fromData(
                  bytes,
                  mimeType: 'application/pdf',
                  name: 'ustoz-ios-preflight.pdf',
                ),
              ],
              fileNameOverrides: ['ustoz-ios-preflight.pdf'],
              sharePositionOrigin: const Rect.fromLTWH(20, 100, 180, 40),
            ),
          )
          .timeout(const Duration(minutes: 3));
      expect(shared.status, ShareResultStatus.dismissed);
      // ignore: avoid_print
      print('IOS_PREFLIGHT:SHARE_DISMISSED_WITHOUT_SENDING');
    },
  );
}
