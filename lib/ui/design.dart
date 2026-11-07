import 'package:flutter/material.dart';

import '../product/config.dart';

abstract final class Palette {
  static const ink = Color(0xff0B163B);
  static const blue = Color(0xff0D4788);
  static const red = Color(0xffCF1739);
  static const green = Color(0xff087654);
  static const muted = Color(0xff64748B);
  static const background = Color(0xffF8FAFD);
}

ThemeData appTheme() => ThemeData(
  useMaterial3: true,
  fontFamily: 'Roboto',
  scaffoldBackgroundColor: Palette.background,
  colorScheme: ColorScheme.fromSeed(seedColor: Palette.blue),
  textTheme: const TextTheme(
    headlineMedium: TextStyle(
      color: Palette.ink,
      fontWeight: FontWeight.w800,
      fontSize: 28,
    ),
    titleLarge: TextStyle(
      color: Palette.ink,
      fontWeight: FontWeight.w800,
      fontSize: 22,
    ),
    titleMedium: TextStyle(
      color: Palette.ink,
      fontWeight: FontWeight.w700,
      fontSize: 17,
    ),
    bodyMedium: TextStyle(color: Palette.muted, fontSize: 15, height: 1.5),
  ),
  appBarTheme: const AppBarTheme(
    backgroundColor: Palette.background,
    foregroundColor: Palette.ink,
    surfaceTintColor: Colors.transparent,
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: Color(0xffDCE3EE)),
    ),
  ),
);

void openPage(BuildContext context, Widget page) {
  if (ProductScope.limitedOf(context) && !limitedPageAllowed(page)) {
    notice(context, 'Bu bo‘lim ushbu variantda mavjud emas.');
    return;
  }
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
}

void notice(BuildContext context, String message) =>
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));

class PageFrame extends StatelessWidget {
  final String title;
  final List<Widget> children;
  final bool showDemo;
  final Widget? footer;
  const PageFrame({
    super.key,
    required this.title,
    required this.children,
    this.showDemo = false,
    this.footer,
  });
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: Content(showDemo: showDemo, children: children),
    bottomNavigationBar: footer == null ? null : SafeArea(child: footer!),
  );
}

class Content extends StatelessWidget {
  final List<Widget> children;
  final bool showDemo;
  const Content({super.key, required this.children, this.showDemo = false});
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 920),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [...children],
          ),
        ),
      ),
    ),
  );
}

class DemoLabel extends StatelessWidget {
  const DemoLabel({super.key});
  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

class Brand extends StatelessWidget {
  const Brand({super.key});
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Image.asset(
        'assets/brand/logo.png',
        width: 46,
        height: 54,
        fit: BoxFit.contain,
      ),
      const SizedBox(width: 8),
      const Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Ustoz jurnalist',
              style: TextStyle(
                color: Palette.ink,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              'Yana bir qadam.',
              style: TextStyle(color: Palette.muted, fontSize: 13),
            ),
          ],
        ),
      ),
    ],
  );
}

class Section extends StatelessWidget {
  final String title;
  const Section(this.title, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 26, bottom: 14),
    child: Text(title, style: Theme.of(context).textTheme.titleLarge),
  );
}

class EditorialCard extends StatelessWidget {
  final String title, subtitle, label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final bool dark;
  const EditorialCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
    this.color = Palette.blue,
    this.label = '',
    this.dark = false,
  });
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(26),
        onTap: onTap,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            gradient: LinearGradient(
              colors: dark
                  ? [color, Color.lerp(color, Colors.black, .55)!]
                  : [
                      Color.lerp(color, Colors.white, .9)!,
                      Color.lerp(color, Colors.white, .97)!,
                    ],
            ),
          ),
          padding: const EdgeInsets.all(24),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (label.isNotEmpty) ...[
                      Text(
                        label.toUpperCase(),
                        style: TextStyle(
                          color: dark ? Colors.white70 : color,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1,
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(color: dark ? Colors.white : Palette.ink),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: dark ? Colors.white70 : Palette.muted,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Icon(
                      Icons.arrow_forward_rounded,
                      color: dark ? Colors.white : color,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              ExcludeSemantics(
                child: Icon(
                  icon,
                  size: MediaQuery.sizeOf(context).width < 360 ? 42 : 66,
                  color: dark ? Colors.white24 : color.withValues(alpha: .7),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  const PrimaryButton(this.label, {super.key, required this.onPressed});
  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: Palette.blue,
        padding: const EdgeInsets.symmetric(vertical: 18),
      ),
      child: Text(label),
    ),
  );
}
