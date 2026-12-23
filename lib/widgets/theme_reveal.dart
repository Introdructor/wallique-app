import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:wallique/main.dart';
import 'package:wallique/utils/haptics.dart';

/// Opens a new look as a circle. A picture of the old look stays on top, and a
/// growing hole in it shows the new one.
class ThemeReveal extends StatefulWidget {
  final Widget child;
  const ThemeReveal({Key? key, required this.child}) : super(key: key);

  static final _key = GlobalKey<_ThemeRevealState>();

  /// Wraps the whole app, so [play] can reach it from anywhere.
  static Widget wrap(Widget child) => ThemeReveal(key: _key, child: child);

  /// Runs [change] and lets the result spread from [origin].
  static void play(Offset origin, VoidCallback change) {
    final state = _key.currentState;
    state == null ? change() : state._play(origin, change);
  }

  @override
  State<ThemeReveal> createState() => _ThemeRevealState();
}

class _ThemeRevealState extends State<ThemeReveal>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final _boundary = GlobalKey();
  late final AnimationController _grow;
  ui.Image? _old;
  Offset _origin = Offset.zero;

  @override
  void initState() {
    super.initState();
    _grow = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 750));
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _grow.dispose();
    _old?.dispose();
    super.dispose();
  }

  /// The phone went dark or light by itself. The app has not been redrawn yet,
  /// so the old look can still be caught here.
  @override
  void didChangePlatformBrightness() {
    if (themeController.mode != ThemeMode.system) return;
    if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      return; // nobody is watching
    }
    _play(Offset(MediaQuery.sizeOf(context).width / 2, 0), () {},
        buzz: false);
  }

  Future<void> _play(Offset origin, VoidCallback change,
      {bool buzz = true}) async {
    ui.Image? picture;
    try {
      final box = _boundary.currentContext!.findRenderObject()
          as RenderRepaintBoundary;
      picture =
          box.toImageSync(pixelRatio: MediaQuery.devicePixelRatioOf(context));
    } catch (_) {
      // no picture, so the look changes without the circle
    }
    final last = _old;
    setState(() {
      _old = picture;
      _origin = origin;
    });
    last?.dispose();
    _grow.value = 0;
    change();
    if (picture == null) return;
    // the new look is drawn once under the picture before the hole opens
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted || _old != picture) return;
    try {
      await _grow.forward(from: 0).orCancel;
    } on TickerCanceled {
      return;
    }
    if (!mounted || _old != picture) return;
    if (buzz) Buzz.tick();
    setState(() => _old = null);
    picture.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final old = _old;
    return Stack(
      textDirection: TextDirection.ltr,
      fit: StackFit.expand,
      children: [
        RepaintBoundary(key: _boundary, child: widget.child),
        if (old != null)
          IgnorePointer(
            child: CustomPaint(painter: _HolePainter(old, _origin, _grow)),
          ),
      ],
    );
  }
}

class _HolePainter extends CustomPainter {
  final ui.Image old;
  final Offset origin;
  final Animation<double> grow;
  _HolePainter(this.old, this.origin, this.grow) : super(repaint: grow);

  @override
  void paint(Canvas canvas, Size size) {
    final far = Offset(max(origin.dx, size.width - origin.dx),
            max(origin.dy, size.height - origin.dy))
        .distance;
    final radius =
        (far + 30) * Curves.easeInOutCubic.transform(grow.value);
    final hole = Rect.fromCircle(center: origin, radius: radius);

    canvas.save();
    canvas.clipPath(Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addOval(hole));
    canvas.drawImageRect(
        old,
        Rect.fromLTWH(0, 0, old.width.toDouble(), old.height.toDouble()),
        Offset.zero & size,
        Paint());
    canvas.restore();

    if (radius <= 0 || grow.isCompleted) return;
    canvas.drawCircle(
        origin,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 9
          ..color = Colors.white.withOpacity(0.5)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 13));
  }

  @override
  bool shouldRepaint(_HolePainter old) =>
      old.old != this.old || old.origin != origin;
}

/// Changes the theme with the circle, or quietly when nothing would look
/// different, such as Auto on a phone that is already dark.
void switchLook(Offset origin, {ThemeMode? mode, bool? you}) {
  bool dark(ThemeMode m) =>
      m == ThemeMode.dark ||
      (m == ThemeMode.system &&
          WidgetsBinding.instance.platformDispatcher.platformBrightness ==
              Brightness.dark);
  final now = themeController;
  final visible = (mode != null && dark(mode) != dark(now.mode)) ||
      (you != null && you != now.materialYou && now.hasWallpaperColours);
  void change() => now.update(newMode: mode, you: you);
  visible ? ThemeReveal.play(origin, change) : change();
}
