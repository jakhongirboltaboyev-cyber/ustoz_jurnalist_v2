import '../../core/journey/scope.dart';
import '../../core/journey/controller.dart';
import '../../core/journey/catalog.dart';

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/scheduler.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../ui/design.dart';
import 'library.dart';
import 'model.dart';
import 'recording.dart';
import 'storage.dart';

class TeleprompterPage extends StatefulWidget {
  final VoiceRecorder? recorder;
  final String initialText;
  const TeleprompterPage({super.key, this.recorder, this.initialText = ''});
  @override
  State<TeleprompterPage> createState() => _TeleprompterPageState();
}

class _TeleprompterPageState extends State<TeleprompterPage> {
  final text = TextEditingController();
  late final recorder =
      widget.recorder ?? VoiceRecorder(store: DeviceVoiceStore());
  PromptDirection direction = PromptDirection.up;
  double fontSize = 48, speed = 45;
  int contrast = 0;
  @override
  void initState() {
    super.initState();
    text.text = widget.initialText.characters.take(2000).toString();
    unawaited(recorder.load());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final journey = JourneyScope.of(context);
    recorder.onSaved = (clip) => journey?.capture(
      JourneyAction.audioSaved,
      'teleprompter',
      identity: clip.path,
      counters: {'durationMs': clip.duration.inMilliseconds},
    );
  }

  @override
  void dispose() {
    text.dispose();
    if (widget.recorder == null) recorder.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Suflyor'),
      actions: [
        IconButton(
          tooltip: 'Lokal yozuvlar',
          onPressed: () => showVoiceLibrary(context, recorder),
          icon: const Icon(Icons.library_music_outlined),
        ),
      ],
    ),
    body: ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'O‘z maromingizda gapiring',
          style: TextStyle(
            color: Palette.ink,
            fontSize: 24,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Matn va ovoz yozish mustaqil. Mikrofon faqat qizil yozish tugmasini bossangiz yoqiladi.',
        ),
        const SizedBox(height: 16),
        TextField(
          key: const ValueKey('prompter-input'),
          controller: text,
          minLines: 5,
          maxLines: 9,
          maxLength: 2000,
          maxLengthEnforcement: MaxLengthEnforcement.enforced,
          onChanged: (_) => setState(() {}),
          buildCounter: (
            _, {
            required currentLength,
            required isFocused,
            maxLength,
          }) => Text('$currentLength / 2000'),
          decoration: const InputDecoration(
            labelText: 'Nutq matni',
            hintText: 'Matn yozing yoki nusxalab joylashtiring…',
          ),
        ),
        Wrap(
          spacing: 12,
          children: [
            TextButton.icon(
              onPressed: () async {
                final data = await Clipboard.getData(Clipboard.kTextPlain);
                if (!mounted || data?.text == null) return;
                setState(
                  () =>
                      text.text = data!.text!.characters.take(2000).toString(),
                );
              },
              icon: const Icon(Icons.content_paste),
              label: const Text('Joylashtirish'),
            ),
            TextButton.icon(
              onPressed: text.text.isEmpty ? null : () => setState(text.clear),
              icon: const Icon(Icons.delete_outline),
              label: const Text('Tozalash'),
            ),
          ],
        ),
        const SizedBox(height: 20),
        DropdownButtonFormField<PromptDirection>(
          initialValue: direction,
          decoration: const InputDecoration(labelText: 'Matn harakati'),
          isExpanded: true,
          items: [
            for (final value in PromptDirection.values)
              DropdownMenuItem(value: value, child: Text(value.label)),
          ],
          onChanged: (value) {
            if (value != null) setState(() => direction = value);
          },
        ),
        const SizedBox(height: 16),
        Text('Shrift: ${fontSize.round()}'),
        Slider(
          key: const ValueKey('setup-font'),
          value: fontSize,
          min: 16,
          max: 400,
          label: fontSize.round().toString(),
          onChanged: (value) => setState(() => fontSize = value),
        ),
        Text('Tezlik: ${speed.round()} px/soniya'),
        Slider(
          key: const ValueKey('setup-speed'),
          value: speed,
          min: 10,
          max: 240,
          label: speed.round().toString(),
          onChanged: (value) => setState(() => speed = value),
        ),
        DropdownButtonFormField<int>(
          initialValue: contrast,
          decoration: const InputDecoration(labelText: 'Kontrast'),
          isExpanded: true,
          items: const [
            DropdownMenuItem(value: 0, child: Text('Oq matn / qora fon')),
            DropdownMenuItem(value: 1, child: Text('Qora matn / oq fon')),
            DropdownMenuItem(value: 2, child: Text('Sariq matn / qora fon')),
          ],
          onChanged: (value) {
            if (value != null) setState(() => contrast = value);
          },
        ),
        const SizedBox(height: 22),
        FilledButton.icon(
          key: const ValueKey('open-prompter'),
          onPressed: text.text.trim().isEmpty
              ? null
              : () {
                  FocusScope.of(context).unfocus();
                  openPage(
                    context,
                    PromptScreen(
                      text: text.text.trim(),
                      recorder: recorder,
                      settings: PromptSettings(
                        direction: direction,
                        fontSize: fontSize,
                        speed: speed,
                        contrast: contrast,
                      ),
                    ),
                  );
                },
          icon: const Icon(Icons.fullscreen),
          label: const Text('Suflyorni ochish'),
        ),
        const SizedBox(height: 12),
        if (!recorder.available)
          const Text(
            'Brauzerda matn suflyori ishlaydi. Lokal audio yozish Android/iOS ilovasida mavjud.',
          ),
      ],
    ),
  );
}

