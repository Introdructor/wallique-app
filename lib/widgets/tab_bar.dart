import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:wallique/utils/motion.dart';
import 'package:wallique/widgets/glass.dart';
import 'package:wallique/widgets/sliding_segments.dart';
import 'package:wallique/widgets/tab_icon.dart';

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

class _FloatingTabBarState extends State<FloatingTabBar>
    with TickerProviderStateMixin {
  static const _tabs = [
    (TabShape.home, 'Home'),
    (TabShape.categories, 'Categories'),
    (TabShape.explore, 'Explore'),
    (TabShape.saved, 'Saved'),
  ];

  Drag? _drag;
  late final AnimationController _move; // the little move of the reached icon
  late final AnimationController _ring; // the glow that spreads from a tap
  late int _reached = controller.initialPage;
  int? _target; // tapped tab, so that those on the way stay quiet
  double _ringX = 0;

  PageController get controller => widget.controller;

  double get _page =>
      controller.hasClients && controller.position.haveDimensions
          ? controller.page ?? 0
          : controller.initialPage.toDouble();

  @override
  void initState() {
    super.initState();
    _move = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1000), value: 1);
    _ring = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600), value: 1);
    controller.addListener(_follow);
  }

  @override
  void dispose() {
    controller.removeListener(_follow);
    _move.dispose();
    _ring.dispose();
    super.dispose();
  }

  void _follow() {
    final near = _page.round();
    if (near == _reached) return;
    if (_target != null && near != _target) return;
    _target = null;
    _reached = near;
    _move.forward(from: 0);
  }

  void _tapped(int i, double width) {
    _target = i == _reached ? null : i;
    _ringX = (i + 0.5) * width / _tabs.length;
    _ring.forward(from: 0);
    if (i == _reached) _move.forward(from: 0);
    widget.onTap(i);
    // a swipe can interrupt the way there, so do not wait for ever
    Future.delayed(const Duration(milliseconds: 650), () {
      if (!mounted) return;
      _target = null;
      _follow();
    });
  }

  void _pull(Offset finger, Offset global, double width) {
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

  @override
  Widget build(BuildContext context) {
    return Stack(clipBehavior: Clip.none, children: [
      // on its own below the tabs, as it would cut off the glow of the bubble
      Positioned.fill(
        child: Glass(
            radius: BorderRadius.circular(26), child: const SizedBox.expand()),
      ),
      Padding(
        padding: const EdgeInsets.all(4),
        child: LayoutBuilder(
          builder: (context, box) => GestureDetector(
            onHorizontalDragStart: (d) {
              if (!controller.hasClients) return;
              _target = null;
              setState(() => _drag = controller.position.drag(
                  DragStartDetails(globalPosition: d.globalPosition),
                  () => _drag = null));
              _pull(d.localPosition, d.globalPosition, box.maxWidth);
            },
            onHorizontalDragUpdate: (d) =>
                _pull(d.localPosition, d.globalPosition, box.maxWidth),
            onHorizontalDragEnd: (_) => _release(),
            onHorizontalDragCancel: _release,
            child: SizedBox(
              height: 44,
              child: AnimatedBuilder(
                animation: Listenable.merge([controller, _move, _ring]),
                builder: (context, _) => _content(box.maxWidth),
              ),
            ),
          ),
        ),
      ),
    ]);
  }

  Widget _content(double width) {
    final page = _page;
    final stretch = stretchAt(page);
    return Stack(clipBehavior: Clip.none, children: [
      Align(
        alignment: Alignment(page / 1.5 - 1, 0),
        child: FractionallySizedBox(
          // stretches like liquid on the way
          widthFactor: 0.25 * (1 + 0.10 * stretch),
          heightFactor: 1 - 0.10 * stretch,
          child: GlassBubble(radius: 22, pressed: _drag != null, glow: true),
        ),
      ),
      if (_ring.isAnimating)
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: _RingPainter(
                  at: _ringX,
                  grown: _ring.value,
                  bubble: page,
                  color: Theme.of(context).colorScheme.primary),
            ),
          ),
        ),
      Row(children: [
        for (var i = 0; i < _tabs.length; i++) _item(i, page, width),
      ]),
    ]);
  }

  Widget _item(int i, double page, double width) {
    final fill = (1 - (page - i).abs()).clamp(0.0, 1.0).toDouble();
    // the bar has no words, so a long press or a screen reader gives the name
    return Expanded(
      child: Tooltip(
        message: _tabs[i].$2,
        excludeFromSemantics: true,
        child: Semantics(
          button: true,
          selected: fill > 0.5,
          label: _tabs[i].$2,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _tapped(i, width),
            child: Center(
              child: TabIcon(
                shape: _tabs[i].$1,
                fill: fill,
                move: i == _reached && _move.isAnimating ? _move.value : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Soft ring that spreads from the finger, inside the highlight only.
class _RingPainter extends CustomPainter {
  final double at;
  final double grown;
  final double bubble;
  final Color color;
  const _RingPainter(
      {required this.at,
      required this.grown,
      required this.bubble,
      required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final tab = size.width / 4;
    canvas.clipRRect(RRect.fromRectAndRadius(
        Rect.fromLTWH(bubble * tab, 0, tab, size.height),
        Radius.circular(size.height / 2)));
    final centre = Offset(at, size.height / 2);
    final radius = max(1.0, grown * 65);
    canvas.drawCircle(
        centre,
        radius,
        Paint()
          ..shader = RadialGradient(
            colors: [
              color.withOpacity(0),
              Color.lerp(color, Colors.white, 0.4)!
                  .withOpacity(0.7 * (1 - grown)),
              color.withOpacity(0),
            ],
            stops: const [0.45, 0.88, 1],
          ).createShader(Rect.fromCircle(center: centre, radius: radius)));
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.grown != grown || old.bubble != bubble || old.color != color;
}
