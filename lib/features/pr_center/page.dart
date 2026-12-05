import 'dart:convert';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:file_picker/file_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../accounts/service.dart';
import '../accounts/page.dart';
import '../uzbek_transliterator.dart';
import 'api.dart';

String pt(String s) => const UzbekTransliterator()
    .convert(s, from: UzbekScript.latin, to: UzbekScript.newLatin)
    .text;
Map<String, dynamic> obj(dynamic v) => Map<String, dynamic>.from(v as Map);
List<Map<String, dynamic>> rows(dynamic v) =>
    (v as List? ?? []).map(obj).toList();
String cmd() => newMutationId();
const labels = {
  'praise': 'Maqtov',
  'criticism': 'Tanqid',
  'insult': 'Haqorat',
  'neutral': 'Neytral',
};
const platforms = {
  'telegram': 'Telegram',
  'instagram': 'Instagram',
  'facebook': 'Facebook',
};

typedef PrChosen = ({String name, Uint8List bytes});
typedef PrPick = Future<PrChosen?> Function(bool document);
Future<PrChosen?> pickPrFile(bool document) async {
  final f = await FilePicker.pickFile(
    type: FileType.custom,
    allowedExtensions: document
        ? ['txt', 'docx', 'pdf']
        : ['jpg', 'jpeg', 'png', 'mp4', 'mov'],
  );
  if (f == null) return null;
  if ((await f.length() ?? 999999999) > (document ? 8 : 50) * 1024 * 1024) {
    throw StateError('Fayl hajmi chegaradan katta.');
  }
  return (name: f.name, bytes: await f.readAsBytes());
}

class PrCenterPage extends StatefulWidget {
  final PrApi? api;
  final PrPick? pickFile;
  const PrCenterPage({super.key, this.api, this.pickFile});
  @override
  State<PrCenterPage> createState() => _CenterState();
}

