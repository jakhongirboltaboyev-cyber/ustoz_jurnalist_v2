import '../notiqlik/session.dart';
import '../notiqlik/reminders.dart';

import 'package:flutter/material.dart';

import '../../ui/design.dart';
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
          'Serverda boshqa nusxa yoki band nik mavjud. Tanlovni tekshiring.',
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
