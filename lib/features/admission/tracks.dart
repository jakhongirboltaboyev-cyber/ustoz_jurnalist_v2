import 'package:flutter/material.dart';

import 'controller.dart';

/// Exercises copied from the source JSON; open responses are never auto-scored.
class TrackExercises extends StatefulWidget {
  final Map<String, dynamic> lesson;
  final AdmissionController controller;
  final VoidCallback onDirty;
  const TrackExercises({
    super.key,
    required this.lesson,
    required this.controller,
    required this.onDirty,
  });
  @override
  State<TrackExercises> createState() => TrackExercisesState();
}

class TrackExercisesState extends State<TrackExercises> {
  late Map<String, dynamic> values;
  final fields = <String, TextEditingController>{};
  String get id => widget.lesson['id'] as String;
  @override
  void initState() {
    super.initState();
    values = Map<String, dynamic>.from(
      (widget.controller.data['responses'] as Map?)?[id] as Map? ?? {},
    );
  }

  @override
  void dispose() {
    for (final c in fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> save() => widget.controller.saveResponses(id, values);
  void change(String key, dynamic value) {
    setState(() => values[key] = value);
    widget.onDirty();
  }

  Widget input(String key, String label) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: TextField(
      key: ValueKey('track-$id-$key'),
      controller: fields.putIfAbsent(
        key,
        () => TextEditingController(text: values[key] as String? ?? ''),
      ),
      decoration: InputDecoration(labelText: label, alignLabelWithHint: true),
      minLines: 2,
      maxLines: 6,
      maxLength: 4000,
      onChanged: (v) => change(key, v),
    ),
  );
  @override
  Widget build(BuildContext context) {
    final lesson = widget.lesson;
    final exercises =
        (lesson['exercises'] as List? ??
        (lesson['exercise'] == null ? [] : [lesson['exercise']]));
    if (exercises.isEmpty) return const SizedBox.shrink();
    final result = <Widget>[];
    for (var i = 0; i < exercises.length; i++) {
      final e = exercises[i] as Map;
      result.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Text(
            (e['prompt'] ?? e['question'] ?? 'Amaliy mashq').toString(),
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
      );
      if (e['source'] != null) result.add(Text(e['source'] as String));
      if (e['options'] is List) {
        final options = List<String>.from(e['options'] as List);
        for (var j = 0; j < options.length; j++) {
          result.add(
            CheckboxListTile(
              value: values['$i'] == j,
              title: Text(options[j]),
              onChanged: (_) => change('$i', j),
            ),
          );
        }
        if (values['$i'] != null) {
          final expected = e['correct_index'] ?? e['preferred_index'];
          result.add(
            Text(
              '${e['preferred_index'] != null
                  ? 'Uslubiy tavsiya'
                  : values['$i'] == expected
                  ? 'Javob mos'
                  : 'Tavsiya etilgan variant: ${options[expected as int]}'}${e['explanation'] != null ? '\n${e['explanation']}' : ''}',
            ),
          );
        }
      } else if (e['steps'] is List) {
        final steps = List<String>.from(e['steps'] as List);
        for (var j = 0; j < steps.length; j++) {
          result.add(
            CheckboxListTile(
              value: values['$j'] == true,
              title: Text(steps[j]),
              onChanged: (v) => change('$j', v ?? false),
            ),
          );
        }
      } else if (e['fields'] is List) {
        final labels = List<String>.from(e['fields'] as List);
        for (var j = 0; j < labels.length; j++) {
          result.add(input('$j', labels[j]));
        }
      } else {
        result.add(input('$i', 'O‘z variantingiz'));
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: result,
    );
  }
}
