import 'package:url_launcher/url_launcher.dart';

import 'network_native.dart' if (dart.library.js_interop) 'network_web.dart';

Future<String?> openAdmissionVideo(
  String url, {
  Future<bool> Function()? online,
  Future<bool> Function(Uri)? launch,
}) async {
  final u = Uri.tryParse(url);
  if (u == null ||
      u.scheme != 'https' ||
      u.host != 'youtu.be' ||
      !RegExp(r'^/[A-Za-z0-9_-]{11}$').hasMatch(u.path)) {
    return 'Video havolasi noto‘g‘ri.';
  }
  if (!await (online ?? admissionOnline)()) {
    return 'Video uchun internet kerak. Dars matni va mashqlar offline ishlaydi.';
  }
  try {
    if (!await (launch ??
        ((uri) => launchUrl(uri, mode: LaunchMode.externalApplication)))(u)) {
      return 'YouTube ochilmadi. Internetni tekshiring va qayta urinib ko‘ring.';
    }
  } catch (_) {
    return 'Video ochilmadi. Internetni tekshiring va qayta urinib ko‘ring.';
  }
  return null;
}
