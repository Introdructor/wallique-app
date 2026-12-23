import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:wallique/utils/haptics.dart';
import 'package:wallique/utils/motion.dart';

/// Frosted, tinted highlight used by the sliding pills.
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
      scale: pressed ? 1.07 : 1, // lifts a little while held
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
        child: ClipRRect(
          borderRadius: corners,
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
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
        child: SizedBox(
          height: widget.height,
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: _drag ?? widget.selected.toDouble()),
            duration: Duration(milliseconds: _drag == null ? 420 : 0),
            curve: Curves.easeOutBack,
            builder: (context, v, _) => Stack(clipBehavior: Clip.none, children: [
              Align(
                alignment: Alignment(v / (count - 1) * 2 - 1, 0),
                child: FractionallySizedBox(
                  // stretches like liquid on the way
                  widthFactor: (1 + 0.10 * stretchAt(v)) / count,
                  heightFactor: 1 - 0.10 * stretchAt(v),
                  child: GlassBubble(
                      radius: widget.height / 2, pressed: _drag != null),
                ),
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
      );
    });
  }
}
