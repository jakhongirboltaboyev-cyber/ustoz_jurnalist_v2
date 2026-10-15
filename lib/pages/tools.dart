import 'package:flutter/material.dart';

import '../ui/design.dart';
export '../features/cv_editor.dart' show CvPage;

class AnalysisPage extends StatefulWidget {
  const AnalysisPage({super.key});
  @override
  State<AnalysisPage> createState() => _AnalysisPageState();
}

class _AnalysisPageState extends State<AnalysisPage> {
  final controller = TextEditingController();
  bool result = false;
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PageFrame(
    title: 'AI tahlilchi',
    children: [
      Text(
        'Matningizni tekshiring',
        style: Theme.of(context).textTheme.headlineMedium,
      ),
      const Text('Jurnalistik mezonlar bo‘yicha tahlil interfeysi.'),
      const SizedBox(height: 24),
      TextField(
        controller: controller,
        minLines: 7,
        maxLines: 12,
        maxLength: 5000,
        decoration: const InputDecoration(
          labelText: 'Tahlil uchun matn',
          hintText: 'Xabar yoki maqola matnini kiriting…',
        ),
        onChanged: (_) {
          if (result) {
            setState(() => result = false);
          }
        },
      ),
      const SizedBox(height: 16),
      PrimaryButton(
        'Tahlil qilish',
        onPressed: () {
          if (controller.text.trim().length < 30) {
            notice(context, 'Kamida 30 ta belgi kiriting.');
            return;
          }
          setState(() => result = true);
        },
      ),
      if (result) ...[
        const Section('Namunaviy tahlil'),
        const Text(
          'Haqiqiy AI tahlili bajarilmadi. Quyidagi kartalar natija ko‘rinishini namoyish etadi.',
        ),
        const SizedBox(height: 16),
        for (final item in [
          ('Sarlavha', 'Asosiy yangilikni aniq ifodalang.'),
          ('Manba', 'Dalilning manbasi va sanasini ko‘rsating.'),
          ('Fakt va fikr', 'Baholovchi fikrlarni faktlardan ajrating.'),
        ])
          Card(
            child: ListTile(
              title: Text(item.$1),
              subtitle: Text(item.$2),
              leading: const Icon(
                Icons.fact_check_outlined,
                color: Palette.blue,
              ),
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
  String from = 'O‘zbek', to = 'Ingliz';
  bool result = false;
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PageFrame(
    title: 'O‘girish',
    children: [
      Text('Matn tarjimasi', style: Theme.of(context).textTheme.headlineMedium),
      const Text('Tarjima xizmatining demo interfeysi.'),
      const SizedBox(height: 20),
      Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          for (final source in [true, false])
            SizedBox(
              width: 180,
              child: DropdownButtonFormField<String>(
                initialValue: source ? from : to,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: source ? 'Asl til' : 'Tarjima tili',
                ),
                items: ['O‘zbek', 'Ingliz', 'Rus']
                    .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                    .toList(),
                onChanged: (value) => setState(() {
                  if (source) {
                    from = value!;
                  } else {
                    to = value!;
                  }
                  result = false;
                }),
              ),
            ),
        ],
      ),
      const SizedBox(height: 20),
      TextField(
        controller: controller,
        minLines: 6,
        maxLines: 12,
        maxLength: 5000,
        decoration: const InputDecoration(labelText: 'Tarjima uchun matn'),
        onChanged: (_) {
          if (result) {
            setState(() => result = false);
          }
        },
      ),
      const SizedBox(height: 16),
      PrimaryButton(
        'Tarjima qilish',
        onPressed: () {
          if (controller.text.trim().isEmpty) {
            notice(context, 'Avval matn kiriting.');
            return;
          }
          if (from == to) {
            notice(context, 'Ikki xil tilni tanlang.');
            return;
          }
          setState(() => result = true);
        },
      ),
      if (result) ...[
        const Section('Demo natija'),
        const Text(
          'Haqiqiy tarjima bajarilmadi. Misol: “Haqiqatni izlash — mening kasbim.”',
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: SelectableText(
              to == 'Ingliz'
                  ? 'Seeking the truth is my profession.'
                  : to == 'Rus'
                  ? 'Искать правду — моя профессия.'
                  : 'Haqiqatni izlash — mening kasbim.',
            ),
          ),
        ),
      ],
    ],
  );
}