class _CenterState extends State<PrCenterPage> {
  PrApi? api;
  String? error;
  bool busy = true;
  Map<String, dynamic>? summary, detail;
  String platform = 'facebook';
  bool comments = false;
  int generation = 0;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (api == null && busy) {
      try {
        api =
            widget.api ??
            (prDemo && kDebugMode
                ? PrApi(
                    base: prServer.isEmpty
                        ? 'http://127.0.0.1:18906'
                        : prServer,
                    token: () => null,
                    demo: true,
                  )
                : PrApi.account(
                    AccountScope.of(context) ??
                        (throw StateError('Mavjud akkauntingizga kiring.')),
                  ));
        _start();
      } catch (e) {
        busy = false;
        error = e.toString();
      }
    }
  }

  Future<void> _start() async {
    try {
      await api!.connect();
      await load();
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          error = e.toString();
        });
      }
    }
  }

  Future<void> load() async {
    final version = ++generation;
    setState(() {
      busy = true;
      error = null;
      detail = null;
    });
    try {
      final s = await api!.call('monitor.summary');
      final d = await api!.call(comments ? 'comments.list' : 'monitor.post', {
        'platform': platform,
      });
      if (mounted && version == generation) {
        setState(() {
          summary = s;
          detail = d;
          busy = false;
        });
      }
    } catch (e) {
      if (mounted && version == generation) {
        setState(() {
          busy = false;
          error = e.toString();
        });
      }
    }
  }

  @override
  void dispose() {
    if (widget.api == null) api?.close();
    super.dispose();
  }

  Future<void> mutate(String op, Map<String, dynamic> d) async {
    try {
      await api!.call(op, d);
      await load();
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    }
  }

  void open(String kind) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            PrModulePage(api: api!, kind: kind, pickFile: widget.pickFile),
      ),
    );
    if (mounted) load();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(pt('PR markazi'))),
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            pt(
              'SUN’IY LOKAL SINOV. Haqiqiy akkaunt ulanmagan, nashr va o‘chirish faqat sinov bazasida.',
            ),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 14),
          Text('Monitoring', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final p in platforms.keys)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(3),
                    child: Container(
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        children: [
                          InkWell(
                            key: ValueKey('pr-$p-post'),
                            onTap: api == null
                                ? null
                                : () {
                                    platform = p;
                                    comments = false;
                                    load();
                                  },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 12,
                                horizontal: 2,
                              ),
                              child: Column(
                                children: [
                                  CircleAvatar(
                                    backgroundColor: p == 'instagram'
                                        ? Colors.pink
                                        : Colors.blue,
                                    child: p == 'telegram'
                                        ? const Icon(
                                            Icons.telegram,
                                            color: Colors.white,
                                          )
                                        : p == 'instagram'
                                        ? const Icon(
                                            Icons.camera_alt_outlined,
                                            color: Colors.white,
                                          )
                                        : const Text(
                                            'f',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 28,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    platforms[p]!,
                                    textAlign: TextAlign.center,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const Divider(height: 1),
                          InkWell(
                            key: ValueKey('pr-$p-comments'),
                            onTap: api == null
                                ? null
                                : () {
                                    platform = p;
                                    comments = true;
                                    load();
                                  },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 12,
                                horizontal: 2,
                              ),
                              child: Text(
                                summary == null
                                    ? '…'
                                    : '+${rows(summary!['platforms']).firstWhere((x) => x['platform'] == p)['new_comments']} ${pt('yangi izoh')}',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.green,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
          if (busy)
            const Padding(
              padding: EdgeInsets.all(16),
              child: LinearProgressIndicator(),
            ),
          if (error != null) ...[
            Text(error!, key: const ValueKey('pr-error')),
            TextButton(
              onPressed: api == null ? null : load,
              child: Text(pt('Qayta tekshirish')),
            ),
            if (AccountScope.of(context) case final c?)
              TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => AccountPage(controller: c),
                  ),
                ),
                child: Text(pt('Mening akkauntim')),
              ),
          ],
          if (detail != null) ...[
            const Divider(),
            if (comments)
              PrComments(
                api: api!,
                platform: platform,
                data: detail!,
                onChanged: load,
              )
            else
              PrPost(data: detail!),
          ],
          const Divider(),
          Text(
            pt(
              'Bo‘limlar joylashuvi — ko‘rib chiqish uchun, yakuniy dizayn emas.',
            ),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          for (final x in [
            ('publish', 'Yangi post', Icons.send),
            ('comments', 'Izohlar', Icons.chat_bubble_outline),
            ('press', 'Press-reliz', Icons.article_outlined),
            ('work', 'Bajarilgan ishlar hisoboti', Icons.checklist),
            ('plan', 'Kontent-reja', Icons.calendar_month),
          ])
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: OutlinedButton.icon(
                key: ValueKey('pr-open-${x.$1}'),
                onPressed: api == null ? null : () => open(x.$1),
                icon: Icon(x.$3),
                label: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(pt(x.$2)),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

class PrPost extends StatelessWidget {
  final Map<String, dynamic> data;
  const PrPost({super.key, required this.data});
  @override
  Widget build(BuildContext context) {
    if (data['post'] == null) return Text(pt('Hali tasdiqlangan nashr yo‘q.'));
    final p = obj(data['post']),
        a = obj(p['analysis']),
        metrics = obj(p['metrics']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '${platforms[data['platform']]} — ${pt('oxirgi post')}',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        Text(
          p['published_at'] != null
              ? '${pt('Nashr vaqti')}: ${p['published_at']}'
              : '${pt('Nashr vaqti tekshirilmagan. Tasdiq')}: ${p['confirmed_at']}',
        ),
        SelectableText(p['body'] as String),
        const SizedBox(height: 12),
        Row(
          children: [
            for (final m in [
              ('views', 'Ko‘rishlar'),
              ('reactions', 'Reaksiyalar'),
              ('comments', 'Izohlar'),
            ])
              Expanded(
                child: Column(
                  children: [
                    Text(
                      '${obj(metrics[m.$1])['value'] ?? '—'}',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    Text(pt(m.$2), textAlign: TextAlign.center),
                    if (obj(metrics[m.$1])['value'] == null)
                      Text(
                        pt('Mavjud emas'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 11),
                      ),
                  ],
                ),
              ),
          ],
        ),
        const Divider(),
        Text(pt('Izohlar tahlili')),
        for (final l in labels.entries) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [Text(l.value), Text('${obj(a['labels'])[l.key]} ta')],
          ),
          LinearProgressIndicator(
            value: (a['historical_total'] as num) == 0
                ? 0
                : (obj(a['labels'])[l.key] as num) /
                      (a['historical_total'] as num),
          ),
          const SizedBox(height: 8),
        ],
        Text(
          '${pt('Qamrov: lokal tarix, o‘chirilganlar ham kiradi. Tasnifsiz')}: ${a['unclassified']}',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

class PrComments extends StatefulWidget {
  final PrApi api;
  final String platform;
  final Map<String, dynamic> data;
  final Future<void> Function() onChanged;
  const PrComments({
    super.key,
    required this.api,
    required this.platform,
    required this.data,
    required this.onChanged,
  });
  @override
  State<PrComments> createState() => _CommentsState();
}

class _CommentsState extends State<PrComments> {
  String? error;
  bool busy = false;
  final advice = <String, String>{};
  Future<void> act(Future<void> Function() f, {bool refresh = true}) async {
    setState(() => busy = true);
    try {
      await f();
      if (refresh) await widget.onChanged();
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        '${platforms[widget.platform]} — ${pt('yangi izohlar')}',
        style: Theme.of(context).textTheme.titleMedium,
      ),
      if (error != null) Text(error!),
      if (rows(widget.data['comments']).isEmpty) Text(pt('Yangi izoh yo‘q.')),
      for (final c in rows(widget.data['comments']))
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(c['body'] as String),
                Wrap(
                  spacing: 4,
                  children: [
                    for (final l in labels.entries)
                      OutlinedButton(
                        onPressed: busy
                            ? null
                            : () => act(() async {
                                await widget.api.call('comments.label', {
                                  'platform': widget.platform,
                                  'comment_id': c['id'],
                                  'label': l.key,
                                  'revision': c['label_revision'],
                                  'command_key': cmd(),
                                });
                              }),
                        child: Text(l.value),
                      ),
                  ],
                ),
                TextButton(
                  onPressed: busy
                      ? null
                      : () => act(() async {
                          final r = await widget.api.call('memory.recommend', {
                            'comment_id': c['id'],
                          });
                          advice[c['id']
                              as String] = r['status'] == 'suggestion'
                              ? '${pt('Tavsiya')}: ${labels[r['suggested_label']]}. ${pt('Inson tasdig‘i kerak.')}'
                              : pt('Dalil yetarli emas. Majburiy tasnif yo‘q.');
                        }, refresh: false),
                  child: Text(pt('Shaxsiy tavsiya')),
                ),
                if (advice[c['id']] != null) Text(advice[c['id']]!),
                TextButton.icon(
                  onPressed: busy
                      ? null
                      : () => act(() async {
                          final yes = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: Text(pt('Faqat sun’iy izohni o‘chirish?')),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx, false),
                                  child: const Text('Bekor'),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx, true),
                                  child: Text(pt('O‘chirish')),
                                ),
                              ],
                            ),
                          );
                          if (yes == true) {
                            await widget.api.call('comments.delete', {
                              'platform': widget.platform,
                              'comment_id': c['id'],
                              'confirmed': true,
                              'command_key': cmd(),
                            });
                          }
                        }),
                  icon: const Icon(Icons.delete_outline),
                  label: Text(pt('Alohida o‘chirish')),
                ),
              ],
            ),
          ),
        ),
    ],
  );
}

