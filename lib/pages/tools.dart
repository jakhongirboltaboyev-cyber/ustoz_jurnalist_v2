import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../features/language_reference.dart';
import '../features/spelling_editor.dart';
import '../ui/design.dart';
export '../features/cv_editor.dart' show CvPage;

class AnalysisPage extends StatefulWidget {
  final LanguageReference? reference;
  const AnalysisPage({super.key, this.reference});
  @override
  State<AnalysisPage> createState() => _AnalysisPageState();
}

class _AnalysisPageState extends State<AnalysisPage> {
  final controller = SpellingEditorController();
  LanguageReference? reference;
  ({String text, int changed, int unresolved})? result;
  bool failed = false;
  SpellingFinding? selected;
  int unresolved = 0;
  @override
  void initState() {
    super.initState();
    reference = widget.reference;
    if (reference == null) {
      _load();
    }
  }

  Future<void> _load() async {
    setState(() => failed = false);
    try {
      final r = await LanguageReference.load();
      if (mounted) {
        setState(() => reference = r);
      }
    } catch (_) {
      if (mounted) {
        setState(() => failed = true);
      }
    }
  }

  void _check() {
    if (reference == null) return;
    if (controller.text.trim().isEmpty) {
      notice(context, 'Avval matn kiriting.');
      return;
    }
    final findings = reference!.analyze(controller.text);
    controller.annotate(findings);
    setState(() {
      result = reference!.draft(controller.text);
      selected = controller.marked.isEmpty ? null : controller.marked.first;
      unresolved = findings.length - controller.marked.length;
    });
  }

