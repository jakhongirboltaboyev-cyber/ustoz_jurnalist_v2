import 'dart:async';

import '../../repositories/local_repository_base.dart';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../accounts/service.dart';
import '../accounts/page.dart';
import '../../ui/design.dart';

/// Same mutation ID is retried after an ambiguous network failure.
class ChatSubmission {
  String? body, id;
  String forBody(String value) {
    if (body != value) {
      body = value;
      id = newMutationId();
    }
    return id!;
  }

  void accepted() {
    body = null;
    id = null;
  }
}

class CommunityChat extends StatefulWidget {
  final bool active;
  const CommunityChat({super.key, required this.active});
  @override
  State<CommunityChat> createState() => _CommunityChatState();
}

class _CommunityChatState extends State<CommunityChat>
    with WidgetsBindingObserver {
  final text = TextEditingController(), scroll = ScrollController();
  final submission = ChatSubmission();
  Timer? timer, draftTimer;
  LocalRepository? draftRepository;
  bool suppressDraft = false;
  AccountController? account;
  String? owner, error;
  bool loading = false, sending = false, resumed = true, hasOlder = true;
  final messages = <Map<String, dynamic>>[];
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    text.addListener(queueDraft);
    timer = Timer.periodic(const Duration(seconds: 10), (_) => refresh());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final c = AccountScope.of(context);
    final key = c?.signedIn == true ? c!.uid : null;
    account = c;
    if (owner != key) {
      final previous = draftRepository;
      final snapshot = draftSnapshot();
      draftTimer?.cancel();
      if (previous != null) {
        unawaited(previous.write(snapshot).catchError((Object _) {}));
      }
      draftRepository = null;
      owner = key;
      messages.clear();
      suppressDraft = true;
      text.clear();
      submission.accepted();
      suppressDraft = false;
      if (key != null && c != null) unawaited(restoreDraft(key, c));
      hasOlder = true;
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
    draftTimer?.cancel();
    final local = draftRepository;
    if (local != null) {
      unawaited(local.write(draftSnapshot()).catchError((Object _) {}));
    }
    text.removeListener(queueDraft);
    text.dispose();
    scroll.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Map<String, dynamic> draftSnapshot() => {
    'schemaVersion': 1,
    'body': text.text,
    'pendingBody': submission.body,
    'pendingId': submission.id,
  };
  Future<void> restoreDraft(String key, AccountController c) async {
    try {
      final repo = await c.chatDraftRepository(key);
      final saved = await repo.read();
      if (!mounted || owner != key || c.uid != key) return;
      draftRepository = repo;
      if (saved != null && (saved['body'] as String? ?? '').length <= 1500) {
        suppressDraft = true;
        text.text = saved['body'] as String? ?? '';
        submission.body = saved['pendingBody'] as String?;
        submission.id = saved['pendingId'] as String?;
        if ((submission.id == null) != (submission.body == null)) {
          submission.accepted();
        }
        if (submission.id != null &&
            !RegExp(r'^[a-zA-Z0-9_-]{16,64}$').hasMatch(submission.id!)) {
          submission.accepted();
        }
        suppressDraft = false;
      }
    } catch (_) {
      /* Draft remains in memory; never expose another scope. */
    }
  }

  void queueDraft() {
    if (suppressDraft) return;
    draftTimer?.cancel();
    draftTimer = Timer(
      const Duration(milliseconds: 400),
      () => unawaited(saveDraft()),
    );
  }

  Future<void> saveDraft({bool required = false}) async {
    final repo = draftRepository;
    if (repo != null) {
      try {
        await repo.write(draftSnapshot());
      } catch (_) {
        if (required) {
          rethrow;
        }
        if (mounted) {
          setState(
            () => error =
                'Qoralamani qurilmaga saqlab bo‘lmadi. Matn oynada saqlangan.',
          );
        }
      }
    } else if (required) {
      throw StateError('Draft storage is not ready');
    }
  }

  Future<Map<String, dynamic>> request(
    String method,
    String path, {
    Map<String, dynamic>? data,
  }) async {
    final c = account;
    if (c?.signedIn != true || c!.uid != owner) throw const AccountExpired();
    return c.callPrivate(method, path, data: data);
  }

  Future<void> refresh({bool older = false}) async {
    if (!mounted || !widget.active || !resumed || owner == null || loading) {
      return;
    }
    final currentOwner = owner;
    final first = messages.isEmpty ? null : messages.first['id'];
    final wasAtBottom = !scroll.hasClients || scroll.position.extentAfter < 80;
    final oldExtent = scroll.hasClients ? scroll.position.maxScrollExtent : 0.0;
    final oldOffset = scroll.hasClients ? scroll.offset : 0.0;
    loading = true;
    try {
      final path =
          '/v1/community/messages?limit=40${older && first != null ? '&before=$first' : ''}';
      final r = await request('GET', path);
      if (!mounted || owner != currentOwner) return;
      final items = (r['items'] as List? ?? [])
          .whereType<Map>()
          .map((m) => Map<String, dynamic>.from(m))
          .toList();
      setState(() {
        if (older) {
          hasOlder = items.length == 40;
        } else if (items.isNotEmpty) {
          // Refresh newest range so deleted/moderated messages disappear too.
          messages.removeWhere(
            (m) => (m['id'] as int) >= (items.first['id'] as int),
          );
        } else {
          messages.clear();
          hasOlder = false;
        }
        final merged = {
          for (final m in messages) m['id']: m,
          for (final m in items) m['id']: m,
        };
        final sorted = merged.values.toList()
          ..sort((a, b) => (a['id'] as int).compareTo(b['id'] as int));
        // Bounded memory; older history can always be loaded again from server.
        messages
          ..clear()
          ..addAll(
            older
                ? sorted.take(200)
                : sorted.skip((sorted.length - 200).clamp(0, sorted.length)),
          );
        error = null;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !scroll.hasClients) return;
        if (older) {
          scroll.jumpTo(
            (oldOffset + scroll.position.maxScrollExtent - oldExtent).clamp(
              0,
              scroll.position.maxScrollExtent,
            ),
          );
        } else if (wasAtBottom) {
          scroll.jumpTo(scroll.position.maxScrollExtent);
        }
      });
    } catch (_) {
      if (mounted && owner == currentOwner) {
        setState(
          () => error = 'Ulanish uzildi. Qayta urinib ko‘ring; yozgan matningiz saqlandi.',
        );
      }
    } finally {
      loading = false;
    }
  }

  Future<void> send() async {
    final body = text.text.trim();
    if (body.isEmpty || sending) return;
    final currentOwner = owner;
    setState(() => sending = true);
    try {
      submission.forBody(body);
      await saveDraft(required: true);
      if (!mounted || owner != currentOwner || account?.uid != currentOwner) {
        return;
      }
      await request(
        'POST',
        '/v1/community/messages',
        data: {'body': body, 'client_id': submission.forBody(body)},
      );
      if (!mounted || owner != currentOwner || account?.uid != currentOwner) {
        return;
      }
      if (text.text.trim() == body) text.clear();
      submission.accepted();
      await saveDraft();
      await refresh();
    } catch (_) {
      if (mounted) {
        notice(
          context,
          'Yuborilmadi. Matn saqlandi. Xabarlar orasida 5 soniya kuting va qayta yuboring.',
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
          "/v1/community/messages/${m['id']}/report",
          data: {'reason': 'Foydalanuvchi shikoyati'},
        );
        if (mounted) notice(context, 'Shikoyat moderatorga yuborildi.');
      } else if (action == 'delete') {
        await request('DELETE', "/v1/admin/community/messages/${m['id']}");
      } else {
        await request('POST', "/v1/community/block/${m['user_id']}");
        if (mounted) {
          setState(
            () => messages.removeWhere((x) => x['user_id'] == m['user_id']),
          );
        }
      }
      await refresh();
    } catch (_) {
      if (mounted) notice(context, 'Amal bajarilmadi. Qayta urinib ko‘ring.');
    }
  }

  void rules() => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Hamjamiyat qoidalari'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Hurmat bilan yozing. Haqorat, reklama, shaxsiy ma’lumot va noqonuniy kontent taqiqlanadi. Xabarlar serverda saqlanadi. Shikoyat va bloklash xabar menyusida. Avtomatik filtr cheklangan; inson moderatsiyasi zarur.',
            ),
            TextButton(
              onPressed: () => launchUrl(
                Uri.parse('https://t.me/ustozjurnalistbot'),
                mode: LaunchMode.externalApplication,
              ),
              child: const Text('Moderator bilan bog‘lanish'),
            ),
            TextButton(
              onPressed: () => launchUrl(
                Uri.parse('${AccountController.base}/privacy-policy'),
                mode: LaunchMode.externalApplication,
              ),
              child: const Text('Maxfiylik'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Yopish'),
        ),
      ],
    ),
  );
  @override
  Widget build(BuildContext context) {
    final c = AccountScope.of(context);
    if (c?.signedIn != true) {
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
    return Column(
      children: [
        ListTile(
          leading: const CircleAvatar(child: Icon(Icons.forum_outlined)),
          title: const Text('Ustoz jurnalist'),
          subtitle: const Text('Hamjamiyat • matnli suhbat'),
          trailing: IconButton(
            tooltip: 'Qoidalar va maxfiylik',
            onPressed: rules,
            icon: const Icon(Icons.info_outline),
          ),
        ),
        if (error != null)
          MaterialBanner(
            content: Text(error!),
            actions: [
              TextButton(
                onPressed: refresh,
                child: const Text('Qayta urinish'),
              ),
            ],
          ),
        Expanded(
          child: ListView.builder(
            controller: scroll,
            padding: const EdgeInsets.all(12),
            itemCount: messages.length + 1,
            itemBuilder: (context, index) {
              if (index == 0) {
                return Center(
                  child: hasOlder
                      ? TextButton(
                          onPressed: () => refresh(older: true),
                          child: const Text('Oldingi xabarlar'),
                        )
                      : const Text('Suhbat boshi'),
                );
              }
              final m = messages[index - 1], own = m['user_id'] == c!.uid;
              final at = DateTime.fromMillisecondsSinceEpoch(
                (m['created_at'] as int) * 1000,
              ).toLocal();
              final stamp =
                  '${at.day}.${at.month}.${at.year} • ${at.hour.toString().padLeft(2, '0')}:${at.minute.toString().padLeft(2, '0')}';
              return Align(
                alignment: own ? Alignment.centerRight : Alignment.centerLeft,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Card(
                    color: own ? const Color(0xffDFEAF9) : Colors.white,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (!own)
                                Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: CircleAvatar(
                                    radius: 14,
                                    backgroundImage:
                                        m['avatar'] is String &&
                                            Uri.tryParse(m['avatar'])?.scheme ==
                                                'https'
                                        ? NetworkImage(m['avatar'])
                                        : null,
                                    child: m['avatar'] == null
                                        ? const Icon(Icons.person, size: 18)
                                        : null,
                                  ),
                                ),
                              Flexible(
                                child: Text(
                                  own ? 'Siz' : m['nickname'] as String,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              PopupMenuButton<String>(
                                onSelected: (v) => moderate(m, v),
                                itemBuilder: (_) => [
                                  if (!own)
                                    const PopupMenuItem(
                                      value: 'report',
                                      child: Text('Shikoyat qilish'),
                                    ),
                                  if (!own)
                                    const PopupMenuItem(
                                      value: 'block',
                                      child: Text('Foydalanuvchini bloklash'),
                                    ),
                                  if (c.isAdmin)
                                    const PopupMenuItem(
                                      value: 'delete',
                                      child: Text('Moderator: o‘chirish'),
                                    ),
                                ],
                              ),
                            ],
                          ),
                          Text(m['body'] as String),
                          const SizedBox(height: 4),
                          Text(stamp, style: const TextStyle(fontSize: 11)),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: TextField(
                    controller: text,
                    maxLength: 1500,
                    minLines: 1,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      labelText: 'Xabaringiz',
                      counterText: '',
                    ),
                  ),
                ),
                IconButton.filled(
                  tooltip: 'Yuborish',
                  onPressed: sending ? null : send,
                  icon: Icon(sending ? Icons.hourglass_empty : Icons.send),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
