import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:wallique/utils/haptics.dart';
import 'package:wallique/utils/motion.dart';
import 'package:wallique/widgets/glide.dart';

/// Where the highlight is on a bar of [size] with [count] places. It stretches
/// like liquid on the way. When it bounces at either end it squeezes against
/// the edge instead of leaving the bar.
Rect highlightAt(double position, int count, Size size) {
  final last = count - 1.0;
  final inside = position.clamp(0.0, last).toDouble();
  final middle = inside + (position - inside) * 0.5 + 0.5;
  final stretch = 0.10 * stretchAt(position);
  final half = (1 + stretch) / 2;
  final place = size.width / count;
  return Rect.fromLTRB(
      max(0.0, middle - half) * place,
      size.height * stretch / 2,
      min(count.toDouble(), middle + half) * place,
      size.height * (1 - stretch / 2));
}

/// Tinted glass highlight used by the sliding pills. What lies behind it is
/// frosted already, so it needs no blur of its own, which would be slow.
class GlassBubble extends StatelessWidget {
  final double radius;
  final bool pressed;

  /// A clearer halo and tint in the accent colour. The halo reaches outside,
  /// so nothing around the bubble may cut it off.
  final bool glow;
  const GlassBubble(
      {Key? key, required this.radius, this.pressed = false, this.glow = false})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = scheme.brightness == Brightness.dark;
    final corners = BorderRadius.circular(radius);
    return SpringTo(
      value: pressed ? 1.03 : 1, // lifts a little, within the bar's padding
      builder: (_, scale, child) =>
          Transform.scale(scale: min(scale, 1.045), child: child),
      child: DecoratedBox(
        decoration: BoxDecoration(borderRadius: corners, boxShadow: [
          BoxShadow(
              color: scheme.primary.withOpacity(!glow
                  ? 0.16
                  : dark
                      ? 0.25
                      : 0.34),
              blurRadius: 12,
              blurStyle: BlurStyle.outer),
        ]),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: corners,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: glow
                  ? [
                      Colors.white.withOpacity(dark ? 0.20 : 1),
                      dark
                          ? scheme.primary.withOpacity(0.18)
                          : Color.lerp(Colors.white, scheme.primary, 0.26)!,
                    ]
                  : [
                      Color.alphaBlend(
                          Colors.white.withOpacity(dark ? 0.14 : 0.60),
                          scheme.primary.withOpacity(0.22)),
                      scheme.primary.withOpacity(0.14),
                    ],
            ),
            border: Border.all(
                color: Colors.white.withOpacity(dark ? 0.24 : 0.85)),
          ),
        ),
      ),
    );
  }
}

/// Segmented pill: tap a segment, or drag the highlight and let go. The
/// highlight is drawn out by its speed, bounces when it arrives and never
/// leaves the bar.
class SlidingSegments extends StatefulWidget {
  final int count;
  final int selected;
  final ValueChanged<int> onSelect;
  final List<String> labels; // for screen readers
  /// [amount] is 1 under the highlight and 0 away from it.
  final Widget Function(BuildContext context, int index, double amount)
      itemBuilder;
  final double height;

  const SlidingSegments(
      {Key? key,
      required this.count,
      required this.selected,
      required this.onSelect,
      required this.labels,
      required this.itemBuilder,
      this.height = 46})
      : super(key: key);

  @override
  State<SlidingSegments> createState() => _SlidingSegmentsState();
}

class _SlidingSegmentsState extends State<SlidingSegments>
    with SingleTickerProviderStateMixin {
  late final Chaser _at;
  late int _aim = widget.selected; // where the highlight is, or is going
  bool _held = false;
  Timer? _check;

  @override
  void initState() {
    super.initState();
    _at = Chaser(this, widget.selected.toDouble());
  }

  @override
  void didUpdateWidget(SlidingSegments old) {
    super.didUpdateWidget(old);
    if (old.selected != widget.selected && !_held) _settle(widget.selected);
  }

  @override
  void dispose() {
    _check?.cancel();
    _at.dispose();
    super.dispose();
  }

  void _spring(double to, SpringDescription spring) =>
      MediaQuery.disableAnimationsOf(context)
          ? _at.jump(to)
          : _at.chase(to, spring);

  void _settle(int i) {
    _aim = i;
    _spring(i.toDouble(), Springs.slide);
  }

  void _choose(int i) {
    _settle(i);
    widget.onSelect(i);
    // some choices are turned down, or need another step first
    _check?.cancel();
    _check = Timer(const Duration(milliseconds: 600), () {
      if (mounted && !_held && _aim != widget.selected) {
        _settle(widget.selected);
      }
    });
  }

  void _tap(int i) {
    if (i != _aim) Buzz.tick();
    _choose(i);
  }

  double _under(Offset finger, double width) =>
      (finger.dx / width * widget.count - 0.5)
          .clamp(0.0, widget.count - 1.0)
          .toDouble();

  void _drag(Offset finger, double width) {
    final to = _under(finger, width);
    final near = to.round();
    if (near != _aim) Buzz.tick();
    _aim = near;
    if (!_held) setState(() => _held = true);
    _spring(to, Springs.follow);
  }

  void _drop() {
    if (!_held) return;
    setState(() => _held = false);
    _choose(_aim);
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.count;
    final finger = Glide.of(context);
    return LayoutBuilder(builder: (context, box) {
      final size = Size(box.maxWidth, widget.height);
      return Listener(
        onPointerDown: (e) => finger?.onSlider = e.pointer,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (d) => _tap(_under(d.localPosition, size.width).round()),
          onHorizontalDragStart: (d) => _drag(d.localPosition, size.width),
          onHorizontalDragUpdate: (d) => _drag(d.localPosition, size.width),
          onHorizontalDragCancel: _drop,
          onHorizontalDragEnd: (_) => _drop(),
          // its own layer, so that moving it does not redraw the page around it
          child: RepaintBoundary(
            child: SizedBox(
              height: widget.height,
              child: AnimatedBuilder(
                animation: _at,
                builder: (context, _) =>
                    Stack(clipBehavior: Clip.none, children: [
                  Positioned.fromRect(
                    rect: bubbleAt(
                        _at.value, count, size, _at.velocity.abs() / 9),
                    child: GlassBubble(
                        key: const ValueKey('bubble'),
                        radius: widget.height / 2,
                        pressed: _held),
                  ),
                  Positioned.fill(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < count; i++)
                          Expanded(
                            child: Semantics(
                              button: true,
                              selected: i == widget.selected,
                              label: widget.labels[i],
                              onTap: () => _tap(i),
                              child: widget.itemBuilder(
                                  context,
                                  i,
                                  (1 - (_at.value - i).abs())
                                      .clamp(0.0, 1.0)
                                      .toDouble()),
                            ),
                          ),
                      ],
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ),
      );
    });
  }
}
