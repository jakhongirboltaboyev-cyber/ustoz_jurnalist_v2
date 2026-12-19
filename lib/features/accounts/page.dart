import '../../product/config.dart';

import 'package:url_launcher/url_launcher.dart';

import '../notiqlik/reminders.dart';

import 'package:flutter/material.dart';

import '../../ui/design.dart';
import '../admin/admin_page.dart';
import 'service.dart';
import 'link_page.dart';
import 'google_login_button.dart';

import 'package:flutter/foundation.dart' show kIsWeb;

class AccountPage extends StatefulWidget {
  final AccountController controller;
  const AccountPage({super.key, required this.controller});
  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  final nick = TextEditingController();
  bool working = false;
  int _actionGeneration = 0;
  AccountController get c => widget.controller;

  @override
  void initState() {
    super.initState();
    if (c.signedIn) {
      c.fetchAccountDetails();
    }
  }

  @override
  void dispose() {
    c.cancelLogin(notify: false);
    nick.dispose();
    super.dispose();
  }

  Future<bool> confirm(String text) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Tasdiqlang'),
          content: Text(text),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Bekor qilish'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Tasdiqlash'),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> action(Future<void> Function() fn) async {
    final generation = ++_actionGeneration;
    setState(() => working = true);
    try {
      await fn();
    } on AccountConflict {
      if (mounted) {
        notice(
          context,
          'Serverda boshqa nusxa mavjud yoki bu hisob allaqachon boshqa profilga bog‘langan.',
        );
      }
    } on AccountForbidden {
      if (mounted) {
        notice(
          context,
          'Ruxsat berilmadi: Ushbu amal uchun yetarli huquq mavjud emas.',
        );
      }
    } on AccountBadRequest catch (e) {
      if (mounted) {
        notice(context, e.message ?? 'Amalni bajarib bo‘lmadi.');
      }
    } catch (_) {
      if (mounted) {
        notice(
          context,
          'Bajarilmadi. Internet va serverni tekshiring. Lokal ma’lumotlar saqlandi.',
        );
      }
    }
    if (mounted && generation == _actionGeneration) {
      setState(() => working = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: c,
    builder: (context, _) => PageFrame(
      title: 'Mening akkauntim',
      showDemo: false,
      children: [
        TextButton.icon(
          onPressed: () => launchUrl(
            Uri.parse('${AccountController.base}/privacy-policy'),
            mode: LaunchMode.externalApplication,
          ),
          icon: const Icon(Icons.privacy_tip_outlined),
          label: const Text('Maxfiylik va hisobni o‘chirish'),
        ),
        Text(
          c.accountActive
              ? '${c.providerLabel} akkauntga bog‘langan'
              : 'Mehmon ma’lumotlari saqlanadi',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        if (c.avatar != null)
          CircleAvatar(
            radius: 32,
            backgroundImage: NetworkImage(c.avatar!),
            onBackgroundImageError: (_, _) {},
          ),
        if (c.nickname != null)
          Text('@${c.nickname}', style: Theme.of(context).textTheme.titleLarge),
        Text(c.message),
        const SizedBox(height: 16),
        if (!c.configured) Text(c.setupMessage),
        if (kIsWeb && !c.signedIn && AccountController.clientId.isNotEmpty)
          GoogleWebLoginButton(
            key: ValueKey(c.loginCancellationCount),
            clientId: AccountController.clientId,
            onCredential: (credential) => action(() async {
              final cancellationCount = c.loginCancellationCount;
              await c.loginGoogleCredential(credential);
              if (!context.mounted ||
                  cancellationCount != c.loginCancellationCount) {
                return;
              }
              if (c.signedIn && Navigator.of(context).canPop()) {
                Navigator.of(context).pop();
              }
            }),
          ),
        if (!c.signedIn && c.canLoginPrimary)
          FilledButton.icon(
            onPressed: working || c.busy ? null : () => action(c.login),
            icon: const Icon(Icons.login),
            label: Text(c.loginLabel),
          ),
        if (!c.signedIn && c.canLoginApple)
          FilledButton.icon(
            onPressed: working || c.busy ? null : () => action(c.loginApple),
            icon: const Icon(Icons.apple),
            label: const Text('Apple bilan kirish'),
          ),
        if (c.loginInProgress) ...[
          const LinearProgressIndicator(),
          TextButton(
            onPressed: () {
              _actionGeneration++;
              c.cancelLogin();
              setState(() => working = false);
            },
            child: const Text('Kirishni bekor qilish'),
          ),
        ],
        if (c.signedIn) ...[
          OutlinedButton.icon(
            onPressed: working || c.busy
                ? null
                : () => action(() async {
                    if (await confirm(
                      'Boshqa qurilmalardagi barcha sessiyalarni bekor qilasizmi?',
                    )) {
                      await c.revokeOtherSessions();
                    }
                  }),
            icon: const Icon(Icons.devices),
            label: const Text('Boshqa qurilmalardan chiqish'),
          ),
          if (c.canLinkApple || c.isAppleLinked)
            ListTile(
              leading: const Icon(Icons.apple),
              title: const Text('Apple hisobi'),
              subtitle: Text(c.isAppleLinked ? 'Bog‘langan' : 'Bog‘lanmagan'),
              trailing: c.isAppleLinked
                  ? OutlinedButton(
                      onPressed: working || c.busy || c.identities.length <= 1
                          ? null
                          : () => action(() async {
                              if (await confirm('Apple hisobini uzasizmi?')) {
                                await c.unlinkIdentity('apple');
                              }
                            }),
                      child: const Text('Uzish'),
                    )
                  : FilledButton(
                      onPressed: working || c.busy
                          ? null
                          : () => action(c.linkAppleInteractive),
                      child: const Text('Bog‘lash'),
                    ),
            ),
          if (c.bound)
            SwitchListTile(
              title: const Text('Barcha modul natijalarini sinxronlash'),
              subtitle: const Text(
                'Notiqlik, esse qoralamalari va Journey shaxsiy akkauntga saqlanadi. Ovoz fayllari qurilmada qoladi.',
              ),
              value: c.active.moduleSyncConsent,
              onChanged: working || c.busy || c.active.moduleSyncConsent
                  ? null
                  : (_) => action(() async {
                      if (await confirm(
                        'Esse qoralamalari va barcha modul natijalarini shaxsiy akkauntingizga saqlaysizmi? Ovoz fayllari yuborilmaydi.',
                      )) {
                        await c.enableModuleSync();
                      }
                    }),
            ),
          if (!ProductScope.limitedOf(context) && (c.isAdmin || c.isEditor))
            Card(
              margin: const EdgeInsets.symmetric(vertical: 8),
              color: const Color(0xffE8F0FE),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: ListTile(
                leading: const Icon(
                  Icons.admin_panel_settings,
                  color: Palette.blue,
                ),
                title: const Text(
                  'Boshqaruv paneli',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Palette.ink,
                  ),
                ),
                subtitle: Text(
                  c.isSuperAdmin
                      ? 'Boshqaruvchi (Superadmin)'
                      : c.isAdmin
                      ? 'Administrator'
                      : 'Muharrir (Editor)',
                  style: const TextStyle(fontSize: 13, color: Palette.muted),
                ),
                trailing: const Icon(
                  Icons.arrow_forward_ios,
                  size: 16,
                  color: Palette.blue,
                ),
                onTap: () => openPage(context, AdminPage(controller: c)),
              ),
            ),
          TextField(
            controller: nick,
            maxLength: 24,
            decoration: const InputDecoration(
              labelText: 'Ochiq nik',
              helperText: '4–24 ta lotin harfi, raqam yoki _',
            ),
          ),
          FilledButton(
            onPressed: working || c.busy
                ? null
                : () => action(() => c.setNickname(nick.text.trim())),
            child: const Text('Nikni saqlash'),
          ),
          const Text('Email va telefon ommaviy profilga chiqarilmaydi.'),
          const SizedBox(height: 16),

          // Bog‘langan hisoblar bo‘limi
          Text(
            'Bog‘langan hisoblar',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 4),
          const Text(
            'Faqat shu ilovada qo‘llab-quvvatlanadigan hisob bog‘lash amallari ko‘rsatiladi. Bog‘langan hisoblar bitta profilga kirish uchun xizmat qiladi.',
            style: TextStyle(fontSize: 13, color: Palette.muted),
          ),
          const SizedBox(height: 10),
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: ListTile(
              leading: const Icon(
                Icons.account_circle_outlined,
                size: 36,
                color: Colors.red,
              ),
              title: const Text(
                'Google hisobi',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                c.isGoogleLinked
                    ? 'Bog‘langan'
                    : c.canLinkGoogle
                    ? 'Bog‘lanmagan'
                    : 'Bu ilovada bog‘lash mavjud emas',
                style: TextStyle(
                  color: c.isGoogleLinked ? Colors.green : Palette.muted,
                  fontWeight: c.isGoogleLinked
                      ? FontWeight.bold
                      : FontWeight.normal,
                ),
              ),
              trailing: c.isGoogleLinked
                  ? OutlinedButton(
                      onPressed: working || c.busy || c.identities.length <= 1
                          ? null
                          : () => action(() async {
                              if (await confirm(
                                'Google hisobini profilingizdan uzmoqchimisiz?',
                              )) {
                                await c.unlinkIdentity('google');
                              }
                            }),
                      child: const Text('Uzish'),
                    )
                  : c.canLinkGoogle
                  ? FilledButton.tonal(
                      onPressed: working || c.busy
                          ? null
                          : () => action(() async {
                              try {
                                if (kIsWeb) {
                                  openPage(
                                    context,
                                    LinkRequestPage(
                                      controller: c,
                                      provider: 'google',
                                    ),
                                  );
                                } else {
                                  await c.linkGoogleInteractive();
                                }
                              } on UnsupportedError {
                                if (context.mounted) {
                                  notice(
                                    context,
                                    'Google hisobini qo‘llab-quvvatlanadigan mobil ilovada bog‘lang. Token kiritish talab qilinmaydi.',
                                  );
                                }
                              }
                            }),
                      child: const Text('Bog‘lash'),
                    )
                  : null,
            ),
          ),
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: ListTile(
              leading: const Icon(
                Icons.send_rounded,
                size: 32,
                color: Colors.blue,
              ),
              title: const Text(
                'Telegram hisobi',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                c.isTelegramLinked
                    ? 'Bog‘langan'
                    : c.canLinkTelegram
                    ? 'Bog‘lanmagan'
                    : 'Bu ilovada bog‘lash mavjud emas',
                style: TextStyle(
                  color: c.isTelegramLinked ? Colors.green : Palette.muted,
                  fontWeight: c.isTelegramLinked
                      ? FontWeight.bold
                      : FontWeight.normal,
                ),
              ),
              trailing: c.isTelegramLinked
                  ? OutlinedButton(
                      onPressed: working || c.busy || c.identities.length <= 1
                          ? null
                          : () => action(() async {
                              if (await confirm(
                                'Telegram hisobini profilingizdan uzmoqchimisiz?',
                              )) {
                                await c.unlinkIdentity('telegram');
                              }
                            }),
                      child: const Text('Uzish'),
                    )
                  : c.canLinkTelegram
                  ? FilledButton.tonal(
                      onPressed: working || c.busy
                          ? null
                          : () => action(() async {
                              try {
                                if (!kIsWeb) {
                                  openPage(
                                    context,
                                    LinkRequestPage(
                                      controller: c,
                                      provider: 'telegram',
                                    ),
                                  );
                                } else {
                                  await c.linkTelegramCurrent();
                                }
                              } catch (_) {
                                if (context.mounted) {
                                  notice(
                                    context,
                                    'Telegram hisobini bot ichidagi Mini App orqali bog‘lang. Maxfiy kirish ma’lumotini nusxalamang.',
                                  );
                                }
                              }
                            }),
                      child: const Text('Bog‘lash'),
                    )
                  : null,
            ),
          ),
          if (c.identities.length <= 1)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 4),
              child: Text(
                'Eslatma: Oxirgi kirish usulini uzib bo‘lmaydi. Profilga kirish imkoniyatini yo‘qotmaslik uchun kamida bitta hisob bog‘langan bo‘lishi shart.',
                style: TextStyle(fontSize: 12, color: Palette.muted),
              ),
            ),

          const SizedBox(height: 16),
          if (!c.bound || c.conflict) ...[
            const Text(
              'Lokal va server nusxalari avtomatik birlashtirilmaydi. Almashtirishdan oldin ikkala nusxa telefonda saqlanadi.',
            ),
            OutlinedButton(
              onPressed: working || c.busy
                  ? null
                  : () => action(() async {
                      if (await confirm(
                        'Hozirgi lokal CV, esse qoralamalari va barcha modul natijalarini shu akkauntga yuborasizmi? Ovoz fayllari yuborilmaydi. Serverdagi nusxa mavjud bo‘lsa, alohida tasdiq so‘raladi.',
                      )) {
                        try {
                          await c.bindLocal(replaceRemote: false);
                        } on AccountConflict {
                          if (mounted &&
                              await confirm(
                                'Serverda avvalgi ma’lumotlar bor. Ularning zaxirasini saqlab, lokal nusxa bilan almashtirasizmi?',
                              )) {
                            await c.bindLocal(replaceRemote: true);
                          }
                        }
                      }
                    }),
              child: const Text('Lokal ma’lumotlarni akkauntga bog‘lash'),
            ),
          ],
          OutlinedButton(
            onPressed: working || c.busy
                ? null
                : () => action(() async {
                    if (await confirm(
                      'Serverdagi nusxani ushbu akkaunt uchun ochasizmi? Hozirgi nusxa zaxirada, mehmon ma’lumotlari o‘z joyida qoladi.',
                    )) {
                      await c.restoreRemote();
                    }
                  }),
            child: const Text('Serverdagi nusxani tiklash'),
          ),
          if (c.bound)
            FilledButton.icon(
              onPressed: working || c.busy ? null : () => action(c.sync),
              icon: const Icon(Icons.sync),
              label: const Text('Hozir sinxronlash'),
            ),
          OutlinedButton(
            onPressed: working || c.busy
                ? null
                : () => action(() async {
                    try {
                      await DevicePracticeReminders().cancel();
                    } catch (_) {
                      if (context.mounted) {
                        notice(
                          context,
                          'Eslatmalarni o‘chirish yakunlanmadi. Akkauntdan chiqish davom etadi.',
                        );
                      }
                    }
                    await c.logout();
                  }),
            child: const Text('Akkauntdan chiqish'),
          ),
          TextButton(
            onPressed: working || c.busy
                ? null
                : () => action(() async {
                    if (await confirm(
                      'Serverdagi hisob va sessiyalar, shu hisobning lokal CV, qoralama, audio, progress va zaxira nusxalari o‘chiriladi. Mehmon ma’lumotlari va tashqariga eksport qilingan fayllar qoladi. Davom etasizmi?',
                    )) {
                      await c.logout(deleteAccount: true);
                      await DevicePracticeReminders().cancel();
                    }
                  }),
            child: const Text('Server akkauntini o‘chirish'),
          ),
        ],
        const SizedBox(height: 12),
        const Text(
          'Birinchi akkaunt kirishi internet talab qiladi. CV, darslar va oflayn xizmatlar server o‘chiq bo‘lsa ham telefonda ishlaydi.',
        ),
      ],
    ),
  );
}