class PromptScreen extends StatefulWidget {
  final String text;
  final PromptSettings settings;
  final VoiceRecorder recorder;
  final Future<void> Function(bool)? keepAwake;
  const PromptScreen({
    super.key,
    required this.text,
    required this.settings,
    required this.recorder,
    this.keepAwake,
  });
  @override
  State<PromptScreen> createState() => _PromptScreenState();
}

class _PromptScreenState extends State<PromptScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final scroll = ScrollController();
  late final Ticker ticker;
  late double speed = widget.settings.speed,
      fontSize = widget.settings.fontSize;
  double fontLimit = 400;
  bool playing = false,
      initialized = false,
      dragging = false,
      exiting = false,
      leaving = false;
  Duration lastFrame = Duration.zero, activeTime = Duration.zero;
  JourneyController? journey;
  final activityId = DateTime.now().microsecondsSinceEpoch.toString();
  String? screenWarning;
  Future<void> _awake(bool value) async {
    try {
      await (widget.keepAwake?.call(value) ??
          WakelockPlus.toggle(enable: value));
    } catch (_) {
      if (mounted && value) {
        setState(
          () => screenWarning = 'Ekranni uyg‘oq tutish yoqilmadi. Qurilma sozlamasini tekshiring.',
        );
      }
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ticker = createTicker(_tick);
    unawaited(_awake(true));
    unawaited(
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky),
    );
  }

  void _tick(Duration timestamp) {
    final elapsed = timestamp - lastFrame;
    lastFrame = timestamp;
    if (elapsed <= Duration.zero) return;
    if (!scroll.hasClients || !initialized || dragging) return;
    final next = advancePrompt(
      scroll.offset,
      scroll.position.maxScrollExtent,
      speed,
      widget.settings.direction,
      elapsed,
    );
    if (next == scroll.offset) {
      _pause();
      return;
    }
    activeTime += elapsed > const Duration(milliseconds: 100)
        ? const Duration(milliseconds: 100)
        : elapsed;
    scroll.jumpTo(next);
  }

  void _pause() {
    ticker.stop();
    lastFrame = Duration.zero;
    if (mounted) setState(() => playing = false);
  }

  void _toggle() {
    if (playing) {
      _pause();
      return;
    }
    if (!initialized) return;
    lastFrame = Duration.zero;
    setState(() => playing = true);
    ticker.start();
  }

  void _seek(int seconds) {
    if (!scroll.hasClients) return;
    scroll.jumpTo(
      seekPrompt(
        scroll.offset,
        scroll.position.maxScrollExtent,
        speed,
        widget.settings.direction,
        seconds,
      ),
    );
  }

  void _font(double value) {
    final fraction = scroll.hasClients && scroll.position.maxScrollExtent > 0
        ? scroll.offset / scroll.position.maxScrollExtent
        : 0.0;
    setState(() => fontSize = value);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && scroll.hasClients) {
        scroll.jumpTo(fraction * scroll.position.maxScrollExtent);
      }
    });
  }

  Future<void> _exit() async {
    if (exiting || leaving) return;
    exiting = true;
    _pause();
    if (widget.recorder.busy) {
      notice(context, 'Yozuv yakunlanishini kuting.');
      exiting = false;
      return;
    }
    if (widget.recorder.recording) {
      final stop = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Yozuv davom etmoqda'),
          content: const Text(
            'Yozuv to‘xtatilib lokal xotirada saqlanadi. Matnni tahrirlash sahifasiga qaytasiz.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Davom etish'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('To‘xtatib chiqish'),
            ),
          ],
        ),
      );
      if (stop != true) {
        exiting = false;
        return;
      }
      await widget.recorder.stop();
      if (!mounted) return;
      if (widget.recorder.recording) {
        notice(context, 'Yozuv hali to‘xtamadi. Qayta urinib ko‘ring.');
        exiting = false;
        return;
      }
    }
    if (!mounted) return;
    setState(() => leaving = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.pop(context);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_awake(true));
    } else {
      _pause();
      unawaited(_awake(false));
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    journey = JourneyScope.of(context);
  }

  @override
  void dispose() {
    if (activeTime.inSeconds > 0) {
      journey?.capture(
        JourneyAction.teleprompterCompleted,
        'teleprompter',
        identity: activityId,
        counters: {'seconds': activeTime.inSeconds},
      );
    }
    WidgetsBinding.instance.removeObserver(this);
    ticker.dispose();
    scroll.dispose();
    unawaited(_awake(false));
    unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bg = widget.settings.background, fg = widget.settings.foreground;
    final vertical = widget.settings.direction.axis == Axis.vertical;
    return PopScope(
      canPop: leaving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_exit());
      },
      child: Scaffold(
        backgroundColor: bg,
        body: SafeArea(
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: 'Matnni tahrirlash',
                    onPressed: _exit,
                    icon: Icon(Icons.arrow_back, color: fg),
                  ),
                  Expanded(
                    child: Text('Suflyor', style: TextStyle(color: fg)),
                  ),
                  IconButton(
                    tooltip: 'Lokal yozuvlar',
                    onPressed: () async {
                      _pause();
                      await showVoiceLibrary(context, widget.recorder);
                    },
                    icon: Icon(Icons.library_music_outlined, color: fg),
                  ),
                ],
              ),
              if (screenWarning != null)
                Text(screenWarning!, style: TextStyle(color: fg)),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) {
                    final maxFont = math.max(
                      32.0,
                      math.min(
                        400.0,
                        math.min(box.maxWidth * .85, box.maxHeight / 1.5),
                      ),
                    );
                    final actualFont = fontSize.clamp(16.0, maxFont);
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (!mounted || !scroll.hasClients) return;
                      if ((fontLimit - maxFont).abs() > .5) {
                        setState(() {
                          fontLimit = maxFont;
                          fontSize = fontSize.clamp(16.0, maxFont);
                        });
                      }
                      if (initialized) return;
                      scroll.jumpTo(
                        widget.settings.direction.sign > 0
                            ? 0
                            : scroll.position.maxScrollExtent,
                      );
                      initialized = true;
                    });
                    return Listener(
                      onPointerDown: (_) => dragging = true,
                      onPointerUp: (_) => dragging = false,
                      onPointerCancel: (_) => dragging = false,
                      child: SingleChildScrollView(
                        key: const ValueKey('prompt-scroll'),
                        controller: scroll,
                        scrollDirection: widget.settings.direction.axis,
                        physics: const ClampingScrollPhysics(),
                        padding: vertical
                            ? EdgeInsets.symmetric(
                                vertical: box.maxHeight * .55,
                                horizontal: 20,
                              )
                            : EdgeInsets.symmetric(
                                horizontal: box.maxWidth * .7,
                                vertical: 8,
                              ),
                        child: Text(
                          vertical
                              ? widget.text
                              : widget.text.replaceAll(
                                  RegExp(r'[\r\n\t]+'),
                                  ' ',
                                ),
                          key: const ValueKey('prompt-text'),
                          softWrap: vertical,
                          textScaler: TextScaler.noScaling,
                          style: TextStyle(
                            fontSize: actualFont,
                            height: 1.4,
                            color: fg,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              Material(
                color: bg,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 2,
                        children: [
                          IconButton(
                            tooltip: '5 soniya ortga',
                            onPressed: () => _seek(-5),
                            icon: Icon(Icons.replay_5, color: fg),
                          ),
                          IconButton(
                            tooltip: playing ? 'Pauza' : 'Boshlash',
                            onPressed: _toggle,
                            icon: Icon(
                              playing
                                  ? Icons.pause_circle_filled
                                  : Icons.play_circle_filled,
                              color: fg,
                              size: 40,
                            ),
                          ),
                          IconButton(
                            tooltip: '5 soniya oldinga',
                            onPressed: () => _seek(5),
                            icon: Icon(Icons.forward_5, color: fg),
                          ),
                          IconButton(
                            tooltip: 'Tezlikni kamaytirish',
                            onPressed: () => setState(
                              () => speed = math.max(10, speed - 10),
                            ),
                            icon: Icon(Icons.remove, color: fg),
                          ),
                          Text(
                            '${speed.round()} px/s',
                            style: TextStyle(color: fg),
                          ),
                          IconButton(
                            tooltip: 'Tezlikni oshirish',
                            onPressed: () => setState(
                              () => speed = math.min(240, speed + 10),
                            ),
                            icon: Icon(Icons.add, color: fg),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          Text('Aa', style: TextStyle(color: fg)),
                          Expanded(
                            child: Slider(
                              key: const ValueKey('live-font'),
                              min: 16,
                              max: fontLimit,
                              value: fontSize.clamp(16, fontLimit),
                              label: fontSize.round().toString(),
                              onChanged: _font,
                            ),
                          ),
                          ListenableBuilder(
                            listenable: widget.recorder,
                            builder: (_, _) => Tooltip(
                              message: widget.recorder.recording
                                  ? 'Yozishni to‘xtatish'
                                  : 'Ovoz yozish',
                              child: FilledButton.icon(
                                key: const ValueKey('record-toggle'),
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xFFB31636),
                                  foregroundColor: Colors.white,
                                ),
                                onPressed:
                                    !widget.recorder.available ||
                                        widget.recorder.busy
                                    ? null
                                    : () async {
                                        if (widget.recorder.recording) {
                                          await widget.recorder.stop();
                                        } else {
                                          await widget.recorder.start();
                                        }
                                      },
                                icon: Icon(
                                  widget.recorder.recording
                                      ? Icons.stop
                                      : Icons.mic,
                                ),
                                label: Text(
                                  widget.recorder.busy
                                      ? '…'
                                      : widget.recorder.recording
                                      ? voiceTime(widget.recorder.elapsed)
                                      : 'Yozish',
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      ListenableBuilder(
                        listenable: widget.recorder,
                        builder: (_, _) => widget.recorder.error == null
                            ? Text(
                                'Audio ixtiyoriy • 10 daqiqagacha',
                                style: TextStyle(color: fg, fontSize: 12),
                              )
                            : Text(
                                widget.recorder.error!,
                                style: TextStyle(color: fg, fontSize: 12),
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
