import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';

enum PromptDirection {
  up('Pastdan tepaga', Axis.vertical, 1),
  down('Tepadan pastga', Axis.vertical, -1),
  left('O‘ngdan chapga', Axis.horizontal, 1),
  right('Chapdan o‘ngga', Axis.horizontal, -1);

  final String label;
  final Axis axis;
  final int sign;
  const PromptDirection(this.label, this.axis, this.sign);
}

class PromptSettings {
  final PromptDirection direction;
  final double fontSize, speed;
  final int contrast;
  const PromptSettings({
    this.direction = PromptDirection.up,
    this.fontSize = 48,
    this.speed = 45,
    this.contrast = 0,
  });
  Color get background => contrast == 1 ? Colors.white : Colors.black;
  Color get foreground => contrast == 2
      ? const Color(0xFFFFEB3B)
      : contrast == 1
      ? Colors.black
      : Colors.white;
}

/// Logical pixels per second are independent of the number of display frames.
double advancePrompt(
  double position,
  double extent,
  double speed,
  PromptDirection direction,
  Duration elapsed,
) =>
    (position +
            direction.sign * speed * math.min(elapsed.inMicroseconds / 1e6, .1))
        .clamp(0, math.max(0, extent))
        .toDouble();

double seekPrompt(
  double position,
  double extent,
  double speed,
  PromptDirection direction,
  int seconds,
) => (position + direction.sign * speed * seconds)
    .clamp(0, math.max(0, extent))
    .toDouble();

enum VoiceFormat {
  ogg('ogg', 'audio/ogg', 'OGG / Opus'),
  m4a('m4a', 'audio/mp4', 'M4A / AAC'),
  wav('wav', 'audio/wav', 'WAV / PCM');

  final String extension, mime, label;
  const VoiceFormat(this.extension, this.mime, this.label);
  bool matches(Uint8List bytes) => switch (this) {
    VoiceFormat.ogg =>
      bytes.length >= 4 &&
          String.fromCharCodes(bytes.take(4)) == 'OggS' &&
          String.fromCharCodes(bytes.take(128)).contains('OpusHead'),
    VoiceFormat.m4a =>
      bytes.length >= 12 &&
          String.fromCharCodes(bytes.skip(4).take(4)) == 'ftyp',
    VoiceFormat.wav =>
      bytes.length >= 12 &&
          String.fromCharCodes(bytes.take(4)) == 'RIFF' &&
          String.fromCharCodes(bytes.skip(8).take(4)) == 'WAVE',
  };
}

String recordingName(String input, VoiceFormat format) {
  var name = input.replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1f]'), '_').trim();
  name = name
      .replaceFirst(RegExp(r'\.[a-zA-Z0-9]{1,6}$'), '')
      .replaceFirst(RegExp(r'^\.+'), '');
  if (name.isEmpty) name = 'nutq';
  name = name.characters.take(60).toString();
  return '$name.${format.extension}';
}

class VoiceClip {
  final String path, title;
  final VoiceFormat format;
  final Duration duration;
  final bool recovered;
  const VoiceClip({
    required this.path,
    required this.title,
    required this.format,
    required this.duration,
    this.recovered = false,
  });
  String get exportName => recordingName(title, format);
}

String voiceTime(Duration value) =>
    '${value.inMinutes.toString().padLeft(2, '0')}:${(value.inSeconds % 60).toString().padLeft(2, '0')}';
