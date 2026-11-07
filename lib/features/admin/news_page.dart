import 'package:flutter/material.dart';

import '../accounts/service.dart';
import '../news/view.dart';
import '../../ui/design.dart';

class NewsAdminPage extends StatefulWidget {
  final AccountController controller;
  final Map<String, dynamic>? existing;
  const NewsAdminPage({super.key, required this.controller, this.existing});
  @override
  State<NewsAdminPage> createState() => _NewsAdminPageState();
}

class _NewsAdminPageState extends State<NewsAdminPage> {
  final source = TextEditingController(),
      target = TextEditingController(),
      title = TextEditingController(),
      summary = TextEditingController(),
      image = TextEditingController();
  final form = GlobalKey<FormState>();
  bool busy = false;
  String status = 'draft';
  String? contentId;
  int priority = 0;
  bool showOnHome = true;
  @override
  void initState() {
    super.initState();
    final record = widget.existing;
    if (record != null) {
      final p = Map<String, dynamic>.from(record['payload'] as Map? ?? {});
      contentId = record['content_key'] as String?;
      status = record['status'] as String? ?? 'draft';
      source.text = p['source_url'] as String? ?? '';
      target.text = p['target_url'] as String? ?? '';
      title.text = p['title'] as String? ?? '';
      summary.text = p['summary'] as String? ?? '';
      image.text = p['image_url'] as String? ?? '';
      priority = p['priority'] as int? ?? 0;
      showOnHome = p['show_on_home'] != false;
    }
  }

