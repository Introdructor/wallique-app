import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:wallique/bloc/sign_in_bloc.dart';
import 'package:wallique/models/config_file.dart';
import 'package:wallique/utils/motion.dart';

/// Thick frosted glass with a lit edge, for the menu, cards and sheets.
class RichGlass extends StatelessWidget {
  final Widget child;
  final double radius;
  const RichGlass({Key? key, required this.child, this.radius = 36})
      : super(key: key);

  // Lifts the colours behind the glass a little, so they glow through.
  static const _vivid = ColorFilter.matrix(<double>[
    1.394, -0.358, -0.036, 0, 0, //
    -0.106, 1.142, -0.036, 0, 0, //
    -0.106, -0.358, 1.464, 0, 0, //
    0, 0, 0, 1, 0,
  ]);

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final corners = BorderRadius.circular(radius);
    return CustomPaint(
      painter: GlassShadow(radius, Colors.black.withOpacity(dark ? 0.45 : 0.18)),
      child: ClipRRect(
        borderRadius: corners,
        child: BackdropFilter(
          filter: ui.ImageFilter.compose(
              outer: _vivid,
              inner: ui.ImageFilter.blur(sigmaX: 32, sigmaY: 32)),
          child: CustomPaint(
            foregroundPainter: _Rim(radius, dark),
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    stops: const [0, 0.45, 1],
                    colors: dark
                        ? const [
                            Color(0x80454266),
                            Color(0xBF15141D),
                            Color(0xB824141F)
                          ]
                        : const [
                            Color(0xE6FFFFFF),
                            Color(0xD1F6F4FC),
                            Color(0xD9FBEFF5)
                          ]),
              ),
              child: Material(type: MaterialType.transparency, child: child),
            ),
          ),
        ),
      ),
    );
  }
}

/// Soft shadow below the glass, but not behind it, where it would show through.
/// An outer [BoxShadow] leaves a hard gap when it is moved down like this one.
class GlassShadow extends CustomPainter {
  final double radius;
  final Color color;
  const GlassShadow(this.radius, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final glass = RRect.fromRectAndRadius(
        Offset.zero & size, Radius.circular(radius));
    canvas.save();
    canvas.clipPath(Path()
      ..fillType = PathFillType.evenOdd
      ..addRect((Offset.zero & size).inflate(120))
      ..addRRect(glass));
    canvas.drawRRect(
        glass.shift(const Offset(0, 20)),
        Paint()
          ..color = color
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 28));
    canvas.restore();
  }

  @override
  bool shouldRepaint(GlassShadow old) =>
      old.radius != radius || old.color != color;
}

/// Thin edge that catches the light at two opposite corners.
class _Rim extends CustomPainter {
  final double radius;
  final bool dark;
  const _Rim(this.radius, this.dark);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(radius)).deflate(0.6),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withOpacity(dark ? 0.62 : 1),
            Colors.white.withOpacity(dark ? 0.18 : 0.7),
            Colors.white.withOpacity(dark ? 0.10 : 0.6),
            Colors.white.withOpacity(dark ? 0.34 : 0.9),
          ],
          stops: const [0, 0.34, 0.62, 1],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_Rim old) => old.radius != radius || old.dark != dark;
}

/// Lighter panel that groups rows on top of the glass.
class GlassGroup extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final double radius;
  const GlassGroup(
      {Key? key,
      required this.child,
      this.radius = 24,
      this.padding = EdgeInsets.zero})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    final ink = Theme.of(context).colorScheme.onSurface;
    return Material(
      color: ink.withOpacity(0.06),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: BorderSide(color: ink.withOpacity(0.13))),
      child: Padding(padding: padding, child: child),
    );
  }
}

class RoundClose extends StatelessWidget {
  final VoidCallback onTap;
  const RoundClose({Key? key, required this.onTap}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final ink = Theme.of(context).colorScheme.onSurface;
    return Bouncy(
      pressed: 0.88,
      child: IconButton(
        tooltip: 'Close',
        onPressed: onTap,
        icon: const Icon(Icons.close_rounded, size: 19),
        style: IconButton.styleFrom(
          fixedSize: const Size.square(36),
          minimumSize: const Size.square(36),
          padding: EdgeInsets.zero,
          foregroundColor: ink,
          backgroundColor: ink.withOpacity(0.09),
          side: BorderSide(color: ink.withOpacity(0.15)),
        ),
      ),
    );
  }
}

/// The user's picture inside a thin ring.
class UserAvatar extends StatelessWidget {
  final double size;
  const UserAvatar({Key? key, required this.size}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final sb = context.watch<SignInBloc>();
    final url = sb.isSignedIn ? sb.imageUrl : null;
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.075),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
            color: Theme.of(context).colorScheme.primary, width: 1.8),
      ),
      child: CircleAvatar(
        backgroundColor: Colors.transparent,
        backgroundImage: url == null || url.isEmpty
            ? AssetImage(Config().guestAvatar) as ImageProvider
            : CachedNetworkImageProvider(url),
      ),
    );
  }
}
