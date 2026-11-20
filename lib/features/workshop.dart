import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../ui/design.dart';

enum WorkshopService {
  analysis('Tahlilchi', Icons.spellcheck_rounded, Palette.red),
  translation('O‘girish', Icons.translate_rounded, Palette.blue),
  teleprompter('Suflyor', Icons.subtitles_outlined, Palette.green),
  pr('PR Ustasi', Icons.campaign_rounded, Color(0xFF4F46E5));

  final String label;
  final IconData icon;
  final Color color;
  const WorkshopService(this.label, this.icon, this.color);
}

class WorkshopQuickServices extends StatelessWidget {
  final VoidCallback onWorkshop, onCourses, onCv;
  const WorkshopQuickServices({
    super.key,
    required this.onWorkshop,
    required this.onCourses,
    required this.onCv,
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final size = ((constraints.maxWidth - 24) / 3 - 12).clamp(48.0, 96.0);
      return IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: _Shortcut(
                key: const ValueKey('home-workshop'),
                label: 'Ustaxona',
                onTap: onWorkshop,
                glyph: SizedBox.square(
                  dimension: size,
                  child: const WorkshopFolderPreview(),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _Shortcut(
                key: const ValueKey('home-courses'),
                label: 'Kurslar',
                onTap: onCourses,
                glyph: _Glyph(
                  icon: Icons.menu_book_rounded,
                  color: Palette.blue,
                  size: size,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _Shortcut(
                key: const ValueKey('home-cv'),
                label: 'CV',
                onTap: onCv,
                glyph: _Glyph(
                  icon: Icons.description_rounded,
                  color: Palette.green,
                  size: size,
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

/// A real 2×2 widget grid, with four service icons.
class WorkshopFolderPreview extends StatelessWidget {
  const WorkshopFolderPreview({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Ichida Tahlilchi, O‘girish, Suflyor va PR Ustasi',
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xE6FFFFFF), Color(0xBFDDE8F6)],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFCFDBEC)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(9),
        child: Column(
          children: [
            for (final row in [
              [WorkshopService.analysis, WorkshopService.translation],
              [WorkshopService.teleprompter, WorkshopService.pr],
            ]) ...[
              if (row.first == WorkshopService.teleprompter)
                const SizedBox(height: 5),
              Expanded(
                child: Row(
                  children: [
                    for (final (index, service) in row.indexed) ...[
                      if (index == 1) const SizedBox(width: 5),
                      Expanded(
                        child: service == null
                            ? const SizedBox.shrink()
                            : LayoutBuilder(
                                builder: (_, box) => Center(
                                  child: _Glyph(
                                    key: ValueKey('mini-${service.name}'),
                                    icon: service.icon,
                                    color: service.color,
                                    size: box.biggest.shortestSide,
                                    mini: true,
                                  ),
                                ),
                              ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

class WorkshopServiceTile extends StatelessWidget {
  final WorkshopService service;
  final VoidCallback onTap;
  final double iconSize;
  const WorkshopServiceTile({
    super.key,
    required this.service,
    required this.onTap,
    this.iconSize = 72,
  });

  @override
  Widget build(BuildContext context) => _Shortcut(
    label: service.label,
    onTap: onTap,
    glyph: _Glyph(icon: service.icon, color: service.color, size: iconSize),
  );
}

class WorkshopFolderOverlay extends StatelessWidget {
  const WorkshopFolderOverlay({super.key});

  static Future<WorkshopService?> show(BuildContext context) =>
      showGeneralDialog<WorkshopService>(
        context: context,
        barrierDismissible: true,
        barrierLabel: 'Ustaxonani yopish',
        barrierColor: Palette.ink.withValues(alpha: .16),
        transitionDuration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 240),
        pageBuilder: (_, _, _) => const WorkshopFolderOverlay(),
        transitionBuilder: (context, animation, secondaryAnimation, child) {
          final curve = animation.drive(CurveTween(curve: Curves.easeOutCubic));
          return FadeTransition(
            opacity: curve,
            child: Stack(
              children: [
                Positioned.fill(
                  child: IgnorePointer(
                    child: ClipRect(
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                        child: const SizedBox.expand(),
                      ),
                    ),
                  ),
                ),
                ScaleTransition(
                  scale: Tween<double>(begin: .82, end: 1).animate(curve),
                  child: child,
                ),
              ],
            ),
          );
        },
      );

  @override
  Widget build(BuildContext context) => Shortcuts(
    shortcuts: const {
      SingleActivator(LogicalKeyboardKey.escape): DismissIntent(),
    },
    child: Actions(
      actions: {
        DismissIntent: CallbackAction<DismissIntent>(
          onInvoke: (_) {
            Navigator.of(context).pop();
            return null;
          },
        ),
      },
      child: Dialog(
        backgroundColor: const Color(0xFFF4F7FC),
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Ustaxona',
                        style: TextStyle(
                          color: Palette.ink,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      autofocus: true,
                      tooltip: 'Ustaxonani yopish',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                LayoutBuilder(
                  builder: (context, box) {
                    final enlarged =
                        MediaQuery.textScalerOf(context).scale(14) > 21;
                    final columns = enlarged && box.maxWidth < 360 ? 2 : 3;
                    final width = (box.maxWidth - 12 * (columns - 1)) / columns;
                    return Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        for (final service in WorkshopService.values)
                          SizedBox(
                            width: width,
                            child: WorkshopServiceTile(
                              key: ValueKey('workshop-${service.name}'),
                              service: service,
                              iconSize: (width - 12).clamp(48, 80),
                              onTap: () => Navigator.of(context).pop(service),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _Shortcut extends StatelessWidget {
  final String label;
  final Widget glyph;
  final VoidCallback onTap;
  const _Shortcut({
    super.key,
    required this.label,
    required this.glyph,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    borderRadius: BorderRadius.circular(22),
    child: InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ExcludeSemantics(child: glyph),
            const SizedBox(height: 10),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Palette.ink,
                fontSize: 14,
                height: 1.3,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _Glyph extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;
  final bool mini;
  const _Glyph({
    super.key,
    required this.icon,
    required this.color,
    required this.size,
    this.mini = false,
  });

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color.lerp(color, Colors.white, .91)!,
          Color.lerp(color, Colors.white, .78)!,
        ],
      ),
      borderRadius: BorderRadius.circular(mini ? 8 : 22),
      border: Border.all(color: color.withValues(alpha: .08)),
    ),
    child: Icon(icon, color: color, size: size * (mini ? .68 : .48)),
  );
}
