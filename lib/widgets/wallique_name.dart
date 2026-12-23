import 'package:flutter/material.dart';
import 'package:wallique/main.dart';
import 'package:wallique/models/config_file.dart';

/// The app's name in glass letters. The second half has the accent colour of
/// the phone, or Wallique pink while Material You is off.
class WalliqueName extends StatelessWidget {
  final double fontSize;

  /// Lets a soft light pass over the letters, from 0 to 1.
  final Animation<double>? shine;
  const WalliqueName({Key? key, this.fontSize = 26, this.shine})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = scheme.brightness == Brightness.dark;
    final you =
        themeController.materialYou && themeController.hasWallpaperColours;
    final accent = you
        ? scheme.primary
        : dark
            ? const Color(0xFFFF4A80)
            : const Color(0xFFE00552);
    final light = you
        ? Color.lerp(accent, Colors.white, dark ? 0.65 : 0.35)!
        : dark
            ? const Color(0xFFFFC2D4)
            : const Color(0xFFFF6B9B);
    final painter = _NamePainter(
        accent: accent,
        light: light,
        ink: dark ? Colors.white : const Color(0xFF15141B),
        dark: dark,
        fontSize: fontSize,
        shine: shine);
    return Semantics(
      header: true,
      label: Config().appName,
      child: CustomPaint(size: painter.measure(), painter: painter),
    );
  }
}

class _NamePainter extends CustomPainter {
  final Color accent, light, ink;
  final bool dark;
  final double fontSize;
  final Animation<double>? shine;
  const _NamePainter(
      {required this.accent,
      required this.light,
      required this.ink,
      required this.dark,
      required this.fontSize,
      this.shine})
      : super(repaint: shine);

  TextStyle get _style => TextStyle(
      fontFamily: 'Poppins',
      fontSize: fontSize,
      height: 1.3,
      letterSpacing: -0.023 * fontSize,
      fontWeight: FontWeight.w700); // the SemiBold file, see pubspec

  TextPainter _text(TextStyle first, TextStyle second) => TextPainter(
        text: TextSpan(style: _style, children: [
          TextSpan(text: 'Wall', style: first),
          TextSpan(text: 'ique', style: second),
        ]),
        textDirection: TextDirection.ltr,
      )..layout();

  Size measure() {
    final text = _text(const TextStyle(), const TextStyle());
    final size = text.size;
    text.dispose();
    return size;
  }

  @override
  void paint(Canvas canvas, Size size) {
    // from the top of the tall letters to the end of the q
    final letters =
        Rect.fromLTRB(0, size.height * 0.16, size.width, size.height * 0.94);
    // clear in the middle and denser at both ends, as thick glass is
    Paint glass(Color top, Color rest, List<double> amounts) => Paint()
      ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const [0, 0.52, 1],
          colors: [
            top.withOpacity(amounts[0]),
            rest.withOpacity(amounts[1]),
            rest.withOpacity(amounts[2]),
          ]).createShader(letters);

    final shadow = [
      Shadow(
          color: accent.withOpacity(0.32),
          blurRadius: fontSize * 0.17,
          offset: Offset(0, fontSize * 0.058))
    ];
    final fill = _text(
        TextStyle(
            foreground: glass(ink, ink,
                dark ? const [1, 0.70, 0.92] : const [0.62, 0.76, 0.95]),
            shadows: shadow),
        TextStyle(
            foreground: glass(light, accent,
                dark ? const [1, 0.76, 1] : const [0.85, 0.74, 1]),
            shadows: shadow));
    fill.paint(canvas, Offset.zero);
    fill.dispose();

    // thin edge that catches the light
    final edge = TextStyle(
        foreground: Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.7
          ..shader = LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              stops: const [0, 0.45, 0.7, 1],
              colors: [
                Colors.white.withOpacity(0.95),
                Colors.white.withOpacity(0.22),
                Colors.white.withOpacity(0.12),
                Colors.white.withOpacity(0.70),
              ]).createShader(letters));
    final rim = _text(edge, edge);
    rim.paint(canvas, Offset.zero);
    rim.dispose();

    final passed = shine?.value ?? 0;
    if (passed <= 0 || passed >= 1) return;
    final wide = size.width * 0.4;
    final band = TextStyle(
        foreground: Paint()
          ..shader = LinearGradient(
              begin: const Alignment(-1, -0.35),
              end: const Alignment(1, 0.35),
              colors: [
                Colors.white.withOpacity(0),
                Colors.white.withOpacity(dark ? 0.85 : 0.6),
                Colors.white.withOpacity(0),
              ]).createShader(Rect.fromLTWH(
              -wide + passed * (size.width + wide), 0, wide, size.height)));
    final sweep = _text(band, band);
    sweep.paint(canvas, Offset.zero);
    sweep.dispose();
  }

  @override
  bool shouldRepaint(_NamePainter old) =>
      old.accent != accent ||
      old.light != light ||
      old.dark != dark ||
      old.fontSize != fontSize ||
      old.shine != shine;
}
