import 'package:flutter/material.dart';

import '../ui/design.dart';

class Course {
  final String title, description;
  final Color color;
  final IconData icon;
  final List<String> modules;
  final bool free;
  const Course(
    this.title,
    this.description,
    this.color,
    this.icon,
    this.modules,
    this.free,
  );
}

const courses = [
  Course(
    'Jurnalistika — ilk qadam',
    'Jurnalistika asoslari, janrlar va matn yozish.',
    Palette.blue,
    Icons.menu_book_rounded,
    [
      'Jurnalistik darslar',
      'Notiqlik',
      'Reportyorlik',
      'Maqola yozish',
      'Intervyu',
    ],
    true,
  ),
  Course(
    'Abituriyent jurnalist',
    'Ijodiy imtihon va kasbiy suhbatga tayyorgarlik.',
    Palette.red,
    Icons.edit_note_rounded,
    ['Esse', 'Suhbat'],
    false,
  ),
  Course(
    'Ilk qadam media',
    'Amaliy media ko‘nikmalari va shaxsiy brend.',
    Palette.green,
    Icons.videocam_rounded,
    ['Ishonchli gapirish', 'Kamera bilan ishlash'],
    false,
  ),
];

class DemoState extends ChangeNotifier {
  String name = 'Jahongir';
  String profession = 'Jurnalist';
  String city = 'Toshkent';
  final Set<String> completed = {};
  final Set<String> saved = {};
  void complete(String lesson) {
    completed.add(lesson);
    notifyListeners();
  }

  void toggleSave(String title) {
    if (!saved.add(title)) {
      saved.remove(title);
    }
    notifyListeners();
  }

  void updateProfile(String value, String role, String location) {
    name = value;
    profession = role;
    city = location;
    notifyListeners();
  }
}
