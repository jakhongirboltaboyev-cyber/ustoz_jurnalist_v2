import 'package:flutter/material.dart';

import '../data/catalog.dart';
import '../domain/ecosystem.dart';
import '../ui/design.dart';

class PublicAccountPage extends StatelessWidget {
  final PublicProfile profile;
  const PublicAccountPage({super.key, required this.profile});
  @override
  Widget build(BuildContext context) => PageFrame(
    title: 'Ochiq akkaunt',
    children: [
      Text(
        '@${profile.nickname}',
        style: Theme.of(context).textTheme.headlineMedium,
      ),
      const SizedBox(height: 20),
      Text(
        'O‘rni: ${profile.rank == 0 ? 'Hisoblanmagan' : '#${profile.rank}'}',
      ),
      Text(
        'Ball: ${profile.rank == 0 ? 'Hisoblanmagan' : '${profile.score} / 100'}',
      ),
      Text('Ichki daraja: ${profile.level}'),
      const SizedBox(height: 16),
      Text(
        profile.serverVerified
            ? 'Server tasdiqlagan natija'
            : 'Lokal demo / namunaviy profil. Server tasdig‘i yo‘q.',
      ),
      const Text('Daraja rasmiy jurnalistlik maqomi emas.'),
    ],
  );
}

class RankingBoard extends StatelessWidget {
  final DemoState state;
  const RankingBoard({super.key, required this.state});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: state,
    builder: (context, _) => PageFrame(
      title: 'CV reyting',
      children: [
        const Section('100 ballik tizim'),
        const Text(
          'Yakuniy ball taqsimoti tasdiqlanmagan. Haqiqiy reyting hisoblash va ommaviy server natijalari o‘chirilgan.',
        ),
        Text(
          '${state.ratingEvents.length} ta potensial hodisa saqlangan; ball berilmagan.',
        ),
        const Section('Ommaviy ko‘rinish'),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Lokal ochiq profilni ko‘rsatish'),
          subtitle: const Text(
            'Internetga yuborilmaydi. Server ishga tushganda alohida rozilik talab etiladi.',
          ),
          value: state.preferences.publicRanking,
          onChanged: state.visibility,
        ),
        Text('Nik: @${state.preferences.nickname}'),
        TextButton(
          onPressed: () => showDialog<void>(
            context: context,
            builder: (context) => NicknameDialog(state: state),
          ),
          child: const Text('Nikni o‘zgartirish'),
        ),
        if (state.ownPublicProfile case final p?)
          TextButton(
            onPressed: () => openPage(context, PublicAccountPage(profile: p)),
            child: const Text('Ochiq profilimni ko‘rish'),
          ),
        const Section('TOP-5 • faqat namunaviy'),
        for (final p in demoRanking)
          ListTile(
            title: Text('@${p.nickname}'),
            subtitle: Text(p.level),
            leading: Text('#${p.rank}'),
            trailing: Text('${p.score} / 100'),
            onTap: () => openPage(context, PublicAccountPage(profile: p)),
          ),
        const Section('Hisoblash hodisalari'),
        if (state.ratingEvents.isEmpty) const Text('Hali hodisa yo‘q.'),
        for (final e in state.ratingEvents.reversed)
          ListTile(
            title: Text(e.kind),
            subtitle: Text(
              '${e.sourceId}\nBall: berilmagan • tasdiq kutilmoqda',
            ),
          ),
      ],
    ),
  );
}

class NicknameDialog extends StatefulWidget {
  final DemoState state;
  const NicknameDialog({super.key, required this.state});
  @override
  State<NicknameDialog> createState() => _NicknameDialogState();
}

class _NicknameDialogState extends State<NicknameDialog> {
  late final c = TextEditingController(text: widget.state.preferences.nickname);
  String? error;
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Lokal nik'),
    content: TextField(
      controller: c,
      maxLength: 24,
      decoration: InputDecoration(
        labelText: '3–24: a-z, 0-9, _',
        errorText: error,
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Bekor qilish'),
      ),
      TextButton(
        onPressed: () {
          if (widget.state.setNickname(c.text)) {
            Navigator.pop(context);
          } else {
            setState(() => error = 'Nik band yoki formati noto‘g‘ri.');
          }
        },
        child: const Text('Saqlash'),
      ),
    ],
  );
}
