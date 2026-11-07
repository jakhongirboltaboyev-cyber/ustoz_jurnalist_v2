import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../ui/design.dart';
import 'service.dart';

class LinkRequestPage extends StatefulWidget {
  final AccountController controller;
  final String provider;
  const LinkRequestPage({
    super.key,
    required this.controller,
    required this.provider,
  });
  @override
  State<LinkRequestPage> createState() => _LinkRequestPageState();
}

class _LinkRequestPageState extends State<LinkRequestPage>
    with WidgetsBindingObserver {
  String? id, owner, label, error;
  String status = 'waiting';
  bool busy = false, resumed = true;
  Timer? timer;
  AccountController get c => widget.controller;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    owner = c.uid;
    unawaited(create());
    timer = Timer.periodic(const Duration(seconds: 4), (_) => poll());
  }

  @override
  void dispose() {
    timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    resumed = s == AppLifecycleState.resumed;
    if (resumed) unawaited(poll());
  }

  Future<void> create() async {
    try {
      final r = await c.callPrivate(
        'POST',
        '/v1/auth/link/requests',
        data: {'provider': widget.provider},
      );
      if (mounted && owner == c.uid) {
        setState(() => id = r['request_id'] as String);
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => error = 'Bog‘lashni boshlab bo‘lmadi. Qayta urinib ko‘ring.',
        );
      }
    }
  }

  Future<void> poll() async {
    if (!mounted ||
        !resumed ||
        busy ||
        id == null ||
        owner != c.uid ||
        status == 'approved') {
      return;
    }
    busy = true;
    try {
      final r = await c.callPrivate('GET', '/v1/auth/link/requests/$id');
      if (mounted && owner == c.uid) {
        setState(() {
          status = r['status'];
          label = r['candidate_label'];
          error = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => error = 'Ulanish uzildi yoki 5 daqiqalik muddat tugadi. Yangidan boshlashingiz mumkin.',
        );
      }
    } finally {
      busy = false;
    }
  }

  Future<void> launch() async {
    final target = widget.provider == 'telegram'
        ? Uri.https('t.me', '/ustozjurnalistbot', {'start': 'link_$id'})
        : Uri.parse('ustozjurnalist://link/$id');
    try {
      if (!await launchUrl(target, mode: LaunchMode.externalApplication) &&
          mounted) {
        notice(
          context,
          'Mos Telegram yoki Ustoz jurnalist mobil ilovasi o‘rnatilmagan.',
        );
      }
    } catch (_) {
      if (mounted) {
        notice(
          context,
          'Ilovani ochib bo‘lmadi. Mobil ilova o‘rnatilganini tekshiring.',
        );
      }
    }
  }

  Future<void> approve() async {
    setState(() => busy = true);
    try {
      await c.callPrivate('POST', '/v1/auth/link/requests/$id/approve');
      await c.fetchAccountDetails();
      if (mounted) setState(() => status = 'approved');
    } catch (_) {
      if (mounted) {
        setState(
          () => error = 'Bog‘lanmadi. Hisob boshqa akkauntga bog‘langan bo‘lishi mumkin. Ma’lumotlar birlashtirilmadi.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PageFrame(
    title: 'Hisobni bog‘lash',
    showDemo: false,
    children: [
      const Text(
        'Parol yoki token nusxalash shart emas. Ikkinchi ilovada provayderni tanlang, so‘ng bu yerga qaytib hisobni tekshiring.',
      ),
      if (error != null) Text(error!),
      if (status == 'approved')
        const Text(
          'Hisob bog‘landi. Shu hisob bilan boshqa qurilmada ham kirishingiz mumkin.',
        )
      else ...[
        if (id != null)
          FilledButton.icon(
            onPressed: busy ? null : launch,
            icon: const Icon(Icons.open_in_new),
            label: Text(
              widget.provider == 'telegram'
                  ? 'Telegram’da tasdiqlash'
                  : 'Mobil ilovada Google’ni tanlash',
            ),
          ),
        if (label != null) ...[
          Text('Bog‘lanadigan hisob: $label'),
          const Text(
            'Bu sizning hisobingiz ekanini tekshiring. Boshqa odam yuborgan so‘rovni tasdiqlamang.',
          ),
          FilledButton(
            onPressed: busy ? null : approve,
            child: const Text('Bu mening hisobim — bog‘lash'),
          ),
        ],
        OutlinedButton(
          onPressed: busy ? null : poll,
          child: const Text('Holatni yangilash'),
        ),
        TextButton(
          onPressed: () async {
            if (id != null) {
              try {
                await c.callPrivate('DELETE', '/v1/auth/link/requests/$id');
              } catch (_) {}
            }
            if (context.mounted) Navigator.pop(context);
          },
          child: const Text('Bekor qilish'),
        ),
      ],
    ],
  );
}

/// Accessible before login, but grants no session/data access. It offers a
/// cryptographically verified provider to a request; owner approval is separate.
class LinkOfferPage extends StatefulWidget {
  final String requestId;
  const LinkOfferPage({super.key, required this.requestId});
  @override
  State<LinkOfferPage> createState() => _LinkOfferPageState();
}

class _LinkOfferPageState extends State<LinkOfferPage> {
  String? provider, error;
  bool busy = false, offered = false, loaded = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!loaded) {
      loaded = true;
      unawaited(load());
    }
  }

  Future<void> load() async {
    try {
      final r = await AccountScope.of(context)!.callPrivate(
        'GET',
        '/v1/auth/link/requests/${widget.requestId}/offer',
        authorized: false,
      );
      if (mounted) setState(() => provider = r['provider']);
    } catch (_) {
      if (mounted) {
        setState(() => error = 'Bog‘lash so‘rovi tugagan yoki bekor qilingan.');
      }
    }
  }

  Future<void> offer() async {
    setState(() => busy = true);
    try {
      await AccountScope.of(context)!
          .offerProvider(widget.requestId, provider!);
      if (mounted) setState(() => offered = true);
    } catch (_) {
      if (mounted) {
        setState(
          () => error =
              'Provayder tasdiqlanmadi. So‘rovni boshlagan ilovada yangilang.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AccountScope.of(context);
    final supported = c != null && provider != null && c.canOffer(provider!);
    return PageFrame(
      title: 'Hisobni tasdiqlash',
      showDemo: false,
      children: [
        const Text(
          'Faqat o‘zingiz boshlagan bog‘lashni tasdiqlang. Bu amal hali hisoblarni birlashtirmaydi; boshlagan qurilmada alohida yakuniy tasdiq kerak.',
        ),
        if (error != null) Text(error!),
        if (offered)
          const Text(
            'Provayder tasdiqlandi. Endi boshlagan qurilmangizga qaytib hisobni tekshiring va bog‘lang.',
          )
        else if (supported)
          FilledButton(
            onPressed: busy ? null : offer,
            child: Text(
              provider == 'google'
                  ? 'Google hisobimni tanlash'
                  : 'Telegram hisobimni tasdiqlash',
            ),
          )
        else if (provider != null)
          const Text(
            'Google uchun mobil ilovadan, Telegram uchun bot ichidagi Mini App’dan oching.',
          ),
      ],
    );
  }
}
