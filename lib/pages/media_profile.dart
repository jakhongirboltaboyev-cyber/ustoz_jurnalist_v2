import '../features/notiqlik/session.dart';
import '../features/accounts/page.dart';
import '../features/accounts/service.dart';
import '../core/activity_boundary.dart';

import 'package:flutter/material.dart';

import '../data/catalog.dart';
import '../ui/design.dart';
import 'tools.dart';
import '../features/lego.dart';
import '../features/learning.dart';
import '../features/ranking.dart';

const materialTitles = [
  'Manbani tekshirish: 5 muhim savol',
  'Reportaj tayyorlash uchun qo‘llanma',
  'Media etikasi va mas’uliyat',
];

class MediaPage extends StatelessWidget {
  final DemoState state;
  const MediaPage({super.key, required this.state});
  @override
  Widget build(BuildContext context) => Content(
    children: [
      Text('Media markazi', style: Theme.of(context).textTheme.headlineMedium),
      const Text('Muhim materiallar va amaliy qo‘llanmalar.'),
      const SizedBox(height: 24),
      for (final title in materialTitles)
        EditorialCard(
          title: title,
          subtitle: 'Tahririyat tanlovi • 5 daqiqa o‘qish',
          icon: Icons.newspaper_rounded,
          onTap: () =>
              openPage(context, MaterialPage(title: title, state: state)),
        ),
    ],
  );
}

class MaterialPage extends StatelessWidget {
  final String title;
  final DemoState state;
  const MaterialPage({super.key, required this.title, required this.state});
  @override
  Widget build(BuildContext context) => CoreActivity(
    state: state,
    contentId:
        const {
          'Manbani tekshirish: 5 muhim savol': 'media-source',
          'Reportaj tayyorlash uchun qo‘llanma': 'media-report',
          'Media etikasi va mas’uliyat': 'media-ethics',
        }[title] ??
        'unknown',
    child: _buildContent(context),
  );
  Widget _buildContent(BuildContext context) => PageFrame(
    title: 'Media material',
    children: [
      Text(title, style: Theme.of(context).textTheme.headlineMedium),
      const Section('Ishonchli jurnalistika manbadan boshlanadi'),
      const Text(
        'Bu namunaviy material. Axborotni chop etishdan oldin muallifni, sanani, birlamchi manbani va dalillarni tekshiring. Bir nechta mustaqil manbani solishtiring. Fakt va fikrni ajrating.',
      ),
      const SizedBox(height: 24),
      ListenableBuilder(
        listenable: state,
        builder: (context, _) => PrimaryButton(
          state.saved.contains(title)
              ? 'Saqlanganlardan olib tashlash'
              : 'Materialni saqlash',
          onPressed: () => state.toggleSave(title),
        ),
      ),
    ],
  );
}

class CommunityPage extends StatelessWidget {
  final DemoState state;
  const CommunityPage({super.key, required this.state});
  @override
  Widget build(BuildContext context) => Content(
    children: [
      Text('Hamjamiyat', style: Theme.of(context).textTheme.headlineMedium),
      const Text('Birgalikda o‘rganamiz va tajriba almashamiz.'),
      const SizedBox(height: 24),
      EditorialCard(
        title: 'Haftaning muhokamasi',
        subtitle: 'Jurnalistning manba oldidagi mas’uliyati qanday?',
        label: 'Demo muhokama',
        icon: Icons.forum_outlined,
        color: Palette.red,
        onTap: () => openPage(context, DiscussionPage(state: state)),
      ),
      EditorialCard(
        title: 'Media ustaxonasi',
        subtitle: 'Shanba • namunaviy tadbir',
        label: 'Onlayn uchrashuv',
        icon: Icons.groups_outlined,
        color: Palette.green,
        onTap: () =>
            notice(context, 'Demo: tadbirga ro‘yxatdan o‘tish ulanmagan.'),
      ),
    ],
  );
}

class DiscussionPage extends StatefulWidget {
  final DemoState state;
  const DiscussionPage({super.key, required this.state});
  @override
  State<DiscussionPage> createState() => _DiscussionPageState();
}

class _DiscussionPageState extends State<DiscussionPage> {
  final controller = TextEditingController();
  List<String> get replies => widget.state.discussionReplies;
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PageFrame(
    title: 'Muhokama',
    children: [
      const Section('Manba oldidagi mas’uliyat'),
      const Text(
        'Aziza • Demo\nManbaning so‘zlarini kontekstdan uzmaslik muhim.',
      ),
      const SizedBox(height: 20),
      for (final reply in replies)
        Card(
          child: ListTile(
            title: Text(reply),
            subtitle: const Text('Siz • mahalliy demo javob'),
          ),
        ),
      TextField(
        controller: controller,
        maxLength: 500,
        decoration: const InputDecoration(labelText: 'Fikringiz'),
      ),
      PrimaryButton(
        'Demo javob qo‘shish',
        onPressed: () {
          if (controller.text.trim().isEmpty) {
            notice(context, 'Fikringizni yozing.');
            return;
          }
          setState(() {
            widget.state.addDiscussionReply(controller.text);
            controller.clear();
          });
        },
      ),
    ],
  );
}

