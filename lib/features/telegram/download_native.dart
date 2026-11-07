import 'package:url_launcher/url_launcher.dart';

Future<void> openTelegramDownload(String url, String filename) async {
  if (!await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication)) {
    throw StateError('Download unavailable');
  }
}
