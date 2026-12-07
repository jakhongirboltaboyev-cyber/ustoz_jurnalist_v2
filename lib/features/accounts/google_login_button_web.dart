import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:google_sign_in_web/web_only.dart' as gis;

class GoogleWebLoginButton extends StatefulWidget {
  final String clientId;
  final Future<void> Function(String) onCredential;
  const GoogleWebLoginButton({
    super.key,
    required this.clientId,
    required this.onCredential,
  });
  @override
  State<GoogleWebLoginButton> createState() => _GoogleWebLoginButtonState();
}

class _GoogleWebLoginButtonState extends State<GoogleWebLoginButton> {
  static Future<void>? initialization;
  StreamSubscription<GoogleSignInAuthenticationEvent>? subscription;
  bool ready = false, working = false;
  String? error;
  @override
  void initState() {
    super.initState();
    start();
  }

  Future<void> start() async {
    try {
      initialization ??= GoogleSignIn.instance.initialize(
        clientId: widget.clientId,
      );
      await initialization;
      if (!mounted) return;
      subscription = GoogleSignIn.instance.authenticationEvents.listen(
        (event) async {
          if (event is! GoogleSignInAuthenticationEventSignIn ||
              working ||
              !mounted) {
            return;
          }
          final token = event.user.authentication.idToken;
          if (token == null) {
            setState(() => error = 'Google tasdiği olinmadi. Qayta urining.');
            return;
          }
          setState(() {
            working = true;
            error = null;
          });
          try {
            await widget.onCredential(token);
          } catch (_) {
            if (mounted) {
              setState(
                () => error =
                    'Kiriş bajarilmadi. Internetni tekşirib qayta urining.',
              );
            }
          } finally {
            if (mounted) setState(() => working = false);
          }
        },
        onError: (Object e) {
          if (mounted) {
            setState(
              () => error =
                  'Google kiriş bekor qilindi yoki uzildi. Qayta urining.',
            );
          }
        },
      );
      setState(() => ready = true);
    } catch (_) {
      initialization = null;
      if (mounted) {
        setState(() => error = 'Google kirişini oçib bölmadi. Qayta urining.');
      }
    }
  }

  @override
  void dispose() {
    subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (ready) AbsorbPointer(absorbing: working, child: gis.renderButton()),
      if (!ready && error == null || working) const LinearProgressIndicator(),
      if (error != null) ...[
        Text(error!),
        TextButton(
          onPressed: working
              ? null
              : () {
                  if (ready) {
                    setState(() => error = null);
                  } else {
                    start();
                  }
                },
          child: const Text('Qayta uriniş'),
        ),
      ],
    ],
  );
}
