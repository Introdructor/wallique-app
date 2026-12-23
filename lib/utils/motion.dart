import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/scheduler.dart';
import 'package:wallique/utils/haptics.dart';
import 'package:wallique/widgets/glass.dart';
import 'package:wallique/widgets/glide.dart';

/// The springs and curves of the whole app, so that everything bounces alike.
/// Things are only moved and scaled: that costs almost nothing, while fading a
/// whole screen or changing its layout in every frame would make it stutter.
abstract class Springs {
  /// Buttons, icons and cards: a clear wobble.
  static final jiggle = SpringDescription.withDampingRatio(
      mass: 1, stiffness: 420, ratio: 0.46);

  /// Sliding highlights: one soft overshoot.
  static final slide = SpringDescription.withDampingRatio(
      mass: 1, stiffness: 330, ratio: 0.62);

  /// Follows a finger closely.
  static final follow = SpringDescription.withDampingRatio(
      mass: 1, stiffness: 2200, ratio: 0.8);

  /// Pages that open and close: quick, with a light bounce at the end.
  static final page = SpringDescription.withDampingRatio(
      mass: 1, stiffness: 270, ratio: 0.8);

  /// The side menu: quick, and softly into its place.
  static final panel = SpringDescription.withDampingRatio(
      mass: 1, stiffness: 440, ratio: 1);

  /// Swelling towards a finger that glides past.
  static final glide = SpringDescription.withDampingRatio(
      mass: 1, stiffness: 520, ratio: 0.55);

  /// Passes its end a little and comes back.
  static const over = Cubic(0.25, 1.2, 0.4, 1.06);
}

/// A value on a spring whose end may move at any moment, such as with a finger.
///
/// An [AnimationController] begins anew for every change. A finger moves in
/// every frame, so one of those would stand at its first moment for ever.
class Chaser extends ChangeNotifier {
  Chaser(TickerProvider vsync, this.value) : _end = value {
    _ticker = vsync.createTicker(_tick);
  }

  late final Ticker _ticker;
  double value;
  double velocity = 0;
  double _end;
  SpringDescription _spring = Springs.slide;
  Duration _last = Duration.zero;

  void chase(double end, SpringDescription spring) {
    _end = end;
    _spring = spring;
    if (!_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    }
  }

  void jump(double to) {
    _ticker.stop();
    velocity = 0;
    value = _end = to;
    notifyListeners();
  }

  void _tick(Duration now) {
    // after a hiccup it goes on from where it was, instead of leaping
    final step = min((now - _last).inMicroseconds / 1e6, 0.034);
    _last = now;
    if (step <= 0) return;
    final spring = SpringSimulation(_spring, value, _end, velocity);
    value = spring.x(step);
    velocity = spring.dx(step);
    if ((value - _end).abs() < 0.0008 && velocity.abs() < 0.01) {
      value = _end;
      velocity = 0;
      _ticker.stop();
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }
}

bool _still(BuildContext context) => MediaQuery.disableAnimationsOf(context);

/// Moves to [value] on a spring whenever it changes.
class SpringTo extends StatefulWidget {
  final double value;
  final SpringDescription? spring;
  final Widget? child;
  final ValueWidgetBuilder<double> builder;
  const SpringTo(
      {super.key,
      required this.value,
      required this.builder,
      this.spring,
      this.child});

  @override
  State<SpringTo> createState() => _SpringToState();
}

class _SpringToState extends State<SpringTo>
    with SingleTickerProviderStateMixin {
  late final _at =
      AnimationController.unbounded(vsync: this, value: widget.value);

  @override
  void didUpdateWidget(SpringTo old) {
    super.didUpdateWidget(old);
    if (old.value == widget.value) return;
    if (_still(context)) {
      _at.value = widget.value;
    } else {
      _at.animateWith(SpringSimulation(widget.spring ?? Springs.jiggle,
          _at.value, widget.value, _at.velocity));
    }
  }

  @override
  void dispose() {
    _at.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
      animation: _at,
      child: widget.child,
      builder: (context, child) => widget.builder(context, _at.value, child));
}

/// Presses in while touched and wobbles back. Inside a [Glide] it also answers
/// to a finger that slides over it or past it. With [pressed] 1 it stays still.
class Bouncy extends StatefulWidget {
  final Widget child;
  final double pressed;

