import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:walpixapp/widgets/glass.dart';

/// Glass tab bar whose highlight follows the pages as they slide.
class FloatingTabBar extends StatelessWidget {
  final PageController controller;
  final ValueChanged<int> onTap;

  const FloatingTabBar(
      {Key? key, required this.controller, required this.onTap})
      : super(key: key);

  static const _tabs = [
    (FontAwesomeIcons.home, 'Home'),
    (FontAwesomeIcons.thLarge, 'Categories'),
    (FontAwesomeIcons.solidCompass, 'Explore'),
    (FontAwesomeIcons.solidHeart, 'Saved'),
  ];

  @override
  Widget build(BuildContext context) {
    return Glass(
      radius: BorderRadius.circular(34),
      child: Padding(
        padding: const EdgeInsets.all(5),
        child: SizedBox(
          height: 56,
          child: AnimatedBuilder(
            animation: controller,
            builder: (context, _) {
              final page = controller.hasClients &&
                      controller.position.haveDimensions
                  ? controller.page ?? 0
                  : 0.0;
              return Stack(children: [
                Align(
                  alignment: Alignment(page / 1.5 - 1, 0),
                  child: FractionallySizedBox(
                    widthFactor: 0.25,
                    heightFactor: 1,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.onSurface.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(28),
                      ),
                    ),
                  ),
                ),
                Row(children: [
                  for (var i = 0; i < _tabs.length; i++) _item(context, i, page),
                ]),
              ]);
            },
          ),
        ),
      ),
    );
  }

  Widget _item(BuildContext context, int i, double page) {
    final selected = (1 - (page - i).abs()).clamp(0.0, 1.0).toDouble();
    final color = Color.lerp(Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
        Theme.of(context).colorScheme.primary, selected)!;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onTap(i),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Transform.scale(
                scale: 1 + 0.12 * selected,
                child: Icon(_tabs[i].$1, size: 19, color: color)),
            const SizedBox(height: 5),
            Text(_tabs[i].$2,
                maxLines: 1,
                textScaler: TextScaler.noScaling,
                style: TextStyle(
                    color: color, fontSize: 11, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}
