import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:wallique/utils/motion.dart';
import 'package:wallique/widgets/glass.dart';

/// Glass pill with a light, even tint of the theme colour.
class GuestButton extends StatelessWidget {
  final VoidCallback onPressed;
  const GuestButton({Key? key, required this.onPressed}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Glass(
      radius: BorderRadius.circular(24),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(radius: 2.2, colors: [
            scheme.primary.withOpacity(0.24),
            scheme.primary.withOpacity(0.10),
          ]),
        ),
        child: TextButton.icon(
          style: TextButton.styleFrom(
              foregroundColor: scheme.onSurface,
              padding: const EdgeInsets.symmetric(horizontal: 18)),
          onPressed: onPressed,
          icon: const Icon(Icons.person_outline, size: 18),
          label: const Text('Guest'),
        ),
      ),
    );
  }
}

enum SignInState { idle, loading, done }

/// Full-width pill; the spinner and tick stay in its centre.
class GoogleButton extends StatelessWidget {
  final SignInState state;
  final VoidCallback onPressed;
  const GoogleButton({Key? key, required this.state, required this.onPressed})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurface;
    final Widget content;
    switch (state) {
      case SignInState.idle:
        content = Row(
          key: const ValueKey('idle'),
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(FontAwesomeIcons.google, size: 20, color: color),
            const SizedBox(width: 14),
            Text('Sign In with Google',
                style: TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w600, color: color)),
          ],
        );
        break;
      case SignInState.loading:
        content = const SizedBox(
            key: ValueKey('loading'),
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2.5));
        break;
      case SignInState.done:
        content = const CircleAvatar(
            key: ValueKey('done'),
            radius: 18,
            backgroundColor: Colors.green,
            child: Icon(Icons.check_rounded, size: 24, color: Colors.white));
        break;
    }
    return _FrostedPill(
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: state == SignInState.idle ? onPressed : null,
          child: SizedBox(
            height: 60,
            width: double.infinity,
            child: Center(
              child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 260),
                  transitionBuilder: bounceIn,
                  child: content),
            ),
          ),
        ),
      ),
    );
  }
}

/// Clear frosted glass with a lit edge. The page behind it is almost plain, so
/// soft theme colours lie under the glass for it to blur.
class _FrostedPill extends StatelessWidget {
  static const _corners = BorderRadius.all(Radius.circular(30));

  final Widget child;
  const _FrostedPill({required this.child});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = scheme.brightness == Brightness.dark;
    return ClipRRect(
      borderRadius: _corners, // the colours stay inside, so there is no halo
      child: CustomPaint(
        painter: _ColoursPainter(scheme.primary.withOpacity(dark ? 0.55 : 0.42),
            scheme.tertiary.withOpacity(dark ? 0.50 : 0.38)),
        child: BackdropFilter(
          enabled: !StillGlass.of(context),
          filter: ui.ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: CustomPaint(
            foregroundPainter: _EdgePainter(dark),
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.white.withOpacity(dark ? 0.20 : 0.58),
                      Colors.white.withOpacity(dark ? 0.07 : 0.24),
                    ]),
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// One soft patch of colour near each end of the button.
class _ColoursPainter extends CustomPainter {
  final Color left, right;
  const _ColoursPainter(this.left, this.right);

  @override
  void paint(Canvas canvas, Size size) {
    void patch(double x, double y, Color color) => canvas.drawOval(
        Rect.fromCenter(
            center: Offset(size.width * x, size.height * y),
            width: size.width * 0.42,
            height: size.height * 0.9),
        Paint()
          ..color = color
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18));
    patch(0.24, 0.42, left);
    patch(0.77, 0.62, right);
  }

  @override
  bool shouldRepaint(_ColoursPainter old) =>
      old.left != left || old.right != right;
}

/// Thin edge that catches the light at two opposite corners.
class _EdgePainter extends CustomPainter {
  final bool dark;
  const _EdgePainter(this.dark);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRRect(
      _FrostedPill._corners.toRRect(rect).deflate(0.6),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: const [0, 0.35, 0.65, 1],
          colors: [
            Colors.white.withOpacity(dark ? 0.62 : 1),
            Colors.white.withOpacity(dark ? 0.18 : 0.55),
            Colors.white.withOpacity(dark ? 0.12 : 0.45),
            Colors.white.withOpacity(dark ? 0.40 : 0.9),
          ],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_EdgePainter old) => old.dark != dark;
}
