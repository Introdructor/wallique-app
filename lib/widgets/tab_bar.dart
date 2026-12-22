import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:wallique/utils/motion.dart';
import 'package:wallique/widgets/sliding_segments.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:wallique/widgets/glass.dart';

/// Glass tab bar whose highlight follows the pages as they slide.
/// Dragging across it moves the pages along with the finger.
class FloatingTabBar extends StatefulWidget {
  final PageController controller;
  final ValueChanged<int> onTap;

  const FloatingTabBar(
      {Key? key, required this.controller, required this.onTap})
      : super(key: key);

  @override
  State<FloatingTabBar> createState() => _FloatingTabBarState();
}

class _FloatingTabBarState extends State<FloatingTabBar> {
  Drag? _drag;

  PageController get controller => widget.controller;

  void _follow(Offset finger, Offset global, double width) {
    final drag = _drag;
    if (drag == null) return;
    final position = controller.position;
    final page = (finger.dx / width * _tabs.length - 0.5)
        .clamp(0.0, _tabs.length - 1.0);
    final move = position.pixels - page * position.viewportDimension;
    drag.update(DragUpdateDetails(
        globalPosition: global, delta: Offset(move, 0), primaryDelta: move));
  }

  void _release() {
    // no fling: settle on the nearest page
    _drag?.end(DragEndDetails(primaryVelocity: 0));
    if (mounted) setState(() => _drag = null);
  }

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
        child: LayoutBuilder(
          builder: (context, box) => GestureDetector(
            onHorizontalDragStart: (d) {
              if (!controller.hasClients) return;
              setState(() => _drag = controller.position.drag(
                  DragStartDetails(globalPosition: d.globalPosition),
                  () => _drag = null));
              _follow(d.localPosition, d.globalPosition, box.maxWidth);
            },
            onHorizontalDragUpdate: (d) =>
                _follow(d.localPosition, d.globalPosition, box.maxWidth),
            onHorizontalDragEnd: (_) => _release(),
            onHorizontalDragCancel: _release,
            child: SizedBox(
          height: 56,
          child: AnimatedBuilder(
            animation: controller,
            builder: (context, _) {
              final page = controller.hasClients &&
                      controller.position.haveDimensions
                  ? controller.page ?? 0
                  : 0.0;
              final stretch = stretchAt(page);
              return Stack(clipBehavior: Clip.none, children: [
                Align(
                  alignment: Alignment(page / 1.5 - 1, 0),
                  child: FractionallySizedBox(
                    // stretches like liquid on the way
                    widthFactor: 0.25 * (1 + 0.10 * stretch),
                    heightFactor: 1 - 0.10 * stretch,
                    child: GlassBubble(radius: 28, pressed: _drag != null),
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
        onTap: () => widget.onTap(i),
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
