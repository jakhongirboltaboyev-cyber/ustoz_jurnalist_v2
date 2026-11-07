import 'package:flutter/material.dart';

import '../ui/design.dart';

/// Offline Flutter adaptation of the user's original SVG, no remote fonts.
class BrandIntro extends StatefulWidget {
  final VoidCallback onDone;
  const BrandIntro({super.key, required this.onDone});
  @override
  State<BrandIntro> createState() => _BrandIntroState();
}

class _BrandIntroState extends State<BrandIntro>
    with SingleTickerProviderStateMixin {
  late final animation =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 950),
      )..addStatusListener((s) {
        if (s == AnimationStatus.completed && mounted) widget.onDone();
      });
  bool started = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!started) {
      started = true;
      if (MediaQuery.disableAnimationsOf(context)) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) widget.onDone();
        });
      } else {
        animation.forward();
      }
    }
  }

  @override
  void dispose() {
    animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.white,
    body: Center(
      child: AnimatedBuilder(
        animation: animation,
        builder: (context, _) => Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Transform.scale(
                scale:
                    1 +
                    5 *
                        (1 -
                            Curves.easeOutCubic.transform(
                              (animation.value / .65).clamp(0, 1),
                            )),
                child: const SizedBox(
                  width: 150,
                  height: 170,
                  child: CustomPaint(painter: BrandMarkPainter()),
                ),
              ),
              const SizedBox(height: 20),
              Opacity(
                opacity: ((animation.value - .5) / .3).clamp(0, 1),
                child: const Text(
                  'Ustoz jurnalist',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                    color: Palette.ink,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Opacity(
                opacity: ((animation.value - .7) / .3).clamp(0, 1),
                child: const Text(
                  'Yana bir qadam.',
                  style: TextStyle(fontSize: 18, color: Palette.blue),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class BrandMarkPainter extends CustomPainter {
  const BrandMarkPainter();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 352, size.height / 384);
    canvas.translate(-460, -128);
    final blue = Path()
      ..moveTo(615, 268)
      ..cubicTo(530, 295, 460, 340, 460, 405)
      ..lineTo(460, 512)
      ..lineTo(560, 478)
      ..cubicTo(600, 465, 615, 440, 615, 395)
      ..close();
    final red = Path()
      ..moveTo(812, 128)
      ..lineTo(710, 160)
      ..cubicTo(665, 175, 640, 200, 640, 240)
      ..lineTo(640, 381)
      ..lineTo(740, 345)
      ..cubicTo(790, 325, 812, 290, 812, 245)
      ..close();
    canvas.drawPath(blue, Paint()..color = const Color(0xff0a2a6b));
    canvas.drawPath(red, Paint()..color = const Color(0xffe31528));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
