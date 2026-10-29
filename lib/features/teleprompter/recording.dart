import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:record/record.dart';

import 'model.dart';
import 'storage_base.dart';

abstract interface class Microphone {
  Future<bool> permission();
  Future<bool> supports(AudioEncoder encoder);
  Future<void> start(AudioEncoder encoder, String path);
  Future<String?> stop();
  Future<void> dispose();
}

class DeviceMicrophone implements Microphone {
  AudioRecorder? _recorder;
  AudioRecorder get recorder => _recorder ??= AudioRecorder();
  @override
  Future<bool> permission() => recorder.hasPermission();
  @override
  Future<bool> supports(AudioEncoder encoder) =>
      recorder.isEncoderSupported(encoder);
  @override
  Future<void> start(AudioEncoder encoder, String path) => recorder.start(
    RecordConfig(
      encoder: encoder,
      bitRate: 64000,
      sampleRate: 48000,
      numChannels: 1,
      audioInterruption: AudioInterruptionMode.pause,
    ),
    path: path,
  );
  @override
  Future<String?> stop() async => _recorder?.stop();
  @override
  Future<void> dispose() async {
    final recorder = _recorder;
    _recorder = null;
    await recorder?.dispose();
  }
}

class VoiceRecorder extends ChangeNotifier with WidgetsBindingObserver {
  static const limit = Duration(minutes: 10);
  final VoiceStore store;
  void Function(VoiceClip)? onSaved;
  final Microphone microphone;
  final TargetPlatform platform;
  final bool available;
  final Duration Function() _now;
  Timer? _timer;
  Duration? _began;
  String? _path;
  VoiceFormat? _format;
  Future<void>? _stopFuture, _startFuture;
  bool _startingNative = false;
  bool recording = false, busy = false, _dead = false, _stopAfterStart = false;
  Duration elapsed = Duration.zero;
  String? error;
  List<VoiceClip> clips = [];
  VoiceRecorder({
    required this.store,
    Microphone? microphone,
    Duration Function()? now,
    TargetPlatform? platform,
    bool? available,
  }) : microphone = microphone ?? DeviceMicrophone(),
       platform = platform ?? defaultTargetPlatform,
       available =
           available ??
           (!kIsWeb &&
               (defaultTargetPlatform == TargetPlatform.android ||
                   defaultTargetPlatform == TargetPlatform.iOS)),
       _now =
           now ??
           (() {
             final watch = Stopwatch()..start();
             return () => watch.elapsed;
           })() {
    WidgetsBinding.instance.addObserver(this);
  }
  void _changed() {
    if (!_dead) notifyListeners();
  }

  Future<void> load() async {
    try {
      clips = await store.load();
    } catch (_) {
      error = 'Lokal yozuvlarni ochib bo‘lmadi.';
    }
    _changed();
  }

  Future<void> start() {
    if (_startFuture != null) return _startFuture!;
    return _startFuture = _start().whenComplete(() => _startFuture = null);
  }

  Future<void> _start() async {
    if (busy || recording || !available || _dead) return;
    busy = true;
    error = null;
    _stopAfterStart = false;
    _changed();
    try {
      // Permission is requested only in this explicit recording action.
      if (!await microphone.permission()) throw StateError('permission');
      final opus =
          platform == TargetPlatform.android &&
          await microphone.supports(AudioEncoder.opus);
      final encoder = opus ? AudioEncoder.opus : AudioEncoder.aacLc;
      if (!opus && !await microphone.supports(encoder)) {
        throw StateError('encoder');
      }
      _format = opus ? VoiceFormat.ogg : VoiceFormat.m4a;
      _path = await store.draftPath(_format!);
      if (_dead || _isBackground) return;
      _startingNative = true;
      await microphone.start(encoder, _path!);
      _began = _now();
      elapsed = Duration.zero;
      recording = true;
      _timer = Timer.periodic(
        const Duration(milliseconds: 100),
        (_) => checkLimit(),
      );
    } catch (_) {
      if (_startingNative) {
        try {
          await microphone.stop();
        } catch (_) {
          await microphone.dispose();
        }
      }
      error = 'Yozish boshlanmadi. Mikrofon ruxsati va qurilma audio imkoniyatini tekshiring.';
    } finally {
      _startingNative = false;
      busy = false;
      _changed();
    }
    if (_stopAfterStart || _dead || _isBackground) await stop();
  }

  bool get _isBackground => const [
    AppLifecycleState.paused,
    AppLifecycleState.hidden,
    AppLifecycleState.detached,
  ].contains(WidgetsBinding.instance.lifecycleState);

  void checkLimit() {
    if (!recording || _began == null) return;
    elapsed = _now() - _began!;
    if (elapsed >= limit) {
      unawaited(stop());
    } else {
      _changed();
    }
  }

  Future<void> stop() {
    if (_stopFuture != null) return _stopFuture!;
    if (!recording) return Future.value();
    return _stopFuture = _finish().whenComplete(() => _stopFuture = null);
  }

  Future<void> _finish() async {
    busy = true;
    _timer?.cancel();
    _changed();
    try {
      final path = await microphone.stop();
      recording = false;
      elapsed = _now() - _began!;
      if (path == null || path.isEmpty) throw StateError('no audio');
      final clip = await store.finish(path, _format!, elapsed);
      clips = await store.load();
      try {
        onSaved?.call(clip);
      } catch (_) {
        /* Optional integration never blocks real audio. */
      }
    } catch (_) {
      error = 'Yozuvni yakunlashda xato. Lokal fayl o‘chirilmadi; qayta ochib tiklash mumkin.';
      if (recording && !_dead) {
        _timer = Timer.periodic(
          const Duration(seconds: 1),
          (_) => checkLimit(),
        );
      }
    } finally {
      busy = false;
      _changed();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) return;
    if (_startingNative) _stopAfterStart = true;
    if (recording) unawaited(stop());
  }

  @override
  void dispose() {
    _dead = true;
    _stopAfterStart = true;
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    unawaited(() async {
      await _startFuture;
      await stop();
      await microphone.dispose();
    }());
    super.dispose();
  }
}
