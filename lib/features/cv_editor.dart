import '../core/activity_boundary.dart';

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:printing/printing.dart';

import '../data/catalog.dart';
import '../domain/ecosystem.dart';
import '../ui/design.dart';
import 'cv_pdf.dart';
import 'learning.dart';

class CvPage extends StatefulWidget {
  final DemoState state;
  const CvPage({super.key, required this.state});
  @override
  State<CvPage> createState() => _CvPageState();
}

class _CvPageState extends State<CvPage> {
  final form = GlobalKey<FormState>();
  late final name = TextEditingController(text: widget.state.cv.fullName);
  late final role = TextEditingController(text: widget.state.cv.profession);
  late final about = TextEditingController(text: widget.state.cv.about);
  late final experience = TextEditingController(
    text: widget.state.cv.experience,
  );
  late final education = TextEditingController(text: widget.state.cv.education);
  late final city = TextEditingController(text: widget.state.cv.city);
  late final email = TextEditingController(text: widget.state.cv.email);
  late final phone = TextEditingController(text: widget.state.cv.phone);
  late final skills = TextEditingController(text: widget.state.cv.skills);
  late final portfolio = TextEditingController(text: widget.state.cv.portfolio);
  late int template = widget.state.cv.template;
  int step = 0;
  bool busy = false;
  String? savedPath;
  @override
  void dispose() {
    for (final c in [
      name,
      role,
      about,
      experience,
      education,
      city,
      email,
      phone,
      skills,
      portfolio,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  CVProfile draft() => CVProfile(
    userId: widget.state.userId,
    fullName: name.text.trim(),
    profession: role.text.trim(),
    city: city.text.trim(),
    email: email.text.trim(),
    phone: phone.text.trim(),
    about: about.text.trim(),
    experience: experience.text.trim(),
    education: education.text.trim(),
    skills: skills.text.trim(),
    portfolio: portfolio.text.trim(),
    template: template,
  );
  void saveDraft() {
    if (name.text.trim().isNotEmpty && role.text.trim().isNotEmpty) {
      widget.state.updateCv(draft());
    }
  }

  Widget field(
    String label,
    TextEditingController c, {
    bool required = false,
    bool multiline = false,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: TextFormField(
      controller: c,
      minLines: multiline ? 3 : 1,
      maxLines: multiline ? 8 : 1,
      maxLength: multiline ? 20000 : 200,
      decoration: InputDecoration(labelText: label),
      onChanged: (_) => saveDraft(),
      validator: required
          ? (v) =>
                v == null || v.trim().isEmpty ? 'Bu maydonni to‘ldiring' : null
          : null,
    ),
  );
  Future<Uint8List> bytes() async {
    saveDraft();
    final exporter = await CvPdfExporter.fromAssets();
    return exporter.generate(
      draft(),
      learningResults: [
        ...widget.state.attempts.map(
          (a) =>
              '${a.day}: ${a.correct}/5 (${a.primary ? 'Kunlik test' : 'Mashq'}, lokal demo)',
        ),
        ...widget.state.progress.map(
          (p) =>
              '${miniLessons.where((l) => l.id == p.lessonId).firstOrNull?.title ?? p.lessonId} - ${p.completedAt.split('T').first}',
        ),
      ],
    );
  }

  Future<void> export(String mode) async {
    setState(() => busy = true);
    try {
      final data = await bytes();
      final filename = 'ustoz-cv-${template + 1}.pdf';
      if (mode == 'share') {
        await Printing.sharePdf(bytes: data, filename: filename);
      } else if (mode == 'preview') {
        await Printing.layoutPdf(
          onLayout: (_) => Future.value(data),
          name: filename,
        );
      } else {
        final folder = await getApplicationDocumentsDirectory();
        final file = File(
          '${folder.path}/ustoz-cv-${template + 1}-${DateTime.now().millisecondsSinceEpoch}.pdf',
        );
        await file.writeAsBytes(data, flush: true);
        if (mounted) {
          setState(() => savedPath = file.path);
          notice(context, 'PDF qurilmada saqlandi.');
        }
      }
    } catch (_) {
      if (mounted) {
        notice(
          context,
          'PDF amali bajarilmadi. Ma’lumotlaringiz saqlanib qoldi; qayta urinib ko‘ring.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => CoreActivity(
    state: widget.state,
    contentId: 'cv-profile',
    child: _buildContent(context),
  );
  Widget _buildContent(BuildContext context) => PageFrame(
    title: 'CV yaratish',
    children: [
      Text(
        'Professional hikoyangiz',
        style: Theme.of(context).textTheme.headlineMedium,
      ),
      const Text(
        'Bepul • Shaxsiy ma’lumotlar qurilmada saqlanadi. Eksport uchun server ishlatilmaydi.',
      ),
      const SizedBox(height: 20),
      LinearProgressIndicator(value: (step + 1) / 3, color: Palette.blue),
      const SizedBox(height: 12),
      Text(
        '${step + 1}/3 — ${['Shaxsiy ma’lumotlar', 'Tajriba va ta’lim', 'CV ko‘rish va shablon'][step]}',
      ),
      const SizedBox(height: 24),
      Form(
        key: form,
        child: Column(
          children: [
            if (step == 0) ...[
              field('Ism va familiya', name, required: true),
              field('Kasb', role, required: true),
              field('Haqimda', about, multiline: true),
              field('Shahar', city),
              field('Email (ixtiyoriy)', email),
              field('Telefon (ixtiyoriy)', phone),
            ],
            if (step == 1) ...[
              field('Ish tajribasi', experience, multiline: true),
              field('Ta’lim', education, multiline: true),
              field('Qobiliyat va ko‘nikmalar', skills, multiline: true),
              field('Portfolio', portfolio, multiline: true),
            ],
          ],
        ),
      ),
      if (step == 2) ...[
        const Section('10 ta CV shablon'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: List.generate(
            cvTemplateNames.length,
            (i) => ChoiceChip(
              label: Text(cvTemplateNames[i]),
              selected: template == i,
              onSelected: (_) {
                setState(() => template = i);
                saveDraft();
              },
            ),
          ),
        ),
        const SizedBox(height: 20),
        Card(
          child: SizedBox(
            width: double.infinity,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name.text,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  Text(role.text),
                  for (final item in [
                    ('Haqimda', about.text),
                    ('Tajriba', experience.text),
                    ('Ta’lim', education.text),
                    ('Ko‘nikmalar', skills.text),
                    ('Portfolio', portfolio.text),
                  ])
                    if (item.$2.isNotEmpty) ...[
                      Section(item.$1),
                      Text(item.$2),
                    ],
                  const Section('O‘quv natijalari'),
                  Text(
                    '${widget.state.completed.length} ta lokal dars. Server tasdiqlamagan.',
                  ),
                  Text(
                    '${widget.state.attempts.length} ta test/mashq natijasi lokal saqlangan.',
                  ),
                  for (final a in widget.state.attempts.take(5))
                    Text(
                      '${a.day}: ${a.correct}/5 • ${a.primary ? 'Kunlik natija' : 'Mashq'}',
                    ),
                  for (final a in widget.state.achievements)
                    Text('${a.title} • lokal demo yutuq'),
                  const Text('Haqiqiy kasbiy ball: hisoblanmagan.'),
                ],
              ),
            ),
          ),
        ),
        TextButton(
          onPressed: () => openPage(context, ProgressPage(state: widget.state)),
          child: const Text('Rivojlanish tarixini ko‘rish'),
        ),
        PrimaryButton(
          busy ? 'PDF tayyorlanmoqda…' : 'PDF ko‘rish / chop etish',
          onPressed: busy ? null : () => export('preview'),
        ),
        const SizedBox(height: 10),
        PrimaryButton(
          'PDF’ni qurilmada saqlash',
          onPressed: busy ? null : () => export('save'),
        ),
        TextButton.icon(
          onPressed: busy ? null : () => export('share'),
          icon: const Icon(Icons.share_outlined),
          label: const Text('PDF ulashish'),
        ),
        if (savedPath != null) SelectableText('Saqlangan manzil: $savedPath'),
      ],
      const SizedBox(height: 20),
      if (step < 2)
        PrimaryButton(
          'Keyingi qadam',
          onPressed: () {
            if (form.currentState!.validate()) {
              saveDraft();
              setState(() => step++);
            }
          },
        ),
      if (step > 0)
        TextButton(
          onPressed: () => setState(() => step--),
          child: const Text('Oldingi qadam'),
        ),
    ],
  );
}
