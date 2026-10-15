import 'package:flutter/material.dart';

import '../data/catalog.dart';
import '../ui/design.dart';
import 'tools.dart';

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
  Widget build(BuildContext context) => PageFrame(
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
  const CommunityPage({super.key});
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
        onTap: () => openPage(context, const DiscussionPage()),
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
  const DiscussionPage({super.key});
  @override
  State<DiscussionPage> createState() => _DiscussionPageState();
}

class _DiscussionPageState extends State<DiscussionPage> {
  final controller = TextEditingController();
  final List<String> replies = [];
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
            replies.add(controller.text.trim());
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
          ('Portfolio', Icons.folder_outlined, PortfolioPage(state: state)),
          ('Reyting', Icons.bar_chart_rounded, const RatingPage()),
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
        const Section('Mening natijam'),
        Text('${state.completed.length} ta demo dars yakunlangan'),
        const SizedBox(height: 12),
        const Text(
          'Haqiqiy akkaunt ulanmagan. Ma’lumotlar ilova qayta ochilganda tiklanmaydi.',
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
      const Text('Quyidagi ishlar va ko‘rishlar soni namunaviy.'),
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
  Widget build(BuildContext context) => PageFrame(
    title: 'Reyting',
    children: [
      Center(
        child: SizedBox(
          width: 150,
          height: 150,
          child: Stack(
            alignment: Alignment.center,
            children: [
              const SizedBox.expand(
                child: CircularProgressIndicator(
                  value: .87,
                  strokeWidth: 12,
                  color: Palette.green,
                  backgroundColor: Color(0xffE4EAF0),
                ),
              ),
              Text('87 / 100', style: Theme.of(context).textTheme.titleLarge),
            ],
          ),
        ),
      ),
      const Section('Namunaviy reyting tafsiloti'),
      for (final item in [
        ('Portfolio', 65, 75),
        ('Ilovani ulashish', 10, 10),
        ('Chet tili', 5, 5),
        ('Oliy ma’lumot', 5, 5),
        ('Ilmiy daraja', 2, 5),
      ])
        Padding(
          padding: const EdgeInsets.only(bottom: 20),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(child: Text(item.$1)),
                  Text('${item.$2} / ${item.$3}'),
                ],
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: item.$2 / item.$3,
                color: Palette.green,
              ),
            ],
          ),
        ),
      const Text(
        'Bu ballar sizning haqiqiy natijangiz emas; reyting ko‘rinishining namunasi.',
      ),
    ],
  );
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
