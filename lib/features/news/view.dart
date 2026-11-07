import 'dart:convert';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import '../../ui/design.dart';
import '../accounts/service.dart';

class NewsCardData {
  final String id, title, summary, source, target, image;
  const NewsCardData(
    this.id,
    this.title,
    this.summary,
    this.source,
    this.target,
    this.image,
  );
  static NewsCardData? parse(dynamic value) {
    if (value is! Map) return null;
    String str(String key) => value[key] is String ? value[key] as String : '';
    final source = Uri.tryParse(str('source_url')),
        target = Uri.tryParse(str('target_url'));
    if (str('id').isEmpty ||
        str('title').isEmpty ||
        source?.scheme != 'https' ||
        target?.scheme != 'https' ||
        target!.userInfo.isNotEmpty) {
      return null;
    }
    final allowed = ['t.me', 'instagram.com', 'youtube.com', 'youtu.be'];
    if (!allowed.any((h) => target.host == h || target.host.endsWith('.$h'))) {
      return null;
    }
    final image = Uri.tryParse(str('image_url'));
    return NewsCardData(
      str('id'),
      str('title'),
      str('summary'),
      source.toString(),
      target.toString(),
      image?.scheme == 'https' ? image.toString() : '',
    );
  }
}

Future<List<NewsCardData>> loadNewsSnapshot() async {
  final decoded = jsonDecode(
    await rootBundle.loadString('assets/news/channel.json'),
  ) as Map;
  return (decoded['items'] as List)
      .map(NewsCardData.parse)
      .whereType<NewsCardData>()
      .toList();
}

Future<List<NewsCardData>> loadNews() async {
  List<NewsCardData> parse(String body) =>
      ((jsonDecode(body) as Map)['items'] as List)
          .map(NewsCardData.parse)
          .whereType<NewsCardData>()
          .take(30)
          .toList();
  try {
    final base = AccountController.base;
    if (base.startsWith('https://')) {
      final response = await http
          .get(
            Uri.parse(base).replace(path: '/v1/news'),
            headers: {'Accept': 'application/json'},
          )
          .timeout(const Duration(seconds: 12));
      if (response.statusCode == 200) {
        return parse(response.body);
      }
    }
  } catch (_) {
    /* An actual channel snapshot is available, never fake news. */
  }
  return parse(await rootBundle.loadString('assets/news/channel.json'));
}

class NewsFeed extends StatefulWidget {
  final bool compact;
  const NewsFeed({super.key, this.compact = false});
  @override
  State<NewsFeed> createState() => _NewsFeedState();
}

class _NewsFeedState extends State<NewsFeed> {
  late Future<List<NewsCardData>> news = loadNewsSnapshot();
  final pages = PageController(viewportFraction: .94);
  @override
  void initState() {
    super.initState();
    unawaited(update());
  }

  Future<void> update() async {
    final fresh = await loadNews();
    if (mounted) {
      setState(() {
        news = Future.value(fresh);
      });
    }
  }

  @override
  void dispose() {
    pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<NewsCardData>>(
    future: news,
    builder: (context, snapshot) {
      final items = snapshot.data ?? const <NewsCardData>[];
      final children = <Widget>[
        Row(
          children: [
            Expanded(
              child: Text(
                'Yangiliklar',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
            ),
            IconButton(
              tooltip: 'Yangilash',
              onPressed: () => setState(() {
                news = loadNews();
              }),
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        const Text('@ustozjurnalist • Havolani bosib asl xabarni oching'),
        if (snapshot.connectionState == ConnectionState.waiting)
          const Text('Yangilanmoqda…'),
        if (snapshot.hasError)
          const Text('Yangiliklar yuklanmadi. Qayta urinib ko‘ring.'),
        if (snapshot.connectionState == ConnectionState.done && items.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Text('Yangi xabarlar tez kunda.'),
          ),
        if (widget.compact && items.isNotEmpty)
          SizedBox(
            height:
                340 +
                (MediaQuery.textScalerOf(context).scale(16) / 16 - 1) * 190,
            child: PageView.builder(
              controller: pages,
              itemCount: items.length,
              itemBuilder: (context, i) =>
                  NewsTile(item: items[i], compact: true),
            ),
          )
        else
          ...items.map((item) => NewsTile(item: item)),
      ];
      return widget.compact
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: children,
            )
          : Content(children: children);
    },
  );
}

class NewsTile extends StatelessWidget {
  final NewsCardData item;
  final bool compact;
  const NewsTile({super.key, required this.item, this.compact = false});
  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: () async {
        final opened = await launchUrl(
          Uri.parse(item.target),
          mode: LaunchMode.externalApplication,
        );
        if (!opened && context.mounted) {
          notice(
            context,
            'Havola ochilmadi. Internet yoki Instagram/Telegram ilovasini tekshiring.',
          );
        }
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (item.image.isNotEmpty)
            Image.network(
              item.image,
              height: compact ? 150 : 200,
              width: double.infinity,
              fit: BoxFit.cover,
              cacheWidth: 800,
              webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
              errorBuilder: (_, _, _) => Container(
                height: 100,
                color: const Color(0xffE7EFF8),
                child: const Center(child: Icon(Icons.newspaper, size: 44)),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  maxLines: compact ? 3 : 5,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                if (!compact && item.summary.isNotEmpty)
                  Text(
                    item.summary,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                  ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      item.target.contains('instagram.com')
                          ? Icons.open_in_new
                          : Icons.telegram,
                      size: 18,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        item.target.contains('instagram.com')
                            ? 'Instagram’da ochish'
                            : 'Telegram’da ochish',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
