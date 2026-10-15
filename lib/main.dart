import 'package:flutter/material.dart';

import 'data/catalog.dart';
import 'pages/courses.dart';
import 'pages/media_profile.dart';
import 'pages/tools.dart';
import 'ui/design.dart';

void main() => runApp(const UstozApp());

class UstozApp extends StatelessWidget {
  const UstozApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Ustoz jurnalist',
    debugShowCheckedModeBanner: false,
    theme: appTheme(),
    home: const AppShell(),
  );
}

class AppShell extends StatefulWidget {
  const AppShell({super.key});
  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  final state = DemoState();
  int index = 0;
  @override
  void dispose() {
    state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: IndexedStack(
        index: index,
        children: [
          HomePage(
            state: state,
            onCourses: () => setState(() => index = 1),
            onMedia: () => setState(() => index = 2),
          ),
          CoursesPage(state: state),
          MediaPage(state: state),
          const CommunityPage(),
          ProfilePage(state: state),
        ],
      ),
    ),
    bottomNavigationBar: NavigationBar(
      selectedIndex: index,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      onDestinationSelected: (value) => setState(() => index = value),
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home, color: Palette.red),
          label: 'Bosh sahifa',
        ),
        NavigationDestination(
          icon: Icon(Icons.menu_book_outlined),
          label: 'Kurslar',
        ),
        NavigationDestination(
          icon: Icon(Icons.newspaper_outlined),
          label: 'Media',
        ),
        NavigationDestination(
          icon: Icon(Icons.forum_outlined),
          label: 'Hamjamiyat',
        ),
        NavigationDestination(
          icon: Icon(Icons.person_outline),
          label: 'Profil',
        ),
      ],
    ),
  );
}

class HomePage extends StatelessWidget {
  final DemoState state;
  final VoidCallback onCourses, onMedia;
  const HomePage({
    super.key,
    required this.state,
    required this.onCourses,
    required this.onMedia,
  });
  @override
  Widget build(BuildContext context) => Content(
    children: [
      Row(
        children: [
          const Expanded(child: Brand()),
          IconButton(
            tooltip: 'Profilni ochish',
            onPressed: () => openPage(
              context,
              Scaffold(
                appBar: AppBar(title: const Text('Profil')),
                body: ProfilePage(state: state),
              ),
            ),
            icon: const Icon(
              Icons.account_circle_outlined,
              color: Palette.blue,
              size: 34,
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      const Text('Bilim. Amaliyot. Katta imkoniyatlar.'),
      const SizedBox(height: 30),
      ListenableBuilder(
        listenable: state,
        builder: (context, _) => Text(
          'Assalomu alaykum, ${state.name}!',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
      ),
      const SizedBox(height: 8),
      const Text('Bugun nima bilan shug‘ullanamiz?'),
      const SizedBox(height: 24),
      LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth >= 560
              ? (constraints.maxWidth - 16) / 2
              : constraints.maxWidth;
          return Wrap(
            spacing: 16,
            children: [
              SizedBox(
                width: width,
                child: EditorialCard(
                  title: 'O‘girish',
                  subtitle: 'Matnlarni tez va aniq tarjima qilish interfeysi.',
                  icon: Icons.translate_rounded,
                  color: Palette.red,
                  onTap: () => openPage(context, const TranslationPage()),
                ),
              ),
              SizedBox(
                width: width,
                child: EditorialCard(
                  title: 'Tahlilchi',
                  subtitle: 'Matnni jurnalistik mezonlar asosida tekshirish.',
                  icon: Icons.document_scanner_outlined,
                  onTap: () => openPage(context, const AnalysisPage()),
                ),
              ),
            ],
          );
        },
      ),
      EditorialCard(
        title: 'Kurslar',
        subtitle: 'Nazariya, amaliyot va jurnalistik tajriba bir joyda.',
        label: 'O‘rganishni boshlang',
        icon: Icons.auto_stories,
        color: Palette.ink,
        dark: true,
        onTap: onCourses,
      ),
      EditorialCard(
        title: 'CV',
        subtitle:
            'Professional rezyume yarating va imkoniyatlar sari qadam qo‘ying.',
        label: 'O‘z hikoyangizni yarating',
        icon: Icons.description_outlined,
        dark: true,
        onTap: () => openPage(context, CvPage(state: state)),
      ),
      const Section('Media markazi'),
      EditorialCard(
        title: 'Muhim materiallar',
        subtitle: 'Manbalar, media etikasi va reportaj bo‘yicha qo‘llanmalar.',
        icon: Icons.newspaper_rounded,
        color: Palette.green,
        onTap: onMedia,
      ),
      const Section('Tavsiya etilgan kurslar'),
      for (final course in courses.take(2))
        EditorialCard(
          title: course.title,
          subtitle: course.description,
          label: course.free ? 'Bepul' : 'Pullik • demo',
          icon: course.icon,
          color: course.color,
          onTap: () =>
              openPage(context, CoursePage(course: course, state: state)),
        ),
    ],
  );
}
