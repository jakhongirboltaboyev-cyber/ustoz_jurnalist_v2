import '../core/activity_boundary.dart';

import 'package:flutter/material.dart';

import '../data/catalog.dart';
import '../ui/design.dart';

class PersonalLego extends StatelessWidget {
  final DemoState state;
  const PersonalLego({super.key, required this.state});
  @override
  Widget build(BuildContext context) => Card(
    color: Colors.white.withValues(alpha: .9),
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        children: [
          const Text(
            'Mening LEGO profilim',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: Palette.ink,
            ),
          ),
          const SizedBox(height: 12),
          const Text('Faqat shaxsiy profilingizda. To‘ldirish ball bermaydi.'),
          const SizedBox(height: 18),
          Semantics(
            label: 'Shaxsiy LEGO qahramon',
            child: Column(
              children: [
                Container(
                  width: 42,
                  height: 12,
                  color: const Color(0xffF5D46A),
                ),
                Container(
                  width: 76,
                  height: 64,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color(0xffFFE691),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(Icons.face, color: Palette.ink, size: 44),
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(width: 26, height: 66, color: Palette.red),
                    const SizedBox(width: 4),
                    Container(width: 88, height: 80, color: Palette.blue),
                    const SizedBox(width: 4),
                    Container(width: 26, height: 66, color: Palette.red),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(width: 39, height: 55, color: Palette.ink),
                    const SizedBox(width: 8),
                    Container(width: 39, height: 55, color: Palette.ink),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          for (final item in [
            ('Bosh — ism-familiya', state.name, 'head'),
            ('Tana — qobiliyatlar', state.lego.abilities, 'abilities'),
            ('Qo‘llar — bajara oladigan ishlar', state.lego.actions, 'actions'),
            ('Oyoqlar — qiziqishlar', state.lego.interests, 'interests'),
          ])
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(item.$1),
              subtitle: Text(
                item.$2.isEmpty ? 'Ixtiyoriy • hali to‘ldirilmagan' : item.$2,
              ),
              trailing: const Icon(Icons.edit_outlined),
              onTap: () =>
                  openPage(context, LegoEditPage(state: state, part: item.$3)),
            ),
        ],
      ),
    ),
  );
}

class LegoEditPage extends StatefulWidget {
  final DemoState state;
  final String part;
  const LegoEditPage({super.key, required this.state, required this.part});
  @override
  State<LegoEditPage> createState() => _LegoEditPageState();
}

class _LegoEditPageState extends State<LegoEditPage> {
  late final c = TextEditingController(
    text: switch (widget.part) {
      'head' => widget.state.name,
      'abilities' => widget.state.lego.abilities,
      'actions' => widget.state.lego.actions,
      _ => widget.state.lego.interests,
    },
  );
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CoreActivity(
    state: widget.state,
    contentId: 'service-lego',
    child: _buildContent(context),
  );
  Widget _buildContent(BuildContext context) => PageFrame(
    title: 'LEGO qismini tahrirlash',
    children: [
      TextField(
        controller: c,
        maxLength: widget.part == 'head' ? 80 : 1000,
        maxLines: widget.part == 'head' ? 1 : 5,
        decoration: const InputDecoration(labelText: 'Ma’lumot'),
      ),
      const SizedBox(height: 20),
      PrimaryButton(
        'Saqlash',
        onPressed: () {
          final s = widget.state;
          final value = c.text.trim();
          if (widget.part == 'head') {
            if (value.isEmpty) {
              notice(context, 'Ism bo‘sh qolmasin.');
              return;
            }
            s.updateProfile(value, s.profession, s.city);
          } else {
            s.updateLego(
              widget.part == 'abilities' ? value : s.lego.abilities,
              widget.part == 'actions' ? value : s.lego.actions,
              widget.part == 'interests' ? value : s.lego.interests,
            );
          }
          Navigator.pop(context);
        },
      ),
    ],
  );
}
