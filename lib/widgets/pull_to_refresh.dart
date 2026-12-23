import 'dart:math';

import 'package:flutter/material.dart';
import 'package:wallique/utils/haptics.dart';

/// Lets a page that fits the screen be pulled down to refresh it. The gap above
/// it stays open while loading and then shows what [onRefresh] has to say.
class PullToRefresh extends StatefulWidget {
  final Future<String> Function() onRefresh;
  final Widget child;
  const PullToRefresh({Key? key, required this.onRefresh, required this.child})
      : super(key: key);

  @override
  State<PullToRefresh> createState() => _PullToRefreshState();
}

class _PullToRefreshState extends State<PullToRefresh>
    with TickerProviderStateMixin {
  static const _threshold = 80.0;
  static const _gap = 48.0; // left open while loading

  final _pull = ValueNotifier<double>(0);
  late final _hold = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 320));
  late final _spin = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 900));
  late final _moves = Listenable.merge([_pull, _hold]);
  bool _armed = false;
  bool _busy = false;
  String? _result;

  @override
  void dispose() {
    _hold.dispose();
    _spin.dispose();
    _pull.dispose();
    super.dispose();
  }

  double get _held => Curves.easeInOut.transform(_hold.value) * _gap;

  bool _onScroll(ScrollNotification n) {
    if (n.depth != 0 || n.metrics.axis != Axis.vertical) return false;
    final pull = max(0.0, n.metrics.minScrollExtent - n.metrics.pixels);
    _pull.value = pull;
    if (_busy || n is! ScrollUpdateNotification) return false;
    if (n.dragDetails != null) {
      final armed = pull > _threshold;
      if (armed && !_armed) Buzz.firm();
      _armed = armed;
    } else if (_armed) {
      _refresh(); // the finger let go far enough down
    }
    return false;
  }

  Future<void> _refresh() async {
    _armed = false;
    setState(() => _busy = true);
    _hold.value = 1;
    _spin.repeat();
    // at least a moment, so that a fast answer does not just flash by
    final moment = Future<void>.delayed(const Duration(milliseconds: 700));
    final result = await widget.onRefresh();
    await moment;
    if (!mounted) return;
    _spin.stop();
    Buzz.tap();
    setState(() => _result = result);
    await Future.delayed(const Duration(milliseconds: 1500));
    if (!mounted) return;
    await _hold.reverse();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _result = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Stack(fit: StackFit.expand, children: [
      NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: ScrollConfiguration(
          behavior: ScrollConfiguration.of(context)
              .copyWith(overscroll: false, scrollbars: false),
          child: LayoutBuilder(
            builder: (_, space) => SingleChildScrollView(
              primary: false,
              physics: const _DownOnly(parent: AlwaysScrollableScrollPhysics()),
              child: SizedBox(
                height: space.maxHeight,
                child: AnimatedBuilder(
                  animation: _moves,
                  child: widget.child,
                  // only what the finger does not hold open already
                  builder: (_, child) => Transform.translate(
                      offset: Offset(0, max(0.0, _held - _pull.value)),
                      child: child),
                ),
              ),
            ),
          ),
        ),
      ),
      Positioned(
        top: 16,
        left: 0,
        right: 0,
        child: IgnorePointer(
          child: AnimatedBuilder(
              animation: _moves, builder: (context, _) => _label(context)),
        ),
      ),
    ]);
  }

  Widget _label(BuildContext context) {
    final pull = _pull.value;
    final shown = ((max(pull, _held) - 32) / 16).clamp(0.0, 1.0).toDouble();
    if (shown == 0) return const SizedBox.shrink();
    final color = Theme.of(context).colorScheme.primary;
    final text = _result ??
        (_busy
            ? 'Looking for new wallpapers'
            : pull > _threshold
                ? 'Release to refresh'
                : 'Pull to refresh');
    return Opacity(
      opacity: shown,
      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        if (_result == null) ...[
          RotationTransition(
            turns: _busy ? _spin : AlwaysStoppedAnimation(pull / 160),
            child: Icon(Icons.refresh_rounded, size: 18, color: color),
          ),
          const SizedBox(width: 8),
        ],
        Semantics(
          liveRegion: _busy,
          child: Text(text,
              style: TextStyle(
                  color: color, fontSize: 13, fontWeight: FontWeight.w600)),
        ),
      ]),
    );
  }
}

/// Springs back after a pull down, and does not move up at all.
class _DownOnly extends BouncingScrollPhysics {
  const _DownOnly({super.parent});

  @override
  _DownOnly applyTo(ScrollPhysics? ancestor) =>
      _DownOnly(parent: buildParent(ancestor));

  @override
  double applyBoundaryConditions(ScrollMetrics position, double value) {
    final end = position.maxScrollExtent;
    return value > end && value > position.pixels
        ? value - max(position.pixels, end)
        : 0;
  }
}
