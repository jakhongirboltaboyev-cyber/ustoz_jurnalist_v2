/// Shared HTTP contract used by Android/iOS and Web account adapters.
abstract final class AdminContract {
  static String users({
    required int limit,
    required int offset,
    String? search,
  }) => Uri(
    path: '/v1/admin/users',
    queryParameters: {
      'limit': '$limit',
      'offset': '$offset',
      if (search != null && search.trim().isNotEmpty) 'query': search.trim(),
    },
  ).toString();
  static Map<String, dynamic> grant(String userId, String role) => {
    'user_id': userId,
    'role': role,
  };
  static String content(String key) =>
      '/v1/admin/content/${Uri.encodeComponent(key)}';
}
