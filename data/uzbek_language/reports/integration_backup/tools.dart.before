import 'package:flutter/material.dart';

import '../features/language_reference.dart';
import '../ui/design.dart';
export '../features/cv_editor.dart' show CvPage;

class AnalysisPage extends StatefulWidget {
  final LanguageReference? reference;
  const AnalysisPage({super.key, this.reference});
  @override
  State<AnalysisPage> createState() => _AnalysisPageState();
}

class _AnalysisPageState extends State<AnalysisPage> {
  final controller = TextEditingController();
  LanguageReference? reference;
  List<String>? unknown;
  bool failed = false;
  @override
  void initState() {
    super.initState();
    if (widget.reference != null) {
      reference = widget.reference;
      return;
    }
    LanguageReference.load()
        .then((r) {
          if (mounted) {
            setState(() => reference = r);
          }
        })
        .catchError((Object _) {
          if (mounted) {
            setState(() => failed = true);
          }
        });
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PageFrame(
    title: 'Tahlilchi — faqat imlo',
    children: [
      Text(
        'Imlo tekshiruvi',
        style: Theme.of(context).textTheme.headlineMedium,
      ),
      const Text(
        'Cheklangan offline baza: 497 ta manbali shakl. Lug‘atda yo‘qligi so‘z xato degani emas. Mazmun tahlili va faktcheking bajarilmaydi.',
      ),
      const SizedBox(height: 20),
      TextField(
        controller: controller,
        minLines: 6,
        maxLines: 12,
        maxLength: 5000,
        decoration: const InputDecoration(labelText: 'Imlo uchun matn'),
        onChanged: (_) => setState(() => unknown = null),
      ),
      const SizedBox(height: 16),
      PrimaryButton(
        failed
            ? 'Baza ochilmadi'
            : reference == null
            ? 'Baza yuklanmoqda…'
            : 'Imlo tekshirish',
        onPressed: reference == null
            ? null
            : () {
                if (controller.text.trim().isEmpty) {
                  notice(context, 'Avval matn kiriting.');
                  return;
                }
                setState(() => unknown = reference!.unknown(controller.text));
              },
      ),
      if (unknown != null) ...[
        const Section('Cheklangan lug‘at natijasi'),
        if (unknown!.isEmpty)
          const Text(
            'Barcha tokenlar kichik bazada topildi. Bu to‘liq imloviy kafolat emas.',
          ),
        for (final word in unknown!)
          ListTile(
            leading: const Icon(Icons.help_outline, color: Palette.muted),
            title: Text(word),
            subtitle: const Text(
              'Bazadan topilmadi • nom, termin yoki to‘g‘ri yangi shakl bo‘lishi mumkin. Avtomatik tuzatilmaydi.',
            ),
          ),
      ],
    ],
  );
}

class TranslationPage extends StatefulWidget {
  const TranslationPage({super.key});
  @override
  State<TranslationPage> createState() => _TranslationPageState();
}

class _TranslationPageState extends State<TranslationPage> {
  final controller = TextEditingController();
  LanguageReference? reference;
  bool toCyrillic = false, failed = false;
  ({String text, List<String> unknown})? result;
  @override
  void initState() {
    super.initState();
    LanguageReference.load()
        .then((r) {
          if (mounted) {
            setState(() => reference = r);
          }
        })
        .catchError((Object _) {
          if (mounted) {
            setState(() => failed = true);
          }
        });
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PageFrame(
    title: 'O‘girish — yozuv konvertatsiyasi',
    children: [
      Text('Kirill ↔ lotin', style: Theme.of(context).textTheme.headlineMedium),
      const Text(
        '50 ta nazorat juftiga asoslangan cheklangan offline namuna. Bu tarjima emas. Tanilmagan so‘zlar o‘zgartirilmaydi. Yangi alifbo majburiy profil sifatida yoqilmagan.',
      ),
      const SizedBox(height: 20),
      DropdownButtonFormField<bool>(
        initialValue: toCyrillic,
        isExpanded: true,
        decoration: const InputDecoration(labelText: 'Yo‘nalish'),
        items: const [
          DropdownMenuItem(
            value: false,
            child: Text('Kirill → amaldagi lotin'),
          ),
          DropdownMenuItem(value: true, child: Text('Amaldagi lotin → kirill')),
        ],
        onChanged: (value) => setState(() {
          toCyrillic = value!;
          result = null;
        }),
      ),
      const SizedBox(height: 20),
      TextField(
        controller: controller,
        minLines: 6,
        maxLines: 12,
        maxLength: 5000,
        decoration: const InputDecoration(labelText: 'O‘girish uchun matn'),
        onChanged: (_) => setState(() => result = null),
      ),
      const SizedBox(height: 16),
      PrimaryButton(
        failed
            ? 'Baza ochilmadi'
            : reference == null
            ? 'Baza yuklanmoqda…'
            : 'Yozuvni o‘girish',
        onPressed: reference == null
            ? null
            : () {
                if (controller.text.trim().isEmpty) {
                  notice(context, 'Avval matn kiriting.');
                  return;
                }
                setState(
                  () => result = reference!.convert(
                    controller.text,
                    toCyrillic: toCyrillic,
                  ),
                );
              },
      ),
      if (result != null) ...[
        const Section('Natija'),
        SelectableText(result!.text),
        if (result!.unknown.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            'O‘zgartirilmagan / tekshirish kerak: ${result!.unknown.join(', ')}',
          ),
        ],
      ],
    ],
  );
}
