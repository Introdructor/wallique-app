import 'dart:math';

import 'package:flutter/material.dart';
import 'package:wallique/utils/motion.dart';

/// Slides [panel] in from the left, over [child] that steps back a little, and
/// all the way out again. It can also be dragged.
class SidePanel extends StatefulWidget {
  final Widget panel;
  final Widget child;
  const SidePanel({super.key, required this.panel, required this.child});

  /// How far it goes, so that even its shadow leaves the screen.
  static const way = 372.0;
  static const width = 328.0;

  static SidePanelState? of(BuildContext context) =>
      context.findAncestorStateOfType<SidePanelState>();

  @override
  State<SidePanel> createState() => SidePanelState();
}

class SidePanelState extends State<SidePanel>
    with SingleTickerProviderStateMixin {
  late final _at = Chaser(this, 0);
  bool _open = false;

  bool get isOpen => _open;

  void open() => _go(true);
  void close() => _go(false);

  void _go(bool open) {
    if (!mounted) return;
    if (open != _open) setState(() => _open = open);
    final to = open ? 1.0 : 0.0;
    MediaQuery.disableAnimationsOf(context)
        ? _at.jump(to)
        : _at.chase(to, Springs.panel);
  }

  void _drag(DragUpdateDetails d) => _at.jump(
      (_at.value + d.delta.dx / SidePanel.way).clamp(0.0, 1.0).toDouble());

  // goes on as fast as the finger was
  void _drop(DragEndDetails d) {
    final speed = (d.primaryVelocity ?? 0) / SidePanel.way;
    _at.velocity = speed;
    _go(speed.abs() > 1 ? speed > 0 : _at.value > (_open ? 0.6 : 0.4));
  }

  @override
  void dispose() {
    _at.dispose();
    super.dispose();
  }

  Widget _draggable({Widget? child}) => GestureDetector(
        behavior: HitTestBehavior.translucent,
        excludeFromSemantics: true,
        onHorizontalDragStart: (_) => _at.jump(_at.value),
        onHorizontalDragUpdate: _drag,
        onHorizontalDragEnd: _drop,
        onHorizontalDragCancel: () => _go(_open),
        child: child,
      );

  @override
  Widget build(BuildContext context) {
    final panel = _draggable(child: widget.panel);
    return AnimatedBuilder(
      animation: _at,
      child: ExcludeSemantics(
          excluding: _open, child: RepaintBoundary(child: widget.child)),
      builder: (context, child) {
        final at = max(0.0, _at.value), on = min(1.0, at);
        final size = 1 - 0.05 * on;
        final seen = _open || at > 0;
        return Stack(fit: StackFit.expand, children: [
          Transform(
              alignment: Alignment.center,
              transform: Matrix4.diagonal3Values(size, size, 1)
                ..setTranslationRaw(16 * on, 0, 0),
              child: child),
          // from the edge of the screen
          Positioned(
              left: 0, top: 0, bottom: 0, width: 20, child: _draggable()),
          if (seen)
            IgnorePointer(
              ignoring: !_open,
              child: Semantics(
                label: 'Close the menu',
                button: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: close,
                  child: ColoredBox(color: Colors.black.withOpacity(0.5 * on)),
                ),
              ),
            ),
          if (seen)
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: SidePanel.width,
              child: Transform.translate(
                  offset: Offset((at - 1) * SidePanel.way, 0), child: panel),
            ),
        ]);
      },
    );
  }
}
