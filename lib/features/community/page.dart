import 'dart:async';

import 'package:flutter/material.dart';

import '../accounts/service.dart';
import '../accounts/page.dart';
import '../../ui/design.dart';

class CommunityChat extends StatefulWidget {
  final bool active;
  const CommunityChat({super.key, required this.active});
  @override
  State<CommunityChat> createState() => _CommunityChatState();
}

class _CommunityChatState extends State<CommunityChat>
    with WidgetsBindingObserver {
  final text = TextEditingController();
  Timer? timer;
  AccountController? account;
  String? owner, error;
  bool loading = false, sending = false, resumed = true;
  final messages = <Map<String, dynamic>>[];
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    timer = Timer.periodic(const Duration(seconds: 10), (_) => refresh());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final c = AccountScope.of(context);
    final key = c?.accountActive == true ? c!.uid : null;
    account = c;
    if (owner != key) {
      owner = key;
      messages.clear();
      error = null;
      unawaited(refresh());
    }
  }

  @override
  void didUpdateWidget(covariant CommunityChat old) {
    super.didUpdateWidget(old);
    if (!old.active && widget.active) unawaited(refresh());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    resumed = s == AppLifecycleState.resumed;
    if (resumed) unawaited(refresh());
  }

  @override
  void dispose() {
    timer?.cancel();
    text.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<Map<String, dynamic>> request(
    String method,
    String path, {
    Map<String, dynamic>? data,
  }) async {
    final c = account;
    if (c?.accountActive != true) throw const AccountExpired();
    return AccountApi(AccountController.base)
        .call(method, path, token: c!.token, data: data);
  }

  Future<void> refresh() async {
    if (!mounted || !widget.active || !resumed || owner == null || loading) {
      return;
    }
    final currentOwner = owner;
    loading = true;
    try {
      final r = await request('GET', '/v1/community/messages');
      if (!mounted || owner != currentOwner) return;
      final items = (r['items'] as List? ?? [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      setState(() {
        messages
          ..clear()
          ..addAll(items);
        error = null;
      });
    } catch (_) {
      if (mounted && owner == currentOwner) {
        setState(
          () => error =
              'Chat yuklanmadi. Kirish holati va internetni tekshiring.',
        );
      }
    } finally {
      loading = false;
    }
  }

  Future<void> send() async {
    final body = text.text.trim();
    if (body.isEmpty || sending) return;
    setState(() => sending = true);
    try {
      await request(
        'POST',
        '/v1/community/messages',
        data: {'body': body, 'client_id': newMutationId()},
      );
      if (!mounted) return;
      text.clear();
      await refresh();
    } catch (_) {
      if (mounted) {
        notice(
          context,
          'Xabar yuborilmadi. Havolasiz matn yozing va xabarlar orasida 5 soniya kuting.',
        );
      }
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  Future<void> moderate(Map<String, dynamic> m, String action) async {
    try {
      if (action == 'report') {
        await request(
          'POST',
          '/v1/community/messages/${m['id']}/report',
          data: {'reason': 'Foydalanuvchi shikoyati'},
        );
        if (mounted) notice(context, 'Shikoyatingiz moderatorga yuborildi.');
      } else {
        await request('POST', '/v1/community/block/${m['user_id']}');
        await refresh();
      }
    } catch (_) {
      if (mounted) notice(context, 'Amal bajarilmadi. Qayta urinib ko‘ring.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AccountScope.of(context);
    if (c?.accountActive != true) {
      return Content(
        children: [
          Text('Hamjamiyat', style: Theme.of(context).textTheme.headlineMedium),
          const Text('Chat faqat akkaunt bilan kirgan ishtirokchilarga ochiq.'),
          if (c != null)
            FilledButton(
              onPressed: () => openPage(context, AccountPage(controller: c)),
              child: Text(c.loginLabel),
            ),
        ],
      );
    }
    return Content(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Hamjamiyat',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
            ),
            IconButton(
              onPressed: refresh,
              icon: const Icon(Icons.refresh),
              tooltip: 'Yangilash',
            ),
          ],
        ),
        const Text(
          'Matnli suhbat. Hurmat bilan yozing, shaxsiy ma’lumot va reklama havolalarini yubormang.',
        ),
        if (error != null) Text(error!),
        if (messages.isEmpty && error == null)
          const Padding(
            padding: EdgeInsets.all(20),
            child: Text('Hozircha xabar yo‘q. Suhbatni boshlang.'),
          ),
        ...messages.map(
          (m) => Card(
            child: ListTile(
              title: Text(m['nickname'] as String),
              subtitle: Text(m['body'] as String),
              trailing: m['user_id'] == c!.uid
                  ? null
                  : PopupMenuButton<String>(
                      onSelected: (v) => moderate(m, v),
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                          value: 'report',
                          child: Text('Shikoyat qilish'),
                        ),
                        PopupMenuItem(
                          value: 'block',
                          child: Text('Foydalanuvchini bloklash'),
                        ),
                      ],
                    ),
            ),
          ),
        ),
        TextField(
          controller: text,
          maxLength: 1500,
          minLines: 1,
          maxLines: 4,
          decoration: const InputDecoration(labelText: 'Xabaringiz'),
        ),
        FilledButton.icon(
          onPressed: sending ? null : send,
          icon: const Icon(Icons.send),
          label: Text(sending ? 'Yuborilmoqda…' : 'Yuborish'),
        ),
      ],
    );
  }
}