class PrModulePage extends StatefulWidget {
  final PrApi api;
  final String kind;
  final PrPick? pickFile;
  const PrModulePage({
    super.key,
    required this.api,
    required this.kind,
    this.pickFile,
  });
  @override
  State<PrModulePage> createState() => _ModuleState();
}

class _ModuleState extends State<PrModulePage> {
  final c = <String, TextEditingController>{};
  Map<String, dynamic> result = {};
  List<Map<String, dynamic>> accounts = [], savedRuns = [];
  Timer? reminderTimer;
  final selected = <String>{};
  String profile = 'new_latin',
      phase = 'before',
      period = 'daily',
      planTab = 'prepare',
      direction = 'commercial',
      selectedPlatform = 'facebook';
  String? asset, documentId;
  String command = cmd(), manualCommand = cmd();
  bool busy = false, confirmed = false, sourceDirty = false, textDirty = false;
  String? error, message;
  Map<String, dynamic>? preview;
  TextEditingController ctrl(String k) =>
      c.putIfAbsent(k, () => TextEditingController());
  String get day => DateTime.now().toIso8601String().split('T').first;
  @override
  void initState() {
    super.initState();
    ctrl('anchor').text = day;
    ctrl('zone').text = 'Asia/Tashkent';
    ctrl('month').text = day;
    load();
    if (widget.kind == 'plan') {
      reminderTimer = Timer.periodic(const Duration(seconds: 15), (_) {
        if (mounted && !busy) checkReminders();
      });
    }
  }

  @override
  void dispose() {
    reminderTimer?.cancel();
    for (final v in c.values) {
      v.dispose();
    }
    super.dispose();
  }

