import 'dart:ui';

import 'package:flutter/material.dart';

/// Day, night and system as icons, plus the Material You switch, on glass.
class AppearancePanel extends StatelessWidget {
  final ThemeMode mode;
  final bool materialYou;
  final ValueChanged<ThemeMode> onMode;
  final ValueChanged<bool> onMaterialYou;

  const AppearancePanel(
      {Key? key,
      required this.mode,
      required this.materialYou,
      required this.onMode,
      required this.onMaterialYou})
      : super(key: key);

  static const _choices = [
    (ThemeMode.light, Icons.light_mode_rounded, 'Day'),
    (ThemeMode.dark, Icons.dark_mode_rounded, 'Night'),
    (ThemeMode.system, Icons.brightness_auto_rounded, 'Auto'),
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final index = _choices.indexWhere((c) => c.$1 == mode);

    Widget frosted(Widget child) => ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: scheme.onSurface.withOpacity(0.06),
                borderRadius: BorderRadius.circular(28),
                border:
                    Border.all(color: scheme.onSurface.withOpacity(0.14)),
              ),
              child: child,
            ),
          ),
        );

    return Column(children: [
      frosted(Padding(
        padding: const EdgeInsets.all(5),
        child: SizedBox(
          height: 46,
          child: Stack(children: [
            AnimatedAlign(
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutCubic,
              alignment: Alignment(index - 1.0, 0),
              child: FractionallySizedBox(
                widthFactor: 1 / 3,
                heightFactor: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                      color: scheme.primary,
                      borderRadius: BorderRadius.circular(23)),
                ),
              ),
            ),
            Positioned.fill(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (value, icon, label) in _choices)
                    Expanded(
                      child: Semantics(
                        button: true,
                        selected: value == mode,
                        label: label,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => onMode(value),
                          child: Icon(icon,
                              size: 22,
                              color: value == mode
                                  ? scheme.onPrimary
                                  : scheme.onSurface),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ]),
        ),
      )),
      const SizedBox(height: 10),
      frosted(Padding(
        padding: const EdgeInsets.fromLTRB(18, 4, 10, 4),
        child: Row(children: [
          Icon(Icons.color_lens_outlined, size: 20, color: scheme.onSurface),
          const SizedBox(width: 12),
          const Expanded(
              child: Text('Material You', style: TextStyle(fontSize: 14))),
          Switch(value: materialYou, onChanged: onMaterialYou),
        ]),
      )),
    ]);
  }
}
