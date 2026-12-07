import 'package:flutter/widgets.dart';

class GoogleWebLoginButton extends StatelessWidget {
  final String clientId;
  final Future<void> Function(String) onCredential;
  const GoogleWebLoginButton({
    super.key,
    required this.clientId,
    required this.onCredential,
  });
  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