  @override
  void dispose() {
    for (final c in [source, target, title, summary, image]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> preview() async {
    setState(() => busy = true);
    try {
      final p = await AccountApi(AccountController.base).call(
        'POST',
        '/v1/admin/news/preview',
        token: widget.controller.token,
        data: {'url': source.text.trim()},
      );
      if ((p['title'] as String? ?? '').isNotEmpty) {
        title.text = p['title'] as String;
      }
      if ((p['summary'] as String? ?? '').isNotEmpty) {
        summary.text = p['summary'] as String;
      }
      if ((p['image_url'] as String? ?? '').isNotEmpty) {
        image.text = p['image_url'] as String;
      }
      if (target.text.isEmpty) {
        target.text = p['target_url'] as String? ?? source.text.trim();
      }
      if (mounted && p['manual_required'] == true) {
        notice(
          context,
          'Platforma ochiq ma’lumot bermadi. Sarlavha/rasmni qo‘lda kiriting; rasm bo‘lmasa brend foni chiqadi.',
        );
      }
    } catch (_) {
      if (mounted) notice(context, 'Havola ma’lumoti yuklanmadi.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    setState(() => busy = true);
    try {
      final id =
          contentId ?? 'news:manual-${DateTime.now().microsecondsSinceEpoch}';
      await widget.controller.updateAdminContent(
        id,
        status: status,
        payload: {
          'title': title.text.trim(),
          'summary': summary.text.trim(),
          'source_url': source.text.trim(),
          'target_url': target.text.trim().isEmpty
              ? source.text.trim()
              : target.text.trim(),
          'image_url': image.text.trim(),
          'priority': priority,
          'show_on_home': showOnHome,
        },
      );
      contentId = id;
      if (mounted) {
        notice(
          context,
          status == 'published'
              ? 'Yangilik chop etildi.'
              : 'Qoralama saqlandi.',
        );
      }
    } catch (_) {
      if (mounted) {
        notice(
          context,
          'Saqlanmadi. Huquq, internet va havolalarni tekshiring.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget field(
    String label,
    TextEditingController c, {
    bool required = false,
    int max = 2048,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: TextFormField(
      controller: c,
      maxLength: max,
      decoration: InputDecoration(labelText: label),
      validator: (v) => required && (v == null || v.trim().isEmpty)
          ? 'Maydonni to‘ldiring'
          : null,
    ),
  );
  @override
  Widget build(BuildContext context) {
    if (!widget.controller.isEditor) {
      return const Scaffold(body: Center(child: Text('Ruxsat yo‘q')));
    }
    return PageFrame(
      title: contentId == null ? 'Yangilik qo‘shish' : 'Yangilikni tahrirlash',
      showDemo: false,
      children: [
        const Text(
          'Instagram, YouTube yoki Telegram havolasini kiriting. Rasm va video ilovaga yuklab saqlanmaydi.',
        ),
        Form(
          key: form,
          child: Column(
            children: [
              field(
                'Instagram / YouTube / Telegram havolasi',
                source,
                required: true,
              ),
              OutlinedButton(
                onPressed: busy ? null : preview,
                child: const Text('Havoladan ma’lumot olish'),
              ),
              field('Sarlavha', title, required: true, max: 200),
              field('Qisqa tavsif', summary, max: 600),
              field('Asl post/video/xabar havolasi', target),
              field('Rasm havolasi (ixtiyoriy)', image),
              SwitchListTile(
                title: const Text('Bosh lentada ko‘rsatish'),
                value: showOnHome,
                onChanged: busy ? null : (v) => setState(() => showOnHome = v),
              ),
              Text('Ustuvorlik: $priority (kattaroq qiymat oldin)'),
              Slider(
                value: priority.toDouble(),
                min: 0,
                max: 100,
                divisions: 100,
                label: '$priority',
                onChanged: busy
                    ? null
                    : (v) => setState(() => priority = v.round()),
              ),
              OutlinedButton(
                onPressed: busy
                    ? null
                    : () {
                        final card = NewsCardData.parse({
                          'id': contentId ?? 'news:preview',
                          'source_url': source.text.trim(),
                          'target_url': target.text.trim().isEmpty
                              ? source.text.trim()
                              : target.text.trim(),
                          'title': title.text.trim(),
                          'summary': summary.text.trim(),
                          'image_url': image.text.trim(),
                        });
                        if (card == null) {
                          notice(
                            context,
                            'Avval to‘g‘ri havola va sarlavha kiriting.',
                          );
                          return;
                        }
                        showDialog<void>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            content: SingleChildScrollView(
                              child: NewsTile(item: card),
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(ctx),
                                child: const Text('Yopish'),
                              ),
                            ],
                          ),
                        );
                      },
                child: const Text('Kartani ko‘rib chiqish'),
              ),
              DropdownButtonFormField<String>(
                initialValue: status,
                decoration: const InputDecoration(labelText: 'Holati'),
                items: [
                  const DropdownMenuItem(
                    value: 'draft',
                    child: Text('Qoralama'),
                  ),
                  if (widget.controller.isAdmin)
                    const DropdownMenuItem(
                      value: 'published',
                      child: Text('Chop etish'),
                    ),
                  if (widget.controller.isAdmin)
                    const DropdownMenuItem(
                      value: 'archived',
                      child: Text('Arxivlash'),
                    ),
                ],
                onChanged: busy ? null : (v) => setState(() => status = v!),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: busy ? null : save,
                child: Text(busy ? 'Saqlanmoqda…' : 'Saqlash'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class CommunityModerationPage extends StatefulWidget {
  final AccountController controller;
  const CommunityModerationPage({super.key, required this.controller});
  @override
  State<CommunityModerationPage> createState() => _CommunityModerationState();
}

class _CommunityModerationState extends State<CommunityModerationPage> {
  List<dynamic> items = [];
  String? error;
  @override
  void initState() {
    super.initState();
    refresh();
  }

  Future<void> refresh() async {
    try {
      final r = await AccountApi(AccountController.base).call(
        'GET',
        '/v1/admin/community/reports',
        token: widget.controller.token,
      );
      if (mounted) {
        setState(() {
          items = r['items'] as List;
          error = null;
        });
      }
    } catch (_) {
      if (mounted) setState(() => error = 'Shikoyatlar yuklanmadi.');
    }
  }

  Future<void> remove(int id) async {
    try {
      await AccountApi(AccountController.base).call(
        'DELETE',
        '/v1/admin/community/messages/$id',
        token: widget.controller.token,
      );
      await refresh();
    } catch (_) {
      if (mounted) notice(context, 'Xabarni o‘chirib bo‘lmadi.');
    }
  }

  @override
  Widget build(BuildContext context) => PageFrame(
    title: 'Chat shikoyatlari',
    children: [
      if (error != null) Text(error!),
      if (items.isEmpty) const Text('Hozircha shikoyat yo‘q.'),
      OutlinedButton(onPressed: refresh, child: const Text('Yangilash')),
      ...items.map(
        (m) => Card(
          child: ListTile(
            title: Text(m['body'] as String),
            subtitle: Text(m['reason'] as String),
            trailing: IconButton(
              tooltip: 'Xabarni o‘chirish',
              icon: const Icon(Icons.delete_outline),
              onPressed: () => remove(m['message_id'] as int),
            ),
          ),
        ),
      ),
    ],
  );
}
