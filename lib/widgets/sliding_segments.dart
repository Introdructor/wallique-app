import 'dart:math';

import 'package:flutter/material.dart';
import 'package:wallique/utils/haptics.dart';
import 'package:wallique/utils/motion.dart';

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
    return AnimatedScale(
      scale: pressed ? 1.03 : 1, // lifts a little, within the bar's padding
      duration: const Duration(milliseconds: 450),
      curve: Curves.elasticOut,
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

/// Segmented pill: tap a segment, or drag the highlight and let go.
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

class _SlidingSegmentsState extends State<SlidingSegments> {
  double? _drag; // highlight position while the finger is down

  @override
  Widget build(BuildContext context) {
    final count = widget.count;
    return LayoutBuilder(builder: (context, box) {
      double at(Offset p) =>
          (p.dx / box.maxWidth * count - 0.5).clamp(0.0, count - 1.0);
      void follow(Offset p) {
        final to = at(p);
        if (to.round() != (_drag ?? widget.selected.toDouble()).round()) {
          Buzz.tick();
        }
        setState(() => _drag = to);
      }

      void tap(int i) {
        if (i != widget.selected) Buzz.tick();
        widget.onSelect(i);
      }

      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: (d) => tap(at(d.localPosition).round()),
        onHorizontalDragStart: (d) => follow(d.localPosition),
        onHorizontalDragUpdate: (d) => follow(d.localPosition),
        onHorizontalDragCancel: () => setState(() => _drag = null),
        onHorizontalDragEnd: (_) {
          final target = (_drag ?? widget.selected.toDouble()).round();
          setState(() => _drag = null);
          widget.onSelect(target);
        },
        // its own layer, so that moving it does not redraw the page around it
        child: RepaintBoundary(
          child: SizedBox(
            height: widget.height,
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: _drag ?? widget.selected.toDouble()),
              duration: Duration(milliseconds: _drag == null ? 420 : 0),
              curve: Curves.easeOutBack,
              builder: (context, v, _) => Stack(clipBehavior: Clip.none, children: [
                Positioned.fromRect(
                  rect: highlightAt(v, count, Size(box.maxWidth, widget.height)),
                  child: GlassBubble(
                      radius: widget.height / 2, pressed: _drag != null),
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
                            onTap: () => tap(i),
                            child: widget.itemBuilder(context, i,
                                (1 - (v - i).abs()).clamp(0.0, 1.0).toDouble()),
                          ),
                        ),
                    ],
                  ),
                ),
              ]),
            ),
          ),
        ),
      );
    });
  }
}
