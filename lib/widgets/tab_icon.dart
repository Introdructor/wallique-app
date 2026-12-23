import 'dart:math';

import 'package:flutter/material.dart';

enum TabShape { home, categories, explore, saved }

/// Settles at 1 after swinging past it. [t] is in seconds.
double springAt(double t, double damping, double speed) =>
    t <= 0 ? 0 : 1 - exp(-damping * t) * cos(speed * t);

double _part(double t, double from, double length) =>
    ((t - from) / length).clamp(0.0, 1.0).toDouble();

/// Outline tab icon with one coloured part. As [fill] goes from 0 to 1 the
/// bright version grows over the quiet one as a circle.
class TabIcon extends StatelessWidget {
  final TabShape shape;
  final double fill;

  /// Seconds since this tab was reached, for its little move. Null at rest.
  final double? move;
  final double size;
  const TabIcon(
      {Key? key,
      required this.shape,
      required this.fill,
      this.move,
      this.size = 20})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return CustomPaint(
      size: Size.square(size),
      painter: _TabPainter(
        shape: shape,
        fill: fill,
        move: move,
        quiet: scheme.onSurface.withOpacity(0.64),
        quietPart: scheme.onSurface.withOpacity(0.40),
        bright: scheme.onSurface,
        brightPart: scheme.primary,
      ),
    );
  }
}

class _TabPainter extends CustomPainter {
  final TabShape shape;
  final double fill;
  final double? move;
  final Color quiet, quietPart, bright, brightPart;
  const _TabPainter(
      {required this.shape,
      required this.fill,
      required this.move,
      required this.quiet,
      required this.quietPart,
      required this.bright,
      required this.brightPart});

  // drawn on a 24 by 24 grid
  static const _middle = Offset(12, 12);

  static final _house = Path()
    ..moveTo(4.2, 11.3)
    ..cubicTo(4.2, 10.3, 4.65, 9.45, 5.45, 8.85)
    ..lineTo(10.5, 5.05)
    ..cubicTo(11.4, 4.37, 12.6, 4.37, 13.5, 5.05)
    ..lineTo(18.55, 8.85)
    ..cubicTo(19.35, 9.45, 19.8, 10.3, 19.8, 11.3)
    ..lineTo(19.8, 16.7)
    ..cubicTo(19.8, 18.7, 18.5, 20, 16.5, 20)
    ..lineTo(7.5, 20)
    ..cubicTo(5.5, 20, 4.2, 18.7, 4.2, 16.7)
    ..close();

  static final _heart = Path()
    ..moveTo(12, 19.9)
    ..cubicTo(11.6, 19.9, 11.2, 19.75, 10.9, 19.5)
    ..cubicTo(6.6, 16.1, 3.4, 13.2, 3.4, 9.3)
    ..cubicTo(3.4, 6.5, 5.5, 4.5, 8, 4.5)
    ..cubicTo(9.6, 4.5, 11.05, 5.3, 12, 6.65)
    ..cubicTo(12.95, 5.3, 14.4, 4.5, 16, 4.5)
    ..cubicTo(18.5, 4.5, 20.6, 6.5, 20.6, 9.3)
    ..cubicTo(20.6, 13.2, 17.4, 16.1, 13.1, 19.5)
    ..cubicTo(12.8, 19.75, 12.4, 19.9, 12, 19.9)
    ..close();

  static final _shine = Path()
    ..moveTo(15.7, 7.9)
    ..cubicTo(16.8, 8, 17.5, 8.8, 17.5, 9.9);