  /// A swipe may begin here, as it is more than a button.
  final bool swipes;
  const Bouncy(
      {Key? key, required this.child, this.pressed = 0.95, this.swipes = false})
      : super(key: key);

  /// How large the one around [context] is drawn just now.
  static double sizeOf(BuildContext context) =>
      context.findAncestorStateOfType<_BouncyState>()?._size.value ?? 1;

  @override
  State<Bouncy> createState() => _BouncyState();
}

class _BouncyState extends State<Bouncy> with TickerProviderStateMixin {
  late final AnimationController _size;
  late final Chaser _near; // 0 to 1, how close a gliding finger is
  late final Chaser _swell; // the same, but not for the one below the finger
  GlideFinger? _finger;
  Offset _start = Offset.zero;
  Offset _lean = Offset.zero;
  double _grow = 0; // how much it swells at most
  bool _down = false;
  bool _over = false; // a gliding finger is on it
  bool _in = false; // pressed in, or on its way there

  bool get _inert => widget.pressed >= 1;

  @override
  void initState() {
    super.initState();
    _size = AnimationController.unbounded(vsync: this, value: 1);
    _near = Chaser(this, 0);
    _swell = Chaser(this, 0);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final finger = Glide.of(context);
    if (finger == _finger) return;
    _finger?.removeListener(_glide);
    _finger = finger?..addListener(_glide);
  }

  @override
  void didUpdateWidget(Bouncy old) {
    super.didUpdateWidget(old);
    if (_inert && old.pressed < 1) {
      _down = _over = false;
      _near.chase(0, Springs.jiggle);
      _swell.chase(0, Springs.jiggle);
      _press();
    }
  }

  @override
  void dispose() {
    _finger?.removeListener(_glide);
    _size.dispose();
    _near.dispose();
    _swell.dispose();
    super.dispose();
  }

  void _glide() {
    if (!mounted || _inert) return;
    final at = _finger?.value;
    var near = 0.0;
    var over = false;
    if (at != null) {
      final box = context.findRenderObject();
      if (box is! RenderBox || !box.hasSize) return;
      final place = Offset.zero & box.size;
      final finger = box.globalToLocal(at);
      over = place.contains(finger);
      final away = Offset(max(0, max(-finger.dx, finger.dx - place.width)),
              max(0, max(-finger.dy, finger.dy - place.height)))
          .distance;
      near = (1 - away / 64).clamp(0.0, 1.0).toDouble();
      if (near > 0) {
        final to = finger - place.center;
        _lean = Offset((to.dx * 0.12).clamp(-5.0, 5.0).toDouble(),
            (to.dy * 0.12).clamp(-5.0, 5.0).toDouble());
        // a wide button grows as many points as a small one
        _grow = min(0.12, 9 / place.longestSide);
      }
    }
    if (over != _over) {
      if (over) Buzz.tick();
      _over = over;
      _press();
    }
    if (_still(context)) return;
    final spring = at == null ? Springs.jiggle : Springs.glide;
    if (near > 0 || _near.value != 0) _near.chase(near, spring);
    final swell = over ? 0.0 : near;
    if (swell > 0 || _swell.value != 0) _swell.chase(swell, spring);
  }

  void _press({bool tapped = false}) {
    final press = !_inert && (_down || _over);
    if (press == _in || !mounted) return;
    _in = press;
    final to = press ? widget.pressed : 1.0;
    if (_still(context)) {
      _size.value = to;
      return;
    }
    final deep = 1 - widget.pressed;
    // a tap can be too quick to be seen going in, so it gets a push
    final quick = tapped && 1 - _size.value < deep * 0.5;
    _size.animateWith(SpringSimulation(
        press && !_over ? Springs.follow : Springs.jiggle,
        _size.value,
        to,
        quick ? -38 * deep : _size.velocity));
  }

  void _set(bool down, {bool tapped = false}) {
    if (down == _down) return;
    _down = down;
    _press(tapped: tapped);
  }

