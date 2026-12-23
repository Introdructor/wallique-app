import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wallique/utils/haptics.dart';
import 'package:wallique/widgets/glass.dart';

/// Shrinks a little while touched and springs back.
class Bouncy extends StatefulWidget {
  final Widget child;
  final double pressed;
  const Bouncy({Key? key, required this.child, this.pressed = 0.95})
      : super(key: key);

  @override
  State<Bouncy> createState() => _BouncyState();
}

class _BouncyState extends State<Bouncy> {
  bool _down = false;
  Offset _start = Offset.zero;

  void _set(bool down) {
    if (mounted && down != _down) setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) => Listener(
        onPointerDown: (e) {
          _start = e.position;
          _set(true);
        },
        onPointerMove: (e) {
          if ((e.position - _start).distance > 12) _set(false); // a scroll
        },
        onPointerUp: (_) => _set(false),
        onPointerCancel: (_) => _set(false),
        child: AnimatedScale(
          scale: _down ? widget.pressed : 1,
          duration: Duration(milliseconds: _down ? 90 : 450),
          curve: _down ? Curves.easeOut : Curves.elasticOut,
          child: widget.child,
        ),
      );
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

/// One page of a [PageView]. While swiping it shrinks and fades a little, and
/// the [Wave]s inside it ripple. It also stays alive when out of sight.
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
        child: widget.child,
        builder: (context, child) {
          final away = _offsetOf(widget.controller, widget.page).abs();
          return Opacity(
            opacity: 1 - away * 0.5,
            child: Transform.scale(scale: 1 - away * 0.06, child: child),
          );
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
        if (armed && !_armed) HapticFeedback.mediumImpact();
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
