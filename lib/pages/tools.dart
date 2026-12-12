import '../core/journey/scope.dart';
import '../core/journey/catalog.dart';

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../features/language_reference.dart';
import '../features/uzbek_transliterator.dart';
import '../features/spelling_editor.dart';
import '../ui/design.dart';
export '../features/cv_editor.dart' show CvPage;

List<SpellingFinding> _checkSpellingInBackground(
  (LanguageReference, String, WritingProfile) args,
) => args.$1.analyzeSpelling(args.$2, profile: args.$3);

const _spellingProfiles = {
  WritingProfile.latin: 'Amaldagi lotin',
  WritingProfile.proposedLatin: 'Yangi lotin (Ş, Ğ, Ö, Ç)',
  WritingProfile.cyrillic: 'Kirill',
};

class AnalysisPage extends StatefulWidget {
  final LanguageReference? reference;
  const AnalysisPage({super.key, this.reference});
  @override
  State<AnalysisPage> createState() => _AnalysisPageState();
}

class _AnalysisPageState extends State<AnalysisPage> {
  final controller = SpellingEditorController();
  LanguageReference? reference;
  bool checked = false;
  bool checking = false;
  int checkGeneration = 0;
  final journeyRouteId = DateTime.now().microsecondsSinceEpoch.toString();
  bool failed = false;
  SpellingFinding? selected;
  WritingProfile profile = WritingProfile.latin;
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

  void _clearCheck() {
    controller.clearAnnotations();
    setState(() {
      checkGeneration++;
      checking = false;
      checked = false;
      selected = null;
    });
  }