  @override
  Widget build(BuildContext context) => Listener(
        onPointerDown: (e) {
          if (!widget.swipes) _finger?.onButton = e.pointer;
          if (_inert) return;
          _start = e.position;
          _set(true);
        },
        onPointerMove: (e) {
          if ((e.position - _start).distance > 12) _set(false); // a scroll
        },
        onPointerUp: (_) => _set(false, tapped: true),
        onPointerCancel: (_) => _set(false),
        child: AnimatedBuilder(
          animation: Listenable.merge([_size, _near, _swell]),
          child: widget.child,
          builder: (_, child) {
            final size = _size.value * (1 + _grow * _swell.value);
            final lean = _lean * _near.value;
            return Transform(
                alignment: Alignment.center,
                transform: Matrix4.diagonal3Values(size, size, 1)
                  ..setTranslationRaw(lean.dx, lean.dy, 0),
                child: child);
          },
        ),
      );
}

/// Opens when it gets a [child] and folds away when that is gone, while what is
/// below slides after it with a little bounce. Shadows are not cut off.
class Fold extends StatelessWidget {
  final Widget? child;
  const Fold(this.child, {super.key});

  @override
  Widget build(BuildContext context) => AnimatedSize(
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutBack,
        alignment: Alignment.topCenter,
        clipBehavior: Clip.none,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          reverseDuration: const Duration(milliseconds: 90),
          transitionBuilder: bounceIn,
          layoutBuilder: (now, _) => now ?? const SizedBox(),
          child: child ?? const SizedBox(width: double.infinity),
        ),
      );
}

/// Springs into place when it is first shown, [delay] after that. With [on]
/// false it is simply there.
class Arrive extends StatefulWidget {
  final Duration delay;
  final bool on;
  final double from; // size to start with
  final double rise; // how far below it starts
  final Alignment alignment;
  final Widget child;
  const Arrive(
      {super.key,
      required this.child,
      this.delay = Duration.zero,
      this.on = true,
      this.from = 0.88,
      this.rise = 26,
      this.alignment = Alignment.center});

  @override
  State<Arrive> createState() => _ArriveState();
}

class _ArriveState extends State<Arrive> with SingleTickerProviderStateMixin {
  late final _at = AnimationController.unbounded(
      vsync: this, value: widget.on ? 0 : 1);
  Timer? _wait;

  @override
  void initState() {
    super.initState();
    if (widget.on) _wait = Timer(widget.delay, _go);
  }

  void _go() {
    if (!mounted) return;
    _still(context)
        ? _at.value = 1
        : _at.animateWith(SpringSimulation(Springs.slide, 0, 1, 0));
  }

  @override
  void dispose() {
    _wait?.cancel();
    _at.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _at,
        child: widget.child,
        builder: (_, child) => Transform.translate(
          offset: Offset(0, (1 - _at.value) * widget.rise),
          child: Transform.scale(
              alignment: widget.alignment,
              scale: widget.from + (1 - widget.from) * _at.value,
              child: child),
        ),
      );
}

/// For [AnimatedSwitcher]: the new one bounces in while the old one goes.
Widget bounceIn(Widget child, Animation<double> t) => FadeTransition(
      opacity: t,
      child: ScaleTransition(
          scale: Tween(begin: 0.86, end: 1.0)
              .animate(t.drive(CurveTween(curve: Curves.easeOutBack))),
          child: child),
    );

/// Where a highlight is on a bar of [size] with [count] places. It is drawn out
/// by [stretch] (0 to 1) on the way. When it bounces at either end it squeezes
/// against the edge, so it never leaves the bar.
Rect bubbleAt(double position, int count, Size size, double stretch) {
  final inside = position.clamp(0.0, count - 1.0).toDouble();
  final middle = inside + (position - inside) * 0.5 + 0.5;
  final long = 0.24 * stretch.clamp(0.0, 1.0);
  final half = (1 + long) / 2;
  final place = size.width / count;
  final left = max(0.0, middle - half) * place;
  final right = min(count.toDouble(), middle + half) * place;
  return Rect.fromLTRB(left, size.height * long * 0.3,
      max(left + place * 0.6, right), size.height * (1 - long * 0.3));
}

/// Page swipes that overshoot a little before they settle.
class BouncyPagePhysics extends PageScrollPhysics {
  const BouncyPagePhysics({super.parent});

  @override
  BouncyPagePhysics applyTo(ScrollPhysics? ancestor) =>
      BouncyPagePhysics(parent: buildParent(ancestor));

