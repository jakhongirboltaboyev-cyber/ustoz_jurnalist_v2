import 'package:flutter_test/flutter_test.dart';
import 'package:ustoz_jurnalist/features/accounts/admin_contract.dart';

void main() {
  test(
    'Admin request matches FastAPI RoleGrant and query parameter contract',
    () {
      expect(
        AdminContract.grant('00000000-0000-0000-0000-000000000001', 'editor'),
        {'user_id': '00000000-0000-0000-0000-000000000001', 'role': 'editor'},
      );
      final u = Uri.parse(
        AdminContract.users(limit: 20, offset: 0, search: 'Ali & Vali'),
      );
      expect(u.queryParameters['query'], 'Ali & Vali');
      expect(u.queryParameters.containsKey('search'), false);
      expect(
        Uri.parse(AdminContract.content('lesson/key')).pathSegments.last,
        'lesson/key',
      );
    },
  );
}
