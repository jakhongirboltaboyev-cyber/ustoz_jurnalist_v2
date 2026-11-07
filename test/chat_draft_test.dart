import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ustoz_jurnalist/data/catalog.dart';
import 'package:ustoz_jurnalist/features/accounts/service.dart';
import 'package:ustoz_jurnalist/features/community/page.dart';
import 'package:ustoz_jurnalist/repositories/local_repository_base.dart';

class DraftFixture extends MemoryRepository {
  bool fail = false;
  @override
  Future<void> write(Map<String, dynamic> data) async {
    if (fail) throw StateError('Fixture disk full');
    await super.write(data);
  }
}

class ChatAccountFixture extends AccountController {
  final DraftFixture disk;
  final ids = <String>[];
  bool networkFails = true;
  ChatAccountFixture(this.disk) : super(DemoState()) {
    uid = '00000000-0000-0000-0000-000000000001';
    token = 'unit-session-not-production';
  }
  @override
  Future<LocalRepository> chatDraftRepository(String ownerId) async => disk;
  @override
  Future<Map<String, dynamic>> callPrivate(
    String method,
    String path, {
    Map<String, dynamic>? data,
    bool authorized = true,
  }) async {
    if (method == 'GET') return {'items': <dynamic>[]};
    ids.add(data!['client_id'] as String);
    if (networkFails) throw StateError('Fixture offline');
    return {'id': 1};
  }
}

void main() {
  testWidgets(
    'Chat persists retry identity before sending and never sends after disk failure',
    (tester) async {
      final disk = DraftFixture();
      final account = ChatAccountFixture(disk);
      await tester.pumpWidget(
        AccountScope(
          controller: account,
          child: const MaterialApp(
            home: Scaffold(body: CommunityChat(active: true)),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextField),
        'Faqat izolyatsiyalangan test',
      );
      disk.fail = true;
      await tester.tap(find.byTooltip('Yuborish'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(account.ids, isEmpty);
      disk.fail = false;
      await tester.tap(find.byTooltip('Yuborish'));
      await tester.pumpAndSettle();
      expect(account.ids.length, 1);
      final id = account.ids.single;
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect((await disk.read())!['pendingId'], id);
      await tester.tap(find.byTooltip('Yuborish'));
      await tester.pumpAndSettle();
      expect(account.ids, [id, id]);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      account.networkFails = false;
      await tester.tap(find.byTooltip('Yuborish'));
      await tester.pumpAndSettle();
      expect(account.ids, [id, id, id]);
      expect((await disk.read())!['pendingId'], isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      account.dispose();
    },
  );
}