  @override
  SpringDescription get spring =>
      const SpringDescription(mass: 0.6, stiffness: 220, damping: 16);

  // Done when nobody can see it move any more. Until then, nothing on a page
  // can be touched.
  @override
  Tolerance toleranceFor(ScrollMetrics metrics) =>
      const Tolerance(distance: 0.8, velocity: 14);
}

/// Rubber band at the edges with a spring that overshoots on the way back.
class JellyPhysics extends BouncingScrollPhysics {
  const JellyPhysics({super.parent});

  @override
  JellyPhysics applyTo(ScrollPhysics? ancestor) =>
      JellyPhysics(parent: buildParent(ancestor));

  @override
  SpringDescription get spring => SpringDescription.withDampingRatio(
      mass: 0.6, stiffness: 190, ratio: 0.52);
}

/// How far a highlight between two places is stretched, from 0 to 1.
double stretchAt(double position) =>
    sin(pi * (position - position.floorToDouble())).abs();

/// How far [page] is from the middle, from -1 (left) to 1 (right).
double _offsetOf(PageController controller, int page) {
  if (!controller.hasClients || !controller.position.haveDimensions) return 0;
  return (page - (controller.page ?? 0.0)).clamp(-1.0, 1.0).toDouble();
}

class _WaveScope extends InheritedWidget {
  final PageController controller;
  final int page;
  const _WaveScope(
      {required this.controller, required this.page, required super.child});

  @override
  bool updateShouldNotify(_WaveScope old) =>
      controller != old.controller || page != old.page;
}

/// One page of a [PageView]. While swiping it shrinks a little, and the [Wave]s
/// inside it ripple. It also stays alive when out of sight.
class WavyPage extends StatefulWidget {
  final PageController controller;
  final int page;
  final Widget child;
  const WavyPage(
      {Key? key,
      required this.controller,
      required this.page,
      required this.child})
      : super(key: key);

  @override
  State<WavyPage> createState() => _WavyPageState();
}

class _WavyPageState extends State<WavyPage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return _WaveScope(
      controller: widget.controller,
      page: widget.page,
      child: AnimatedBuilder(
        animation: widget.controller,
        child: RepaintBoundary(child: widget.child),
        builder: (context, child) {
          final away = _offsetOf(widget.controller, widget.page).abs();
          // no fading: that would draw two whole screens twice in every frame
          return Transform.scale(scale: 1 - away * 0.06, child: child);
        },
      ),
    );
  }
}

/// While pages are swiped, deeper items trail behind, so the screen ripples
/// like the notification panel. [depth] 0 moves with the page, 1 trails most.
class Wave extends StatelessWidget {
  final double depth;
  final Widget child;
  const Wave({Key? key, required this.depth, required this.child})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<_WaveScope>();
    if (scope == null) return child;
    return AnimatedBuilder(
      animation: scope.controller,
      child: child,
      builder: (context, child) => Transform.translate(
          offset:
              Offset(_offsetOf(scope.controller, scope.page) * depth * 110, 0),
          child: child),
    );
  }
}

class _PullScope extends InheritedWidget {
  final ValueNotifier<double> pull;
  const _PullScope({required this.pull, required super.child});

  @override
  bool updateShouldNotify(_PullScope old) => pull != old.pull;
}

/// A row of a [JellyScroll] list. It ripples sideways when pages are swiped,
/// and the gaps spread in a wave when the list is pulled down.
class WavyRow extends StatelessWidget {
  final int row;
  final Widget child;
  const WavyRow({Key? key, required this.row, required this.child})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    // goes 0 1 2 3 4 3 2 1 and round again, so it also flows further down
    final step = row % 8;
    final wave =
        Wave(depth: (step > 4 ? 8 - step : step) / 4, child: child);
    final pull =
        context.dependOnInheritedWidgetOfExactType<_PullScope>()?.pull;
    if (pull == null) return wave;
    final factor = 0.24 + min(row, 4) * 0.14;
    return ValueListenableBuilder<double>(
      valueListenable: pull,
      child: wave,
      builder: (_, value, child) => Transform.translate(
          offset: Offset(0, value * factor), child: child),
    );
  }
}

/// Wraps a springy list: the wave when pulled, pull to refresh when
/// [onRefresh] is given, and a "To top" button after about a screen.
/// The list must use the controller it is given and [physics].
class JellyScroll extends StatefulWidget {
  static const physics = JellyPhysics(parent: AlwaysScrollableScrollPhysics());

