import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ustoz_jurnalist/data/catalog.dart';
import 'package:ustoz_jurnalist/features/accounts/service.dart';
import 'package:ustoz_jurnalist/features/admin/admin_page.dart';
import 'package:ustoz_jurnalist/ui/design.dart';

class AdminFixture extends AccountController {
  AdminFixture(String role) : super(DemoState()) {
    roles = [role];
  }
  int usersCalls = 0, detailsCalls = 0;
  Map<String, dynamic>? savedPayload;
  @override
  Future<Map<String, dynamic>> fetchAdminUsers({
    int limit = 50,
    int offset = 0,
    String? search,
  }) async {
    usersCalls++;
    return {'items': []};
  }

  @override
  Future<Map<String, dynamic>> fetchAdminAudit({
    int limit = 50,
    int offset = 0,
  }) async => {'items': []};
  @override
  Future<Map<String, dynamic>> fetchAdminStats() async => {'synced_records': 7};
  @override
  Future<Map<String, dynamic>> fetchAdminContent({
    int limit = 50,
    int offset = 0,
  }) async => {
    'items': [
      {'content_key': 'lesson', 'status': 'draft'},
    ],
  };
  @override
  Future<Map<String, dynamic>> fetchAdminContentDetail(String key) async {
    detailsCalls++;
    return {
      'content_key': 'lesson',
      'status': 'draft',
      'payload': {'body': 'existing-author-text'},
    };
  }

  @override
  Future<Map<String, dynamic>> updateAdminContent(
    String contentKey, {
    String? status,
    Map<String, dynamic>? payload,
  }) async {
    savedPayload = payload;
    return {};
  }
}

void main() {
  testWidgets('Editor opens moderation and saves fetched original payload', (
    tester,
  ) async {
    final c = AdminFixture('editor');
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme(),
        home: AdminPage(controller: c),
      ),
    );
    await tester.pumpAndSettle();
    expect(c.usersCalls, 0);
    await tester.tap(find.text('Tahrirlash'));
    await tester.pumpAndSettle();
    expect(c.detailsCalls, 1);
    expect(
      tester.widget<TextField>(find.byType(TextField).last).controller!.text,
      contains('existing-author-text'),
    );
    await tester.tap(find.text('Saqlash'));
    await tester.pumpAndSettle();
    expect(c.savedPayload, {'body': 'existing-author-text'});
    await tester.pumpWidget(const SizedBox.shrink());
    c.dispose();
  });
  testWidgets(
    'Admin stats use real API field and fit compact large-text screen',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 800));
      final c = AdminFixture('admin');
      await tester.pumpWidget(
        MaterialApp(
          theme: appTheme(),
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 800),
              textScaler: TextScaler.linear(1.5),
            ),
            child: AdminPage(controller: c),
          ),
        ),
      );
      await tester.pumpAndSettle();
      tester.widget<TabBar>(find.byType(TabBar)).controller!.animateTo(3);
      await tester.pumpAndSettle();
      expect(find.text('7'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      c.dispose();
      await tester.binding.setSurfaceSize(null);
    },
  );
}