  Future<void> run(Future<void> Function() fn) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await fn();
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> load() async => run(() async {
    switch (widget.kind) {
      case 'publish':
        accounts = rows((await widget.api.call('publish.accounts'))['items']);
        final history = rows((await widget.api.call('publish.list'))['items']);
        if (history.isNotEmpty) {
          result = await widget.api.call('publish.material', {
            'id': history.first['id'],
          });
        }
      case 'press':
        savedRuns = rows((await widget.api.call('press.list'))['items']);
      case 'comments':
        result = await widget.api.call('comments.list', {
          'platform': selectedPlatform,
        });
        result['samples'] = (await widget.api.call('memory.samples'))['items'];
      case 'work':
        result = await widget.api.call('work.view', {
          'period': period,
          'anchor': ctrl('anchor').text,
        });
      case 'plan':
        if (planTab == 'monthly') {
          result = await widget.api.call('plan.monthly', {
            'anchor': ctrl('month').text,
          });
        } else if (planTab != 'prepare') {
          result = await widget.api.call('plan.tasks', {
            'status': planTab == 'done' ? 'done' : null,
          });
          final reminders = await widget.api.call('plan.reminders');
          final due = rows(reminders['items']);
          if (due.isNotEmpty) {
            message =
                '🔔 ${pt('Vaqti kelgan')}: ${due.map((x) => obj(x['task'])['title']).join('; ')}';
            for (final r in due) {
              await widget.api.call('plan.notice', {'id': r['id']});
            }
          }
        }
      default:
        break;
    }
  });
  Widget field(
    String k,
    String label, {
    int lines = 2,
    bool readOnly = false,
  }) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: TextField(
      key: ValueKey('pr-field-$k'),
      controller: ctrl(k),
      maxLines: lines,
      readOnly: readOnly,
      decoration: InputDecoration(
        labelText: pt(label),
        border: const OutlineInputBorder(),
      ),
      onChanged: (_) {
        setState(() {
          if (k == 'manual') manualCommand = cmd();
          if (k == 'participants' || k == 'additional') {
            sourceDirty = true;
            command = cmd();
            confirmed = false;
          }
          if (k == 'editor') {
            textDirty = true;
            confirmed = false;
          }
          if (k == 'final') confirmed = false;
          if (k == 'raw') {
            preview = null;
            confirmed = false;
          }
        });
      },
    ),
  );
  Widget button(
    String label,
    Future<void> Function() fn, {
    bool enabled = true,
    String? key,
  }) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: FilledButton(
      key: key == null ? null : ValueKey(key),
      onPressed: busy || !enabled ? null : () => run(fn),
      child: Padding(padding: const EdgeInsets.all(10), child: Text(pt(label))),
    ),
  );
  Widget choose(
    String label,
    String value,
    Map<String, String> choices,
    void Function(String) change,
  ) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: DropdownButtonFormField<String>(
      key: ValueKey('$label-$value'),
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: pt(label),
        border: const OutlineInputBorder(),
      ),
      items: [
        for (final e in choices.entries)
          DropdownMenuItem(
            value: e.key,
            child: Text(pt(e.value), overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: busy
          ? null
          : (v) {
              if (v != null) setState(() => change(v));
            },
    ),
  );
  Future<void> checkReminders() async {
    try {
      final r = await widget.api.call('plan.reminders');
      final due = rows(r['items']);
      if (due.isNotEmpty && mounted) {
        setState(
          () => message =
              '🔔 ${due.map((r) => obj(r['task'])['title']).join('; ')}',
        );
        for (final item in due) {
          await widget.api.call('plan.notice', {'id': item['id']});
        }
      }
    } catch (_) {
      /* No synthetic delivery success on a connection error. */
    }
  }

  Future<void> pick(bool doc) async {
    final f = await (widget.pickFile ?? pickPrFile)(doc);
    if (f == null) return;
    final r = await widget.api.upload(f.bytes, f.name, document: doc);
    if (doc) {
      documentId = r['document_id'] as String;
      command = cmd();
      sourceDirty = true;
      confirmed = false;
    } else {
      asset = r['id'] as String;
      preview = null;
      confirmed = false;
    }
    message = f.name;
  }

  Future<void> saveExport(String format) async {
    final current = obj(result['current']);
    final r = await widget.api.call('press.export', {
      'id': result['run_id'],
      'version': current['id'],
      'format': format,
    });
    await FilePicker.saveFile(
      dialogTitle: pt('Faylni saqlash'),
      fileName: 'press-reliz.$format',
      bytes: base64Decode(r['content_base64'] as String),
    );
    message = pt('Fayl saqlash oynasi ochildi.');
  }

  void showRun(Map<String, dynamic> r) {
    result = r;
    documentId = obj(r['analysis'])['document_id'] as String?;
    if (r['phase'] != null) phase = r['phase'] as String;
    if (r['input_sources'] != null) {
      final sources = obj(r['input_sources']);
      ctrl('participants').text = sources['participants'] as String? ?? '';
      ctrl('additional').text = sources['additional'] as String? ?? '';
    }
    ctrl('editor').text = obj(r['current'])['text'] as String;
    profile = obj(r['current'])['profile'] as String? ?? profile;
    sourceDirty = false;
    textDirty = false;
    confirmed = false;
  }

  Future<void> editWork(Map<String, dynamic> e) async {
    final edit = TextEditingController(
      text: e['description_original'] as String? ?? e['description'] as String,
    );
    final value = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(pt('Ishni tahrirlash')),
        content: TextField(controller: edit, maxLines: 4),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Bekor'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, edit.text),
            child: Text(pt('Saqlash')),
          ),
        ],
      ),
    );
    edit.dispose();
    if (value != null) {
      await widget.api.call('work.change', {
        'id': e['id'],
        'description': value,
        'expected_revision': e['revision'],
        'command_key': cmd(),
      });
      result = await widget.api.call('work.view', {
        'period': period,
        'anchor': ctrl('anchor').text,
      });
    }
  }

  List<Widget> publish() => [
    field('source', 'Post matni', lines: 5),
    button('Rasm yoki video tanlash', () => pick(false)),
    if (message != null) Text(message!),
    choose(
      'Yozuv',
      profile,
      {'new_latin': 'Lotin — Ö Ğ Ş Ç', 'cyrillic': 'Kirill'},
      (v) {
        profile = v;
        preview = null;
        confirmed = false;
      },
    ),
    for (final a in accounts)
      CheckboxListTile(
        title: Text(platforms[a['platform']] ?? a['platform'] as String),
        value: selected.contains(a['id']),
        onChanged: busy
            ? null
            : (v) => setState(() {
                v == true
                    ? selected.add(a['id'] as String)
                    : selected.remove(a['id']);
                preview = null;
                confirmed = false;
              }),
      ),
    field('when', 'Reja vaqti (bo‘sh — hozir): YYYY-MM-DDTHH:MM', lines: 1),
    field('zone', 'Vaqt zonasi', lines: 1),
    button('Yakuniy ko‘rinishni tekshirish', () async {
      preview = await widget.api.call('publish.preview', {
        'source_text': ctrl('source').text,
        'profile': profile,
        'account_ids': selected.toList(),
        'asset_ids': asset == null ? [] : [asset],
        if (ctrl('when').text.isNotEmpty) 'local_time': ctrl('when').text,
        'timezone': ctrl('zone').text,
      });
      ctrl('final').text = preview!['final_text'] as String;
      command = cmd();
      confirmed = false;
    }),
    if (preview != null) ...[
      field('final', 'Yakuniy matn', lines: 5),
      Text('${preview!['validation_errors']}'),
      button('Tahrirlangan matnni qayta tekshirish', () async {
        preview = await widget.api.call('publish.preview', {
          'source_text': ctrl('source').text,
          'profile': profile,
          'account_ids': selected.toList(),
          'asset_ids': asset == null ? [] : [asset],
          'timezone': ctrl('zone').text,
          if (ctrl('when').text.isNotEmpty) 'local_time': ctrl('when').text,
          'final_override': ctrl('final').text,
        });
        command = cmd();
        confirmed = false;
      }),
      CheckboxListTile(
        value: confirmed,
        onChanged: busy ? null : (v) => setState(() => confirmed = v ?? false),
        title: Text(pt('Yakuniy matnni tekshirdim va tasdiqlayman.')),
      ),
      button(
        'Sun’iy nashrni tasdiqlash',
        () async {
          result = await widget.api.call('publish.submit', {
            'preview_id': preview!['preview_id'],
            'approved_text': ctrl('final').text,
            'client_key': command,
            'human_confirmed': true,
          });
        },
        enabled: confirmed && preview!['can_submit'] == true,
        key: 'pr-submit',
      ),
    ],
    for (final j in rows(result['jobs']))
      ListTile(
        title: Text(platforms[j['platform']]!),
        subtitle: Text(
          '${j['state']} · ${j['error_code'] ?? ''}\n${j['published_at'] ?? j['due_at']}',
        ),
      ),
    if (result['material_id'] != null)
      button('Nashr holatini yangilash', () async {
        result = await widget.api.call('publish.material', {
          'id': result['material_id'],
        });
      }),
  ];
  List<Widget> press() => [
    for (final saved in savedRuns)
      TextButton(
        onPressed: busy
            ? null
            : () => run(() async {
                showRun(
                  await widget.api.call('press.get', {'id': saved['id']}),
                );
              }),
        child: Text(saved['title'] as String),
      ),
    button('PDF, DOCX yoki matnli nizom tanlash', () => pick(true)),
    if (message != null) Text(message!),
    field('participants', 'Qatnashchilar', lines: 4),
    field('additional', 'Qo‘shimcha ma’lumotlar', lines: 4),
    choose(
      'Rejim',
      phase,
      {'before': 'Tadbirdan oldin', 'after': 'Tadbirdan keyin'},
      (v) {
        phase = v;
        sourceDirty = true;
        confirmed = false;
      },
    ),
    button('Manbalardan qoralama tayyorlash', () async {
      showRun(
        await widget.api.call('press.prepare', {
          'document_id': documentId,
          'participants': ctrl('participants').text,
          'additional': ctrl('additional').text,
          'phase': phase,
          'client_key': command,
        }),
      );
    }, enabled: documentId != null),
    if (result['current'] != null) ...[
      for (final q in rows(obj(result['analysis'])['questions']))
        Text('${q['question'] ?? q['message'] ?? q['code']}'),
      field('editor', 'Muharrir matni', lines: 10),
      choose(
        'Matn yozuvi',
        profile,
        {'new_latin': 'Yangi lotin', 'cyrillic': 'Kirill'},
        (v) {
          profile = v;
          textDirty = true;
          confirmed = false;
        },
      ),
      button('Tahrirni saqlash', () async {
        showRun(
          await widget.api.call('press.save', {
            'id': result['run_id'],
            'text': ctrl('editor').text,
            'profile': profile,
            'expected_version': obj(result['current'])['id'],
            'convert': true,
          }),
        );
      }),
      if (sourceDirty) Text(pt('Manba o‘zgargan. Yangi qoralama tayyorlang.')),
      CheckboxListTile(
        value: confirmed,
        onChanged: busy ? null : (v) => setState(() => confirmed = v ?? false),
        title: Text(pt('Faktlar va yakuniy matnni tekshirdim.')),
      ),
      button('Press-relizni tasdiqlash', () async {
        await widget.api.call('press.approve', {
          'id': result['run_id'],
          'version': obj(result['current'])['id'],
          'text_hash': obj(result['current'])['text_hash'],
          'human_confirmed': true,
        });
        showRun(await widget.api.call('press.get', {'id': result['run_id']}));
      }, enabled: confirmed && !sourceDirty && !textDirty),
      if (obj(result['current'])['status'] == 'approved')
        Wrap(
          spacing: 8,
          children: [
            for (final f in ['docx', 'pdf', 'txt'])
              OutlinedButton(
                onPressed: busy ? null : () => run(() => saveExport(f)),
                child: Text(f.toUpperCase()),
              ),
          ],
        ),
    ],
  ];
  List<Widget> work() => [
    field('manual', 'Bajargan ishingiz', lines: 3),
    button('Ish qo‘shish', () async {
      await widget.api.call('work.add', {
        'description': ctrl('manual').text,
        'command_key': manualCommand,
      });
      ctrl('manual').clear();
      manualCommand = cmd();
      result = await widget.api.call('work.view', {
        'period': period,
        'anchor': ctrl('anchor').text,
      });
    }),
    field('anchor', 'Hisobot sanasi YYYY-MM-DD', lines: 1),
    choose('Davr', period, {
      'daily': 'Kunlik',
      'weekly': 'Haftalik',
      'monthly': 'Oylik',
      'yearly': 'Yillik',
    }, (v) => period = v),
    button('Davrni ko‘rish', () async {
      result = await widget.api.call('work.view', {
        'period': period,
        'anchor': ctrl('anchor').text,
      });
    }),
    for (final e in rows(result['events']))
      ListTile(
        title: Text(e['description'] as String),
        subtitle: Text('${e['source_kind']} · ${e['date_local']}'),
        trailing: e['editable'] == true
            ? IconButton(
                onPressed: busy ? null : () => run(() => editWork(e)),
                icon: const Icon(Icons.edit_outlined),
              )
            : null,
      ),
    button('Hisobot tayyorlash', () async {
      result = await widget.api.call('work.prepare', {
        'period': period,
        'anchor': ctrl('anchor').text,
      });
      ctrl('report').text = result['text'] as String;
    }),
    if (result['metrics'] != null)
      Text(
        '${pt('Materiallar')}: ${obj(result['metrics'])['materials_with_success_in_period']} · ${pt('Platforma nashrlari')}: ${obj(result['metrics'])['successful_platform_publications']}',
      ),
    if (ctrl('report').text.isNotEmpty) ...[
      field('report', 'Tayyor hisobot', lines: 12, readOnly: true),
      button('Hisobotni nusxalash', () async {
        await Clipboard.setData(ClipboardData(text: ctrl('report').text));
        message = pt('Nusxalandi.');
      }),
    ],
  ];
  List<Widget> plan() => [
    Wrap(
      spacing: 6,
      children: [
        for (final t in [
          ('prepare', 'Tayyorlash'),
          ('done', 'Bajarilgan'),
          ('planned', 'Rejada'),
          ('monthly', 'Oylik hisobot'),
        ])
          ChoiceChip(
            key: ValueKey('pr-plan-${t.$1}'),
            label: Text(pt(t.$2)),
            selected: planTab == t.$1,
            onSelected: busy
                ? null
                : (_) {
                    setState(() {
                      planTab = t.$1;
                      result = {};
                    });
                    load();
                  },
          ),
      ],
    ),
    if (planTab == 'prepare') ...[
      choose('PR yo‘nalishi', direction, {
        'commercial': 'Tijoriy PR',
        'sport': 'Sport PR',
        'organization': 'Tashkilot PR',
      }, (v) => direction = v),
      if (direction == 'commercial') ...[
        field('a0', 'Mahsulot kimga kerak?'),
        field('a1', 'Mahsulotsiz qanday muammo yuzaga keladi?'),
        field('a2', 'Biz qanday yechim beryapmiz?'),
        choose('Reja davri', period, {
          'daily': 'Kunlik',
          'weekly': 'Haftalik',
          'monthly': 'Oylik',
        }, (v) => period = v),
        field('anchor', 'Reja sanasi YYYY-MM-DD', lines: 1),
        field('zone', 'Vaqt zonasi', lines: 1),
        button('Prompt tayyorlash', () async {
          final r = await widget.api.call('plan.prompt', {
            'direction': direction,
            'period': period,
            'anchor': ctrl('anchor').text,
            'zone': ctrl('zone').text,
            'answers': [for (var i = 0; i < 3; i++) ctrl('a$i').text],
          });
          ctrl('prompt').text = r['text'] as String;
        }),
        if (ctrl('prompt').text.isNotEmpty) ...[
          field('prompt', 'Tashqi AI uchun prompt', lines: 8, readOnly: true),
          button('Promptni nusxalash', () async {
            await Clipboard.setData(ClipboardData(text: ctrl('prompt').text));
          }),
          Wrap(
            children: [
              for (final link in [
                ('ChatGPT', 'https://chatgpt.com/'),
                ('Gemini', 'https://gemini.google.com/'),
              ])
                TextButton(
                  onPressed: () => launchUrl(
                    Uri.parse(link.$2),
                    mode: LaunchMode.externalApplication,
                  ),
                  child: Text(link.$1),
                ),
            ],
          ),
          Text(pt('Prompt avtomatik yuborilmaydi. Javobni import qiling.')),
        ],
      ] else
        Text(
          pt(
            'Savollar hali tasdiqlanmagan. Umumiy import va eslatmalar mavjud.',
          ),
        ),
      field('raw', 'Tashqi reja — v1 JSON', lines: 7),
      button('JSON fayl tanlash', () async {
        final f = await FilePicker.pickFile(
          type: FileType.custom,
          allowedExtensions: ['json'],
        );
        if (f != null) {
          ctrl('raw').text = utf8.decode(await f.readAsBytes());
          preview = null;
          confirmed = false;
        }
      }),
      button('Importni oldindan tekshirish', () async {
        preview = await widget.api.call('plan.preview', {
          'raw': ctrl('raw').text,
        });
        confirmed = false;
      }),
      if (preview != null) ...[
        Text(
          preview!['valid'] == true
              ? pt('Tekshiruv o‘tdi. Vazifalar tasdiqsiz saqlanmaydi.')
              : '${preview!['errors']}',
        ),
        for (final t in rows(preview!['tasks']))
          ListTile(
            title: Text(t['topic'] as String),
            subtitle: Text(
              '${t['date']} ${t['time']} · ${t['platform'] ?? '—'}',
            ),
          ),
        CheckboxListTile(
          value: confirmed,
          onChanged: busy || preview!['valid'] != true
              ? null
              : (v) => setState(() => confirmed = v ?? false),
          title: Text(pt('Sanalar va vazifalarni tekshirdim.')),
        ),
        button('Rejani saqlash', () async {
          final r = await widget.api.call('plan.confirm', {
            'id': preview!['preview_id'],
            'confirmed': true,
          });
          message =
              '${r['created_count']} ${pt('yangi vazifa')}, ${r['duplicate_count']} ${pt('takror')}. ';
          confirmed = false;
        }, enabled: confirmed && preview!['valid'] == true),
      ],
    ] else if (planTab == 'monthly') ...[
      field('month', 'Oy ichidagi sana YYYY-MM-DD', lines: 1),
      button('Oylik hisobotni olish', () async {
        result = await widget.api.call('plan.monthly', {
          'anchor': ctrl('month').text,
        });
      }),
      if (result['planned'] != null)
        Text(
          '${pt('Rejalashtirilgan')}: ${result['planned']}\n${pt('Bajarilgan')}: ${result['done']}\n${pt('Bajarilmagan')}: ${result['not_done']}\n${pt('Kutilmoqda')}: ${result['pending']}\n${result['completion_percent'] ?? pt('Reja yo‘q — foiz hisoblanmaydi')} ${pt('Bajarilgan / barcha rejalashtirilgan × 100')}',
        ),
    ] else ...[
      Text(
        pt(
          'Eslatma faqat sahifa ochiq paytda tekshiriladi; yopiq telefondagi bildirishnoma tasdiqlanmagan.',
        ),
      ),
      for (final t in rows(
        result['items'],
      ).where((t) => planTab != 'planned' || t['status'] != 'done'))
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(t['title'] as String),
                Text(
                  '${t['due_local']} · ${t['platform'] ?? '—'} · ${t['status']}',
                ),
                if (t['decided_local'] != null)
                  Text('${pt('Qaror')}: ${t['decided_local']}'),
                if (t['status'] == 'planned')
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final d in [
                        ('done', 'Bajardim'),
                        ('not_done', 'Bajarmadim'),
                      ])
                        OutlinedButton(
                          onPressed: busy
                              ? null
                              : () => run(() async {
                                  await widget.api.call('plan.decide', {
                                    'id': t['id'],
                                    'status': d.$1,
                                    'revision': t['revision'],
                                    'command_key': cmd(),
                                  });
                                  result = await widget.api.call('plan.tasks', {
                                    'status': planTab == 'done' ? 'done' : null,
                                  });
                                }),
                          child: Text(d.$2),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ),
    ],
  ];
  @override
  Widget build(BuildContext context) {
    final title = {
      'publish': 'Yangi post',
      'comments': 'Izohlar',
      'press': 'Press-reliz',
      'work': 'Bajarilgan ishlar',
      'plan': 'Kontent-reja',
    }[widget.kind]!;
    return Scaffold(
      appBar: AppBar(
        title: Text(pt(title)),
        actions: [
          IconButton(
            onPressed: busy ? null : load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              pt(
                'SUN’IY LOKAL PR. Haqiqiy platformaga nashr amalga oshirilmaydi.',
              ),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (busy) const LinearProgressIndicator(),
            if (error != null)
              Text(error!, key: const ValueKey('pr-module-error')),
            if (message != null) Text(message!),
            ...switch (widget.kind) {
              'publish' => publish(),
              'press' => press(),
              'work' => work(),
              'plan' => plan(),
              _ => [
                choose('Platforma', selectedPlatform, platforms, (v) {
                  selectedPlatform = v;
                  Future.microtask(load);
                }),
                if (result.containsKey('comments'))
                  PrComments(
                    api: widget.api,
                    platform: selectedPlatform,
                    data: result,
                    onChanged: load,
                  ),
                Text(pt('Inson tasdiqlagan shaxsiy namunalar')),
                for (final s in rows(result['samples']))
                  ListTile(
                    title: Text(s['original_text'] as String),
                    subtitle: Text('${labels[s['label']]} · ${s['version']}'),
                  ),
              ],
            },
          ],
        ),
      ),
    );
  }
}