class ProfilePage extends StatelessWidget {
  final DemoState state;
  const ProfilePage({super.key, required this.state});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: state,
    builder: (context, _) => Content(
      children: [
        Text('Profil', style: Theme.of(context).textTheme.headlineMedium),
        if (AccountScope.of(context) case final accounts?)
          TextButton.icon(
            onPressed: () =>
                openPage(context, AccountPage(controller: accounts)),
            icon: const Icon(Icons.manage_accounts_outlined),
            label: Text(
              accounts.signedIn
                  ? 'Mening ${accounts.providerLabel} akkauntim'
                  : accounts.loginLabel,
            ),
          ),
        const SizedBox(height: 24),
        Row(
          children: [
            CircleAvatar(
              radius: 34,
              backgroundColor: const Color(0xffE4ECFA),
              child: Text(
                state.name.characters.first,
                style: const TextStyle(fontSize: 28, color: Palette.blue),
              ),
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    state.name,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  Text('${state.profession} • ${state.city}'),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        TextButton.icon(
          onPressed: () => openPage(context, EditProfilePage(state: state)),
          icon: const Icon(Icons.edit_outlined),
          label: const Text('Profilni tahrirlash'),
        ),
        for (final item in [
          (
            'Notiqlik — mening yo‘lim',
            Icons.record_voice_over,
            NotiqlikHost(state: state, entry: NotiqlikEntry.profile),
          ),
          ('Portfolio', Icons.folder_outlined, PortfolioPage(state: state)),
          ('Reyting', Icons.bar_chart_rounded, RankingBoard(state: state)),
          ('Mening CV’im', Icons.description_outlined, CvPage(state: state)),
          (
            'Saqlangan materiallar',
            Icons.bookmark_outline,
            SavedPage(state: state),
          ),
        ])
          Card(
            child: ListTile(
              title: Text(item.$1),
              leading: Icon(item.$2, color: Palette.blue),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => openPage(context, item.$3),
            ),
          ),
        PersonalLego(state: state),
        TextButton(
          onPressed: () => openPage(context, ProgressPage(state: state)),
          child: const Text('Rivojlanish tarixi'),
        ),
        const Section('Mening natijam'),
        Text('${state.completed.length} ta demo dars yakunlangan'),
        const SizedBox(height: 12),
        const Text(
          'Akkaunt va sinxronlash holatini akkaunt bo‘limida ko‘ring. Lokal ma’lumotlar telefonda saqlanadi.',
        ),
      ],
    ),
  );
}

class EditProfilePage extends StatefulWidget {
  final DemoState state;
  const EditProfilePage({super.key, required this.state});
  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final form = GlobalKey<FormState>();
  late final name = TextEditingController(text: widget.state.name);
  late final role = TextEditingController(text: widget.state.profession);
  late final city = TextEditingController(text: widget.state.city);
  @override
  void dispose() {
    name.dispose();
    role.dispose();
    city.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PageFrame(
    title: 'Profilni tahrirlash',
    children: [
      Form(
        key: form,
        child: Column(
          children: [
            for (final item in [
              ('Ism va familiya', name),
              ('Kasb', role),
              ('Shahar', city),
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: 18),
                child: TextFormField(
                  controller: item.$2,
                  maxLength: 80,
                  decoration: InputDecoration(labelText: item.$1),
                  validator: (v) => v == null || v.trim().isEmpty
                      ? 'Maydonni to‘ldiring'
                      : null,
                ),
              ),
          ],
        ),
      ),
      PrimaryButton(
        'Saqlash',
        onPressed: () {
          if (form.currentState!.validate()) {
            widget.state.updateProfile(
              name.text.trim(),
              role.text.trim(),
              city.text.trim(),
            );
            Navigator.pop(context);
          }
        },
      ),
    ],
  );
}

class PortfolioPage extends StatelessWidget {
  final DemoState state;
  const PortfolioPage({super.key, required this.state});
  @override
  Widget build(BuildContext context) => PageFrame(
    title: 'Portfolio',
    children: [
      Text('Ijodiy ishlar', style: Theme.of(context).textTheme.headlineMedium),
      if (state.cv.portfolio.isNotEmpty) ...[
        const Section('Mening portfoliom'),
        SelectableText(state.cv.portfolio),
        const Text('Foydalanuvchi kiritgan • server tasdiqlamagan'),
      ],
      const Text('Quyidagi kartalar namunaviy materiallar.'),
      const SizedBox(height: 20),
      for (final item in [
        ('Telegram', 'Shahar transporti: yangi yo‘nalishlar'),
        ('YouTube', 'Bir kunlik reportyor hayoti'),
        ('Sayt', 'Mahalladagi o‘zgarishlar'),
      ])
        EditorialCard(
          title: item.$2,
          subtitle: '${item.$1} • Demo material',
          icon: Icons.article_outlined,
          onTap: () =>
              openPage(context, MaterialPage(title: item.$2, state: state)),
        ),
    ],
  );
}

class RatingPage extends StatelessWidget {
  const RatingPage({super.key});
  @override
  Widget build(BuildContext context) => RankingBoard(state: DemoState());
}

class SavedPage extends StatelessWidget {
  final DemoState state;
  const SavedPage({super.key, required this.state});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: state,
    builder: (context, _) => PageFrame(
      title: 'Saqlangan materiallar',
      children: [
        if (state.saved.isEmpty) ...[
          const Icon(Icons.bookmark_border, size: 64, color: Palette.muted),
          const Section('Hozircha material yo‘q'),
          const Text(
            'Media bo‘limida materialni ochib, saqlash tugmasini bosing.',
          ),
        ],
        for (final title in state.saved)
          ListTile(
            title: Text(title),
            trailing: const Icon(Icons.chevron_right),
            onTap: () =>
                openPage(context, MaterialPage(title: title, state: state)),
          ),
      ],
    ),
  );
}
