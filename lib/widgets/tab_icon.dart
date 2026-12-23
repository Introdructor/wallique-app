import 'package:flutter/material.dart';

enum TabShape { home, categories, explore, saved }

/// Thin rounded tab icon that fills in as [fill] goes from 0 to 1.
class TabIcon extends StatelessWidget {
  final TabShape shape;
  final double fill;
  final Color color;
  final double size;
  const TabIcon(
      {Key? key,
      required this.shape,
      required this.fill,
      required this.color,
      this.size = 20})
      : super(key: key);

  @override
  Widget build(BuildContext context) => CustomPaint(
      size: Size.square(size), painter: _TabPainter(shape, fill, color));
}

class _TabPainter extends CustomPainter {
  final TabShape shape;
  final double fill;
  final Color color;
  const _TabPainter(this.shape, this.fill, this.color);

  // drawn on a 24 by 24 grid
  static final _home = Path()
    ..moveTo(4, 10.9)
    ..quadraticBezierTo(4, 9.9, 4.8, 9.2)
    ..lineTo(10.7, 4.2)
    ..quadraticBezierTo(12, 3.1, 13.3, 4.2)
    ..lineTo(19.2, 9.2)
    ..quadraticBezierTo(20, 9.9, 20, 10.9)
    ..lineTo(20, 17.5)
    ..quadraticBezierTo(20, 20, 17.5, 20)
    ..lineTo(6.5, 20)
    ..quadraticBezierTo(4, 20, 4, 17.5)
    ..close();
  static final _doorstep = Path()
    ..moveTo(9.2, 15.8)
    ..lineTo(14.8, 15.8);

  static final _grid = () {
    final path = Path();
    for (final x in const [4.0, 13.4]) {
      for (final y in const [4.0, 13.4]) {
        path.addRRect(RRect.fromRectAndRadius(
            Rect.fromLTWH(x, y, 6.6, 6.6), const Radius.circular(2)));
      }
    }
    return path;
  }();

  static final _compass = Path()
    ..addOval(Rect.fromCircle(center: const Offset(12, 12), radius: 8.6));
  static final _needle = Path()
    ..moveTo(15.6, 8.4)
    ..lineTo(13.7, 13.7)
    ..lineTo(8.4, 15.6)
    ..lineTo(10.3, 10.3)
    ..close();

  static final _heart = Path()
    ..moveTo(12, 20)
    ..cubicTo(6.5, 16.3, 3.4, 13, 3.4, 9.2)
    ..cubicTo(3.4, 6.5, 5.5, 4.5, 7.9, 4.5)
    ..cubicTo(9.6, 4.5, 11.1, 5.4, 12, 6.9)
    ..cubicTo(12.9, 5.4, 14.4, 4.5, 16.1, 4.5)
    ..cubicTo(18.5, 4.5, 20.6, 6.5, 20.6, 9.2)
    ..cubicTo(20.6, 13, 17.5, 16.3, 12, 20)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    final Path outline;
    Path? detail; // cut out of the filled icon
    switch (shape) {
      case TabShape.home:
        outline = _home;
        detail = _doorstep;
        break;
      case TabShape.categories:
        outline = _grid;
        break;
      case TabShape.explore:
        outline = _compass;
        detail = _needle;
        break;
      case TabShape.saved:
        outline = _heart;
        break;
    }
    Paint line(Color c) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // one layer, so parts that overlap do not look darker
    canvas.saveLayer(Offset.zero & size,
        Paint()..color = Colors.black.withOpacity(color.opacity));
    canvas.scale(size.width / 24);
    final solid = color.withOpacity(1);
    if (fill > 0) canvas.drawPath(outline, Paint()..color = solid.withOpacity(fill));
    canvas.drawPath(outline, line(solid));
    if (detail != null) {
      if (fill > 0) {
        final cut = line(Colors.black)..blendMode = BlendMode.clear;
        canvas.drawPath(detail, cut);
        if (shape == TabShape.explore) {
          canvas.drawPath(detail, Paint()..blendMode = BlendMode.clear);
        }
      }
      if (fill < 1) canvas.drawPath(detail, line(solid.withOpacity(1 - fill)));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_TabPainter old) =>
      old.shape != shape || old.fill != fill || old.color != color;
}
