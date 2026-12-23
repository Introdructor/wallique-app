import 'package:flutter/material.dart';
import 'package:wallique/utils/haptics.dart';

/// Ruler with a marker that follows the finger. The phone ticks at every line.
class Dial extends StatefulWidget {
  static const lines = 30;

  final double value; // 0 to 1
  final String text; // the value in words
  final String label; // for screen readers
  final ValueChanged<double> onChanged;
  const Dial(
      {Key? key,
      required this.value,
      required this.text,
      required this.label,
      required this.onChanged})
      : super(key: key);

  /// Vibrates when the marker reaches a line between [from] and [to]. Long
  /// lines feel a little stronger, and both ends the strongest.
  static void feel(double from, double to) {
    if (from == to) return;
    final a = from * lines, b = to * lines;
    final up = b > a;
    // a tiny margin, as 0.1 * 30 is not exactly 3
    final before = up ? (a + 1e-6).floor() : (a - 1e-6).ceil();
    final line = up ? (b + 1e-6).floor() : (b - 1e-6).ceil();
    if (line == before) return;
    if (line <= 0 || line >= lines) {
      Buzz.firm();
    } else if (line % 5 == 0) {
      Buzz.tap();
    } else {
      Buzz.tick();
    }
  }

  @override
  State<Dial> createState() => _DialState();
}

class _DialState extends State<Dial> {
  static const _side = 14.0;
  double? _held; // the value while the finger is down

  void _go(double to) {
    final from = _held ?? widget.value;
    final next = to.clamp(0.0, 1.0).toDouble();
    if (next == from) return;
    Dial.feel(from, next);
    if (_held != null) _held = next;
    widget.onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    void step(int by) =>
        _go(((widget.value * Dial.lines).round() + by) / Dial.lines);
    return Semantics(
      slider: true,
      label: widget.label,
      value: widget.text,
      increasedValue: 'more',
      decreasedValue: 'less',
      onIncrease: () => step(1),
      onDecrease: () => step(-1),
      excludeSemantics: true,
      child: LayoutBuilder(builder: (context, box) {
        final length = box.maxWidth - 2 * _side;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (d) => _go((d.localPosition.dx - _side) / length),
          onHorizontalDragStart: (_) => _held = widget.value,
          onHorizontalDragUpdate: (d) =>
              _go((_held ?? widget.value) + d.delta.dx / length),
          onHorizontalDragEnd: (_) => _held = null,
          onHorizontalDragCancel: () => _held = null,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(widget.text,
                textScaler: TextScaler.noScaling,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    height: 1.3,
                    fontWeight: FontWeight.w600,
                    fontFeatures: [FontFeature.tabularFigures()])),
            SizedBox(
              height: 50,
              width: double.infinity,
              child: CustomPaint(painter: _DialPainter(widget.value, _side)),
            ),
          ]),
        );
      }),
    );
  }
}

class _DialPainter extends CustomPainter {
  final double value;
  final double side;
  const _DialPainter(this.value, this.side);

  @override
  void paint(Canvas canvas, Size size) {
    final length = size.width - 2 * side;
    final middle = size.height / 2;
    void line(double x, double height, double width, Paint paint) =>
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromCenter(
                    center: Offset(x, middle), width: width, height: height),
                Radius.circular(width / 2)),
            paint);

    for (var i = 0; i <= Dial.lines; i++) {
      final at = i / Dial.lines;
      line(side + at * length, i % 5 == 0 ? 20 : 14, 2,
          Paint()..color = Colors.white.withOpacity(at <= value ? 1 : 0.35));
    }
    final x = side + value * length;
    line(
        x,
        34,
        6,
        Paint()
          ..color = Colors.white.withOpacity(0.7)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
    line(x, 34, 4, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_DialPainter old) => old.value != value;
}
