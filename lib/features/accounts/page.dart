import '../notiqlik/session.dart';
import '../notiqlik/reminders.dart';

import 'package:flutter/material.dart';

import '../../ui/design.dart';
import '../admin/admin_page.dart';
import 'service.dart';

class AccountPage extends StatefulWidget {
  final AccountController controller;
  const AccountPage({super.key, required this.controller});
  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  final nick = TextEditingController();
  bool working = false;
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
        notice(
          context,
          e.message ?? 'Amalni bajarib bo‘lmadi.',
        );
      }
    } catch (_) {
      if (mounted) {
        notice(
          context,
          'Bajarilmadi. Internet va serverni tekshiring. Lokal ma’lumotlar saqlandi.',
        );
      }
    }
    if (mounted) setState(() => working = false);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: c,
    builder: (context, _) => PageFrame(
      title: 'Mening akkauntim',
      showDemo: false,
      children: [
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
        if (!c.signedIn)
          FilledButton.icon(
            onPressed: working || c.busy ? null : () => action(c.login),
            icon: const Icon(Icons.login),
            label: Text(c.loginLabel),
          ),
        if (c.signedIn) ...[
          if (c.isAdmin || c.isEditor)
            Card(
              margin: const EdgeInsets.symmetric(vertical: 8),
              color: const Color(0xffE8F0FE),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: ListTile(
                leading: const Icon(Icons.admin_panel_settings, color: Palette.blue),
                title: const Text('Boshqaruv paneli', style: TextStyle(fontWeight: FontWeight.bold, color: Palette.ink)),
                subtitle: Text(
                  c.isSuperAdmin
                      ? 'Boshqaruvchi (Superadmin)'
                      : c.isAdmin
                          ? 'Administrator'
                          : 'Muharrir (Editor)',
                  style: const TextStyle(fontSize: 13, color: Palette.muted),
                ),
                trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Palette.blue),
                onTap: () => openPage(context, AdminPage(controller: c)),
              ),
            ),
          TextField(
            controller: nick,
            maxLength: 24,
            decoration: const InputDecoration(
              labelText: 'Ochiq nik',
              helperText: '3–24 ta lotin harfi, raqam yoki _',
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
          Text('Bog‘langan hisoblar', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 4),
          const Text(
            'Google va Telegram hisoblaringizni bitta profilga bog‘lang. Istalgan qurilmadan o‘z akkauntingizga kirishingiz mumkin.',
            style: TextStyle(fontSize: 13, color: Palette.muted),
          ),
          const SizedBox(height: 10),
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: ListTile(
              leading: const Icon(Icons.account_circle_outlined, size: 36, color: Colors.red),
              title: const Text('Google hisobi', style: TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(
                c.isGoogleLinked ? 'Bog‘langan' : 'Bog‘lanmagan',
                style: TextStyle(
                  color: c.isGoogleLinked ? Colors.green : Palette.muted,
                  fontWeight: c.isGoogleLinked ? FontWeight.bold : FontWeight.normal,
                ),
              ),
              trailing: c.isGoogleLinked
                  ? OutlinedButton(
                      onPressed: working || c.busy || c.identities.length <= 1
                          ? null
                          : () => action(() async {
                                if (await confirm('Google hisobini profilingizdan uzmoqchimisiz?')) {
                                  await c.unlinkIdentity('google');
                                }
                              }),
                      child: const Text('Uzish'),
                    )
                  : FilledButton.tonal(
                      onPressed: working || c.busy
                          ? null
                          : () => action(() async {
                                try {
                                  await c.linkGoogleInteractive();
                                } on UnsupportedError {
                                  if (context.mounted) {
                                    final tokenController = TextEditingController();
                                    final token = await showDialog<String>(
                                      context: context,
                                      builder: (ctx) => AlertDialog(
                                        title: const Text('Google ID Token orqali bog‘lash'),
                                        content: TextField(
                                          controller: tokenController,
                                          decoration: const InputDecoration(
                                            labelText: 'Google id_token',
                                            hintText: 'Tokenni kiriting',
                                          ),
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () => Navigator.pop(ctx),
                                            child: const Text('Bekor qilish'),
                                          ),
                                          FilledButton(
                                            onPressed: () => Navigator.pop(ctx, tokenController.text.trim()),
                                            child: const Text('Bog‘lash'),
                                          ),
                                        ],
                                      ),
                                    );
                                    if (token != null && token.isNotEmpty) {
                                      await c.linkGoogle(token);
                                    }
                                  }
                                }
                              }),
                      child: const Text('Bog‘lash'),
                    ),
            ),
          ),
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: ListTile(
              leading: const Icon(Icons.send_rounded, size: 32, color: Colors.blue),
              title: const Text('Telegram hisobi', style: TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(
                c.isTelegramLinked ? 'Bog‘langan' : 'Bog‘lanmagan',
                style: TextStyle(
                  color: c.isTelegramLinked ? Colors.green : Palette.muted,
                  fontWeight: c.isTelegramLinked ? FontWeight.bold : FontWeight.normal,
                ),
              ),
              trailing: c.isTelegramLinked
                  ? OutlinedButton(
                      onPressed: working || c.busy || c.identities.length <= 1
                          ? null
                          : () => action(() async {
                                if (await confirm('Telegram hisobini profilingizdan uzmoqchimisiz?')) {
                                  await c.unlinkIdentity('telegram');
                                }
                              }),
                      child: const Text('Uzish'),
                    )
                  : FilledButton.tonal(
                      onPressed: working || c.busy
                          ? null
                          : () => action(() async {
                                try {
                                  await c.linkTelegramCurrent();
                                } catch (_) {
                                  if (context.mounted) {
                                    final initDataCtrl = TextEditingController();
                                    final initData = await showDialog<String>(
                                      context: context,
                                      builder: (ctx) => AlertDialog(
                                        title: const Text('Telegram hisobini bog‘lash'),
                                        content: TextField(
                                          controller: initDataCtrl,
                                          decoration: const InputDecoration(
                                            labelText: 'Telegram init_data',
                                            helperText: '@ustozjurnalistbot orqali olingan ma’lumot',
                                          ),
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () => Navigator.pop(ctx),
                                            child: const Text('Bekor qilish'),
                                          ),
                                          FilledButton(
                                            onPressed: () => Navigator.pop(ctx, initDataCtrl.text.trim()),
                                            child: const Text('Bog‘lash'),
                                          ),
                                        ],
                                      ),
                                    );
                                    if (initData != null && initData.isNotEmpty) {
                                      await c.linkTelegram(initData);
                                    }
                                  }
                                }
                              }),
                      child: const Text('Bog‘lash'),
                    ),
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
                        'Hozirgi lokal CV va natijalarni shu akkauntga yuborasizmi? Serverdagi nusxa mavjud bo‘lsa, alohida tasdiq so‘raladi.',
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
                      'Serverdagi akkaunt va sessiyalar, ushbu akkauntning lokal Notiqlik audiolari, progressi va eslatmalari o‘chiriladi. Boshqa lokal zaxiralar va tashqariga eksport qilingan fayllar qoladi. Davom etasizmi?',
                    )) {
                      final accountKey =
                          'account:${AccountController.base}:${c.uid}';
                      await c.logout(deleteAccount: true);
                      await clearNotiqlikForAccount(accountKey);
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