  void _replace(SpellingFinding finding, String replacement) {
    if (!controller.findings.contains(finding)) return;
    final text = controller.text.replaceRange(
      finding.start,
      finding.end,
      replacement,
    );
    controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(
        offset: finding.start + replacement.length,
      ),
    );
    _check();
  }

  void _serviceInfo() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Matn.uz ulanishi'),
        content: const Text(
          'Matn.uz xato so‘zlarni belgilash va variantlar uchun API xizmatini e’lon qilgan. Hozir rasmiy API kirish ma’lumotlari va amaldagi kelishuv tasdiqlanmagan; sayt sertifikati ham tekshiruvdan o‘tmadi. Shu sababli Matn.uz hozir ulanmagan. Ushbu sahifa cheklangan lokal baza bilan ishlaydi; matningiz Matn.uz’ga yuborilmaydi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tushunarli'),
          ),
        ],
      ),
    );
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
        'Matndagi imloni tekshirish',
        style: Theme.of(context).textTheme.headlineMedium,
      ),
      Text(
        'Tekshirishni bosing: ehtimoliy xatolar qizil chiziladi. Belgilangan so‘zni bosing va taklifni tanlang. Lokal baza cheklangan (${reference?.words.length ?? 398} shakl); topilmagan so‘z avtomatik xato emas.',
      ),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          onPressed: _serviceInfo,
          child: const Text('Matn.uz • ulanish holati'),
        ),
      ),
      const SizedBox(height: 20),
      TextField(
        controller: controller,
        minLines: 6,
        maxLines: 12,
        maxLength: 5000,
        decoration: const InputDecoration(labelText: 'Imlo uchun matn'),
        onChanged: (_) {
          controller.clearAnnotations();
          setState(() {
            result = null;
            selected = null;
          });
        },
        onTap: () {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            final offset = controller.selection.extentOffset;
            for (final finding in controller.marked) {
              if (offset >= finding.start && offset <= finding.end) {
                setState(() => selected = finding);
                return;
              }
            }
          });
        },
      ),
      const SizedBox(height: 16),
      PrimaryButton(
        failed
            ? 'Qayta yuklash'
            : reference == null
            ? 'Baza yuklanmoqda…'
            : 'Imlo tekshirish',
        onPressed: failed
            ? _load
            : reference == null
            ? null
            : _check,
      ),
      if (result != null) ...[
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Text(
            controller.marked.isEmpty
                ? 'Lokal bazada belgilanadigan xato topilmadi. Bu matn to‘liq tekshirildi degani emas.'
                : '${controller.marked.length} ta tekshiriladigan joy qizil bilan belgilandi.',
          ),
        ),
        if (unresolved > 0)
          Text('$unresolved ta so‘z bo‘yicha bazada yetarli ma’lumot yo‘q.'),
        if (selected != null)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tekshiring: ${selected!.word}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  if (selected!.mixedScript)
                    const Text(
                      'So‘zda lotin va kirill harflari aralashgan. Qo‘lda tekshiring.',
                    ),
                  if (selected!.suggestions.isNotEmpty) ...[
                    const Text(
                      'Mos variantni tanlasangiz, faqat shu so‘z almashtiriladi.',
                    ),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final word in selected!.suggestions)
                          ActionChip(
                            label: Text(word),
                            onPressed: () => _replace(selected!, word),
                          ),
                      ],
                    ),
                  ],
                  if (controller.marked.length > 1)
                    TextButton(
                      onPressed: () {
                        final marks = controller.marked;
                        setState(
                          () => selected =
                              marks[(marks.indexOf(selected!) + 1) %
                                  marks.length],
                        );
                      },
                      child: const Text('Keyingi belgi'),
                    ),
                ],
              ),
            ),
          ),
      ],
      if (result != null &&
          reference!.morphologyFor(controller.text).isNotEmpty) ...[
        const Section('Manbada tasdiqlangan shakllar'),
        for (final row in reference!.morphologyFor(controller.text))
          Text(
            '${row['word']} → ${row['base']} + ${row['suffix']} (imlo qoidasining ${row['rule']}-bandi)',
          ),
        const Text(
          'Faqat manbadagi aniq misollar. Boshqa qo‘shimchali shakllar avtomatik tasdiqlanmaydi.',
        ),
      ],
      if (result != null) ...[
        const Section('Taxminiy matn'),
        SelectableText(result!.text),
        const SizedBox(height: 12),
        Text(
          result!.changed == 0
              ? 'Aniq almashtirish tanlanmadi. Asl matn saqlandi.'
              : '${result!.changed} ta taxminiy almashtirish. Bu yakuniy imlo xulosasi emas.',
        ),
        if (result!.unresolved > 0)
          const Text('Tasdiqlanmagan so‘zlar o‘zgartirilmay qoldirildi.'),
        TextButton.icon(
          icon: const Icon(Icons.copy),
          label: const Text('Matnni nusxalash'),
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: result!.text));
            if (context.mounted) {
              notice(context, 'Matn nusxalandi.');
            }
          },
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
  bool failed = false, convertUnknown = true;
  int direction = 0;
  ({String text, List<String> unknown})? result;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => failed = false);
    try {
      final r = await LanguageReference.load();
      if (mounted) {
        setState(() => reference = r);
      }
    } catch (_) {
      if (mounted) {
        setState(() => failed = true);
      }
    }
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
        'Matn internetga yuborilmaydi. Ismlar, chet so‘zlar va noaniq yozuvlarni natijada tekshiring.',
      ),
      const SizedBox(height: 20),
      DropdownButtonFormField<int>(
        initialValue: direction,
        isExpanded: true,
        decoration: const InputDecoration(labelText: 'Yo‘nalish'),
        items: const [
          DropdownMenuItem(value: 0, child: Text('Kirill → amaldagi lotin')),
          DropdownMenuItem(value: 1, child: Text('Amaldagi lotin → kirill')),
          DropdownMenuItem(
            value: 2,
            child: Text('Kirill → yangi lotin taklifi'),
          ),
          DropdownMenuItem(
            value: 3,
            child: Text('Yangi lotin taklifi → kirill'),
          ),
          DropdownMenuItem(
            value: 4,
            child: Text('Amaldagi lotin → yangi lotin taklifi'),
          ),
          DropdownMenuItem(
            value: 5,
            child: Text('Yangi lotin taklifi → amaldagi lotin'),
          ),
        ],
        onChanged: (v) => setState(() {
          direction = v!;
          result = null;
        }),
      ),
      if (direction >= 2)
        const Padding(
          padding: EdgeInsets.only(top: 12),
          child: Text(
            'Taklif profili: kuchga kirgan norma sifatida tasdiqlanmagan. Ö, Ğ, Ş, Ç ishlatiladi.',
          ),
        ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Lug‘atda yo‘q so‘zlarni ham o‘girish'),
        subtitle: const Text(
          'O‘chirilsa, tanilmagan so‘zlar asl holida qoladi.',
        ),
        value: convertUnknown,
        onChanged: (v) => setState(() {
          convertUnknown = v;
          result = null;
        }),
      ),
      const SizedBox(height: 12),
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
            ? 'Qayta yuklash'
            : reference == null
            ? 'Baza yuklanmoqda…'
            : 'Yozuvni o‘girish',
        onPressed: failed
            ? _load
            : reference == null
            ? null
            : () {
                if (controller.text.trim().isEmpty) {
                  notice(context, 'Avval matn kiriting.');
                  return;
                }
                setState(
                  () => result = reference!.convertProfiles(
                    controller.text,
                    from: const [
                      WritingProfile.cyrillic,
                      WritingProfile.latin,
                      WritingProfile.cyrillic,
                      WritingProfile.proposedLatin,
                      WritingProfile.latin,
                      WritingProfile.proposedLatin,
                    ][direction],
                    to: const [
                      WritingProfile.latin,
                      WritingProfile.cyrillic,
                      WritingProfile.proposedLatin,
                      WritingProfile.cyrillic,
                      WritingProfile.proposedLatin,
                      WritingProfile.latin,
                    ][direction],
                    convertUnknown: convertUnknown,
                  ),
                );
              },
      ),
      if (result != null) ...[
        const Section('Natija'),
        SelectableText(result!.text),
        if (result!.unknown.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Text(
              'Tekshirish kerak (ayrimlari o‘zgartirilmay qoldirilgan): ${result!.unknown.join(', ')}',
            ),
          ),
        TextButton.icon(
          icon: const Icon(Icons.copy),
          label: const Text('Matnni nusxalash'),
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: result!.text));
            if (context.mounted) {
              notice(context, 'Matn nusxalandi.');
            }
          },
        ),
      ],
    ],
  );
}