  Future<void> _check() async {
    if (reference == null) return;
    if (controller.text.trim().isEmpty) {
      notice(context, 'Avval matn kiriting.');
      return;
    }
    final text = controller.text;
    final activeProfile = profile;
    final generation = ++checkGeneration;
    setState(() => checking = true);
    List<SpellingFinding> findings;
    try {
      findings = text.length > 200
          ? await compute(_checkSpellingInBackground, (
              reference!,
              text,
              activeProfile,
            ))
          : reference!.analyzeSpelling(text, profile: activeProfile);
    } catch (_) {
      if (mounted && generation == checkGeneration) {
        setState(() => checking = false);
        notice(context, 'Tekshiruv bajarilmadi. Qayta urinib ko‘ring.');
      }
      return;
    }
    if (!mounted || generation != checkGeneration || controller.text != text) {
      return;
    }
    JourneyScope.read(context)?.capture(
      JourneyAction.textAnalyzed,
      'service-spelling',
      identity: '$journeyRouteId:$generation',
      counters: {
        'findings': findings.length,
        'mixedScripts': findings.where((f) => f.mixedScript).length,
        'apostropheSuggestions': findings
            .where(
              (f) =>
                  !RegExp(r"[oOgG][‘ʻ’']").hasMatch(f.word) &&
                  f.suggestions.any(
                    (s) =>
                        s != f.word &&
                        s.replaceAll(RegExp(r"[‘ʻ’']"), '').toLowerCase() ==
                            f.word
                                .replaceAll(RegExp(r"[‘ʻ’']"), '')
                                .toLowerCase(),
                  ),
            )
            .length,
      },
    );
    controller.annotate(findings);
    setState(() {
      checking = false;
      checked = true;
      selected = findings.isEmpty ? null : findings.first;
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

  String _findingLabel(SpellingKind kind) => switch (kind) {
    SpellingKind.error => 'Imlo xatosi',
    SpellingKind.unknownWord => 'Lug‘atda aniqlanmagan shakl',
    SpellingKind.alphabetSuggestion => 'Yozuv tavsiyasi',
  };

  void _serviceInfo() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Imlo tekshiruvi haqida'),
        content: const Text(
          'Faqat so‘zlar imlosi tekshiriladi. Matn mazmuni baholanmaydi va internetga yuborilmaydi. Qizil chiziq imlo qoidasiga zid joyni, nuqtali chiziq lug‘atda aniqlanmagan so‘zni, tekis chiziq yozuv tavsiyasini ko‘rsatadi. Tanlangan yozuvdan boshqa alifbodagi so‘zlar o‘tkazib yuboriladi, bitta so‘zdagi aralash yozuv belgilanadi. Taklif faqat o‘zingiz tanlasangiz qo‘llanadi.',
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
        'Imlo tekshiruvi',
        style: Theme.of(context).textTheme.headlineMedium,
      ),
      Text(
        reference == null
            ? 'Lokal lug‘at yuklanmoqda.'
            : 'Lokal lug‘at: ${reference!.words.length} tayanch shakl.',
      ),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          onPressed: _serviceInfo,
          child: const Text('Tekshiruv qanday ishlaydi?'),
        ),
      ),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          onPressed: () => showLicensePage(
            context: context,
            applicationName: 'Ustoz jurnalist',
          ),
          child: const Text('Lug‘at manbalari va litsenziyalar'),
        ),
      ),
      const SizedBox(height: 20),
      DropdownButtonFormField<WritingProfile>(
        initialValue: profile,
        isExpanded: true,
        decoration: const InputDecoration(labelText: 'Tekshiruv yozuvi'),
        items: [
          for (final entry in _spellingProfiles.entries)
            DropdownMenuItem(value: entry.key, child: Text(entry.value)),
        ],
        onChanged: (value) {
          if (value == null || value == profile) return;
          profile = value;
          _clearCheck();
        },
      ),
      const SizedBox(height: 12),
      TextField(
        controller: controller,
        minLines: 6,
        maxLines: 12,
        maxLength: 5000,
        decoration: const InputDecoration(labelText: 'Imlo uchun matn'),
        onChanged: (_) => _clearCheck(),
        onTap: () {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            final offset = controller.selection.extentOffset;
            for (final finding in controller.findings) {
              if (offset >= finding.start && offset < finding.end) {
                setState(() => selected = finding);
                return;
              }
            }
          });
        },
      ),
      const SizedBox(height: 16),
      PrimaryButton(
        checking
            ? 'Tekshirilmoqda…'
            : failed
            ? 'Qayta yuklash'
            : reference == null
            ? 'Baza yuklanmoqda…'
            : 'Imlo tekshirish',
        onPressed: checking
            ? null
            : failed
            ? _load
            : reference == null
            ? null
            : _check,
      ),
      if (checked) ...[
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Text(
            controller.marked.isEmpty
                ? 'Tanlangan yozuvda qoidaga zid shakl topilmadi.'
                : '${controller.marked.length} ta imlo xatosi qizil bilan belgilandi.',
          ),
        ),
        for (final kind in [
          SpellingKind.unknownWord,
          SpellingKind.alphabetSuggestion,
        ])
          if (controller.findings.any((f) => f.kind == kind))
            Text(
              '${controller.findings.where((f) => f.kind == kind).length} ta ${_findingLabel(kind).toLowerCase()}.',
            ),
        if (selected != null)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${_findingLabel(selected!.kind)} · ${selected!.word}',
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
                  if (selected!.suggestions.isEmpty && !selected!.mixedScript)
                    const Text('Tuzatish varianti topilmadi.'),
                  if (controller.findings.length > 1)
                    TextButton(
                      onPressed: () {
                        final marks = controller.findings;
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
      if (checked && controller.findings.isNotEmpty) ...[
        const Section('Tekshiriladigan so‘zlar'),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final finding in controller.findings)
              ActionChip(
                label: Text(finding.word),
                onPressed: () => setState(() => selected = finding),
              ),
          ],
        ),
      ],
      if (checked)
        TextButton.icon(
          icon: const Icon(Icons.copy),
          label: const Text('Matnni nusxalash'),
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: controller.text));
            if (context.mounted) notice(context, 'Matn nusxalandi.');
          },
        ),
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
  UzbekTransliterator transliterator = const UzbekTransliterator();
  bool exceptionsUnavailable = false;
  @override
  void initState() {
    super.initState();
    _loadExceptions();
  }

  Future<void> _loadExceptions() async {
    try {
      final rows = jsonDecode(
        await rootBundle.loadString(
          'data/uzbek_language/licensed/wiktionary/pairs.json',
        ),
      ) as Map;
      final engine = UzbekTransliterator(
        exceptions: rows.cast<String, String>(),
      );
      if (mounted) setState(() => transliterator = engine);
    } catch (_) {
      if (mounted) setState(() => exceptionsUnavailable = true);
    }
  }

  int direction = 0, journeyRevision = 0;
  final journeyRouteId = DateTime.now().microsecondsSinceEpoch.toString();
  ({String text, List<String> unknown})? result;
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PageFrame(
    title: 'O‘girish — yozuv konvertatsiyasi',
    children: [
      Text(
        'Yozuvni o‘girish',
        style: Theme.of(context).textTheme.headlineMedium,
      ),
      const Text(
        'Matn internetga yuborilmaydi. Ismlar, chet so‘zlar va noaniq yozuvlarni natijada tekshiring.',
      ),
      const SizedBox(height: 20),
      DropdownButtonFormField<int>(
        initialValue: direction,
        isExpanded: true,
        decoration: const InputDecoration(labelText: 'Yo‘nalish'),
        items: const [
          DropdownMenuItem(value: 0, child: Text('Kirill → yangi lotin')),
          DropdownMenuItem(value: 1, child: Text('Lotin → kirill')),
          DropdownMenuItem(value: 2, child: Text('Lotin → yangi lotin')),
        ],
        onChanged: (v) => setState(() {
          direction = v!;
          journeyRevision++;
          result = null;
        }),
      ),
      const Padding(
        padding: EdgeInsets.only(top: 12),
        child: Text(
          'Yangi yozuv profili: Ö, Ğ, Ş, Ç. Lotin → kirill yo‘nalishi eski va yangi lotinni qabul qiladi. Bu imlo tekshiruvi emas. Yangi alifbo qonuni (O‘RQ-1184) 22.04.2027 dan kuchga kiradi; bu yerda uni oldindan qo‘llash mumkin.',
        ),
      ),
      if (exceptionsUnavailable)
        const Text(
          'Ayrim so‘zlar uchun istisnolar yuklanmadi. Natijani tekshiring yoki sahifani qayta oching.',
        ),
      const SizedBox(height: 12),
      TextField(
        controller: controller,
        minLines: 6,
        maxLines: 12,
        maxLength: 5000,
        decoration: const InputDecoration(labelText: 'O‘girish uchun matn'),
        onChanged: (_) => setState(() {
          result = null;
          journeyRevision++;
        }),
      ),
      const SizedBox(height: 16),
      PrimaryButton(
        'Yozuvni o‘girish',
        onPressed: () {
          if (controller.text.trim().isEmpty) {
            notice(context, 'Avval matn kiriting.');
            return;
          }
          final converted = transliterator.convert(
            controller.text,
            from: const [
              UzbekScript.cyrillic,
              UzbekScript.latin,
              UzbekScript.latin,
            ][direction],
            to: const [
              UzbekScript.newLatin,
              UzbekScript.cyrillic,
              UzbekScript.newLatin,
            ][direction],
          );
          JourneyScope.read(context)?.capture(
            JourneyAction.textTransliterated,
            'service-script',
            identity: '$journeyRouteId:$journeyRevision',
            counters: {
              'direction': direction,
              'reviewCount': converted.review.length,
            },
          );
          setState(
            () => result = (text: converted.text, unknown: converted.review),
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
              'Qo‘lda tekshiring (noaniq yoki tanilmagan yozuv): ${result!.unknown.join(', ')}',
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
