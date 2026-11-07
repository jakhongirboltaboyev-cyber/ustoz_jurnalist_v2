import 'package:flutter/material.dart';

import '../accounts/service.dart';
import '../news/view.dart';
import '../../ui/design.dart';

class NewsAdminPage extends StatefulWidget {
  final AccountController controller;
  const NewsAdminPage({super.key, required this.controller});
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
      final cards = await loadNews();
      final card = cards
          .where((c) => c.source == source.text.trim())
          .firstOrNull;
      if (card == null) {
        if (mounted) {
          notice(
            context,
            'Yaqindagi xabarlar orasida topilmadi. Sarlavha va rasm havolasini kiriting.',
          );
        }
        return;
      }
      title.text = card.title;
      summary.text = card.summary;
      image.text = card.image;
      target.text = card.target;
      contentId = card.id;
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
      title: 'Yangilik qo‘shish',
      children: [
        const Text(
          'Kanal havolasini kiriting. Rasm va video ilovaga yuklab saqlanmaydi.',
        ),
        Form(
          key: form,
          child: Column(
            children: [
              field('Telegram xabari havolasi', source, required: true),
              OutlinedButton(
                onPressed: busy ? null : preview,
                child: const Text('Havoladan ma’lumot olish'),
              ),
              field('Sarlavha', title, required: true, max: 200),
              field('Qisqa tavsif', summary, max: 600),
              field('Ochish havolasi: Instagram yoki Telegram', target),
              field('Rasm havolasi (ixtiyoriy)', image),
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
