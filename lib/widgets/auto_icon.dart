import 'package:flutter/material.dart';

/// Picture with a clock: the sign of the automatic wallpaper. Outline with one
/// coloured part, like the icons of the tab bar.
class AutoIcon extends StatelessWidget {
  final double size;
  const AutoIcon({Key? key, this.size = 24}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return CustomPaint(
      size: Size.square(size),
      painter: _AutoPainter(scheme.onSurface, scheme.primary),
    );
  }
}

class _AutoPainter extends CustomPainter {
  final Color ink, part;
  const _AutoPainter(this.ink, this.part);

  // drawn on a 24 by 24 grid
  static const _corner = Radius.circular(3.6);

  static final _picture = Path()
    ..moveTo(11.2, 19.6)
    ..lineTo(8, 19.6)
    ..arcToPoint(const Offset(4.4, 16), radius: _corner)
    ..lineTo(4.4, 8)
    ..arcToPoint(const Offset(8, 4.4), radius: _corner)
    ..lineTo(16, 4.4)
    ..arcToPoint(const Offset(19.6, 8), radius: _corner)
    ..lineTo(19.6, 10.6)
    ..moveTo(4.7, 14.8)
    ..lineTo(7.8, 11.8)
    ..arcToPoint(const Offset(10.1, 11.8), radius: const Radius.circular(1.7))
    ..lineTo(11.4, 13);

  static final _clock = Path()
    ..addOval(Rect.fromCircle(center: const Offset(17, 17), radius: 4.3))
    ..moveTo(17, 14.9)
    ..lineTo(17, 17.2)
    ..lineTo(18.5, 18.2);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    Paint line(Color color) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(_picture, line(ink));
    canvas.drawPath(_clock, line(part));
  }

  @override
  bool shouldRepaint(_AutoPainter old) => old.ink != ink || old.part != part;
}