  final Future<void> Function()? onRefresh;
  final Widget Function(ScrollController controller) builder;
  const JellyScroll({Key? key, required this.builder, this.onRefresh})
      : super(key: key);

  @override
  State<JellyScroll> createState() => _JellyScrollState();
}

class _JellyScrollState extends State<JellyScroll>
    with SingleTickerProviderStateMixin {
  static const _threshold = 80.0;
  final _scroll = ScrollController();
  final _pull = ValueNotifier<double>(0);
  final _far = ValueNotifier(false); // more than a screen down
  late final AnimationController _spin;
  bool _armed = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _spin = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900));
    _scroll.addListener(() =>
        _far.value = _scroll.offset > _scroll.position.viewportDimension);
  }

  @override
  void dispose() {
    _scroll.dispose();
    _pull.dispose();
    _far.dispose();
    _spin.dispose();
    super.dispose();
  }

  void _toTop() {
    Buzz.tap();
    // skip most of a long way, so the last stretch can be seen going by
    final near = _scroll.position.viewportDimension * 3;
    if (_scroll.offset > near) _scroll.jumpTo(near);
    _scroll.animateTo(0,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOutCubic);
  }

  bool _onScroll(ScrollNotification n) {
    if (n.depth != 0 || n.metrics.axis != Axis.vertical) return false;
    final pull = max(0.0, n.metrics.minScrollExtent - n.metrics.pixels);
    _pull.value = pull;
    if (widget.onRefresh != null && n is ScrollUpdateNotification) {
      if (n.dragDetails != null) {
        final armed = pull > _threshold;
        if (armed && !_armed) Buzz.firm();
        _armed = armed;
      } else if (_armed) {
        _refresh(); // the finger let go far enough down
      }
    }
    return false;
  }

  Future<void> _refresh() async {
    _armed = false;
    if (_busy) return;
    setState(() => _busy = true);
    _spin.repeat();
    try {
      await widget.onRefresh!();
    } finally {
      if (mounted) {
        _spin.stop();
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return _PullScope(
      pull: _pull,
      child: Stack(fit: StackFit.expand, children: [
        NotificationListener<ScrollNotification>(
            onNotification: _onScroll, child: widget.builder(_scroll)),
        if (widget.onRefresh != null)
          Positioned(top: 6, left: 0, right: 0, child: _spinner()),
        Positioned(
            top: 8, left: 0, right: 0, child: Center(child: _topButton())),
      ]),
    );
  }

  Widget _spinner() {
    return IgnorePointer(
      child: Center(
        child: ValueListenableBuilder<double>(
          valueListenable: _pull,
          builder: (_, pull, __) {
            final t =
                _busy ? 1.0 : (pull / _threshold).clamp(0.0, 1.0).toDouble();
            if (t == 0) return const SizedBox.shrink();
            return Transform.scale(
              scale: Curves.easeOutBack.transform(t),
              child: Glass(
                radius: BorderRadius.circular(20),
                child: Padding(
                  padding: const EdgeInsets.all(9),
                  child: RotationTransition(
                    turns: _busy ? _spin : AlwaysStoppedAnimation(pull / 160),
                    child: const Icon(Icons.refresh_rounded, size: 20),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _topButton() {
    final color = Theme.of(context).colorScheme.onSurface;
    return ValueListenableBuilder<bool>(
      valueListenable: _far,
      builder: (context, far, _) => AnimatedSwitcher(
        duration: const Duration(milliseconds: 260),
        switchInCurve: Curves.easeOutBack,
        transitionBuilder: (child, t) => ScaleTransition(
            scale: t, child: FadeTransition(opacity: t, child: child)),
        child: !far
            ? const SizedBox.shrink()
            : Bouncy(
                child: Glass(
                  radius: BorderRadius.circular(22),
                  child: Material(
                    type: MaterialType.transparency,
                    child: InkWell(
                      onTap: _toTop,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 18, vertical: 11),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(Icons.arrow_upward_rounded,
                              size: 18, color: color),
                          const SizedBox(width: 6),
                          Text('To top',
                              style: TextStyle(
                                  color: color,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600)),
                        ]),
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}