  /// One of the two curved arrows; the other is the same, turned half round.
  static const _arrowRadius = 7.5;
  static final _arrowHead = () {
    const end = -181 * pi / 180;
    final at = _middle + Offset(cos(end), sin(end)) * _arrowRadius;
    final ahead = Offset(sin(end), -cos(end));
    final side = Offset(-ahead.dy, ahead.dx);
    final base = at - ahead * 0.3;
    return Path()
      ..addPolygon(
          [base + side * 2.35, at + ahead * 3, base - side * 2.35], true);
  }();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24);
    final radius = fill * 15;
    final circle = Rect.fromCircle(center: _middle, radius: radius);
    if (fill < 1) {
      canvas.save();
      if (fill > 0) {
        canvas.clipPath(Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(const Rect.fromLTWH(-8, -8, 40, 40))
          ..addOval(circle));
      }
      _draw(canvas, quiet, quietPart);
      canvas.restore();
    }
    if (fill > 0) {
      canvas.save();
      if (fill < 1) canvas.clipPath(Path()..addOval(circle));
      _draw(canvas, bright, brightPart);
      canvas.restore();
    }
    canvas.restore();
  }

  Paint _line(Color color, [double width = 1.65]) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  void _scaleAround(Canvas canvas, Offset centre, double x, double y) {
    canvas.translate(centre.dx, centre.dy);
    canvas.scale(x, y);
    canvas.translate(-centre.dx, -centre.dy);
  }

  void _draw(Canvas canvas, Color main, Color part) {
    final t = move;
    canvas.save();
    switch (shape) {
      case TabShape.home: // hops, and its line stretches back out
        var width = 2.6;
        if (t != null) {
          final hop = sin(pi * _part(t, 0, 0.34));
          final land = sin(pi * _part(t, 0.3, 0.2));
          width *= springAt(t, 7, 16);
          canvas.translate(0, -3.2 * hop);
          _scaleAround(canvas, const Offset(12, 20), 1 + land * 0.12,
              1 - land * 0.14 + hop * 0.05);
        }
        canvas.drawPath(_house, _line(main));
        canvas.drawLine(
            Offset(12 - width, 16.2), Offset(12 + width, 16.2), _line(part));
        break;

      case TabShape.categories: // the tiles pop in one after another
        const places = [
          Offset(7.35, 7.35),
          Offset(16.65, 7.35),
          Offset(16.65, 16.65),
          Offset(7.35, 16.65),
        ];
        for (var i = 0; i < 4; i++) {
          final grown = t == null
              ? 1.0
              : max(0.3, 0.3 + 0.7 * springAt(t - i * 0.06, 10, 20));
          canvas.save();
          _scaleAround(canvas, places[i], grown, grown);
          if (i == 1) {
            canvas.drawCircle(places[i], 3.35, _line(part));
          } else {
            canvas.drawRRect(
                RRect.fromRectAndRadius(
                    Rect.fromCircle(center: places[i], radius: 3.35),
                    const Radius.circular(2.1)),
                _line(main));
          }
          canvas.restore();
        }
        break;

      case TabShape.explore: // the arrows spin once
        if (t != null) {
          canvas.translate(12, 12);
          canvas.rotate(-2 * pi * springAt(t, 5.5, 8));
          canvas.translate(-12, -12);
        }
        for (final color in [part, main]) {
          canvas.drawArc(Rect.fromCircle(center: _middle, radius: _arrowRadius),
              -72 * pi / 180, -109 * pi / 180, false, _line(color, 1.75));
          canvas.drawPath(_arrowHead, Paint()..color = color);
          canvas.drawPath(_arrowHead, _line(color, 1.1));
          canvas.translate(12, 12);
          canvas.rotate(pi);
          canvas.translate(-12, -12);
        }
        break;

      case TabShape.saved: // two beats, and the shine draws itself
        var drawn = 1.0;
        if (t != null) {
          final beat = 0.26 * sin(pi * _part(t, 0, 0.2)) +
              0.17 * sin(pi * _part(t, 0.24, 0.22));
          _scaleAround(canvas, const Offset(12, 13), 1 + beat, 1 + beat);
          drawn = _part(t, 0.15, 0.35);
        }
        canvas.drawPath(_heart, _line(main));
        if (drawn > 0) {
          final shine = _shine.computeMetrics().first;
          canvas.drawPath(
              shine.extractPath(0, shine.length * drawn), _line(part));
        }
        break;
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_TabPainter old) =>
      old.shape != shape ||
      old.fill != fill ||
      old.move != move ||
      old.bright != bright ||
      old.brightPart != brightPart;
}
