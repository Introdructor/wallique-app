import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

const _cardRadius = BorderRadius.all(Radius.circular(34));

/// Clear glass card shown once a wallpaper is saved or applied.
/// [home] and [lock] say where it was applied; leave both false for a save.
Future<void> showDoneDialog(
  BuildContext context, {
  required String image,
  required String title,
  required String message,
  bool home = false,
  bool lock = false,
}) {
  return showDialog(
    context: context,
    barrierColor: Colors.black.withOpacity(0.3),
    builder: (dialog) => Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      // The theme's own outline would show behind the glass one.
      shape: const RoundedRectangleBorder(),
      insetPadding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
      child: _GlassCard(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 26, 22, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(child: _Art(image: image, home: home, lock: lock)),
              const SizedBox(height: 18),
              Text(title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Text(message,
                  textAlign: TextAlign.center,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      color: Colors.white.withOpacity(0.82), fontSize: 14)),
              const SizedBox(height: 22),
              _GlassButton(label: 'Done', onTap: () => Navigator.pop(dialog)),
            ],
          ),
        ),
      ),
    ),
  );
}

class _GlassCard extends StatelessWidget {
  final Widget child;
  const _GlassCard({required this.child});

  // Lifts the colours behind the glass a little, so they glow through.
  static const _vivid = ColorFilter.matrix(<double>[
    1.394, -0.358, -0.036, 0, 0, //
    -0.106, 1.142, -0.036, 0, 0, //
    -0.106, -0.358, 1.464, 0, 0, //
    0, 0, 0, 1, 0,
  ]);

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        borderRadius: _cardRadius,
        boxShadow: [
          BoxShadow(
              color: Color(0x73000000),
              blurRadius: 48,
              offset: Offset(0, 20),
              blurStyle: BlurStyle.outer),
        ],
      ),
      child: ClipRRect(
        borderRadius: _cardRadius,
        child: BackdropFilter(
          filter: ui.ImageFilter.compose(
              outer: _vivid,
              inner: ui.ImageFilter.blur(sigmaX: 30, sigmaY: 30)),
          child: CustomPaint(
            foregroundPainter: const _RimPainter(),
            child: DecoratedBox(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0x660A1C24), Color(0x99041015)]),
              ),
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  gradient: RadialGradient(
                      center: Alignment(-0.6, -1),
                      radius: 1.1,
                      colors: [Color(0x2EFFFFFF), Color(0x00FFFFFF)],
                      stops: [0, 0.7]),
                ),
                child: Material(
                    type: MaterialType.transparency, child: child),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Thin edge that catches the light at two opposite corners.
class _RimPainter extends CustomPainter {
  const _RimPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRRect(
      _cardRadius.toRRect(rect).deflate(0.6),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xB8FFFFFF),
            Color(0x26FFFFFF),
            Color(0x12FFFFFF),
            Color(0x70FFFFFF),
          ],
          stops: [0, 0.34, 0.62, 1],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_RimPainter oldDelegate) => false;
}

class _GlassButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _GlassButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(26);
    return Ink(
      height: 52,
      decoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(color: Colors.white.withOpacity(0.35)),
        gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0x4DFFFFFF), Color(0x24FFFFFF)]),
      ),
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Center(
          child: Text(label,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w600)),
        ),
      ),
    );
  }
}

/// The wallpaper itself, shown on the screens it was applied to.
class _Art extends StatelessWidget {
  final String image;
  final bool home;
  final bool lock;
  const _Art({required this.image, required this.home, required this.lock});

  @override
  Widget build(BuildContext context) {
    return MediaQuery.withNoTextScaling(
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!home && !lock) _screen(104, 20),
                if (lock) _screen(78, 17, overlay: _clock()),
                if (home && lock) const SizedBox(width: 12),
                if (home) _screen(78, 17, overlay: _icons()),
              ],
            ),
          ),
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(
              color: Color(0xFFFFDC92),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                    color: Color(0x77000000),
                    blurRadius: 14,
                    offset: Offset(0, 4)),
              ],
            ),
            child: const Icon(Icons.check_rounded,
                size: 22, color: Color(0xFF20180A)),
          ),
        ],
      ),
    );
  }

  Widget _screen(double width, double radius, {Widget? overlay}) {
    return Container(
      width: width,
      height: 148,
      clipBehavior: Clip.antiAlias,
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: Colors.white.withOpacity(0.55), width: 1.5),
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        color: Colors.white12,
        boxShadow: const [
          BoxShadow(
              color: Color(0x66000000), blurRadius: 24, offset: Offset(0, 10)),
        ],
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          CachedNetworkImage(
              imageUrl: image,
              fit: BoxFit.cover,
              errorWidget: (_, __, ___) => const SizedBox.shrink()),
          if (overlay != null) overlay,
        ],
      ),
    );
  }

  Widget _clock() {
    final now = DateTime.now();
    const shadows = [Shadow(color: Color(0x66000000), blurRadius: 4)];
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Column(children: [
        Text(DateFormat('h:mm').format(now),
            style: const TextStyle(
                color: Colors.white,
                fontSize: 17,
                height: 1,
                fontWeight: FontWeight.w600,
                shadows: shadows)),
        const SizedBox(height: 4),
        Text(DateFormat('EEE, d MMM').format(now),
            style: const TextStyle(
                color: Colors.white, fontSize: 6.5, shadows: shadows)),
      ]),
    );
  }

  Widget _icons() {
    return Align(
      alignment: Alignment.bottomCenter,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 22),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < 4; i++)
              Container(
                width: 11,
                height: 11,
                margin: const EdgeInsets.symmetric(horizontal: 2.5),
                decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.78),
                    borderRadius: BorderRadius.circular(4)),
              ),
          ],
        ),
      ),
    );
  }
}
