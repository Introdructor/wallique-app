import 'dart:math';

import 'package:flutter/material.dart';
import 'package:wallique/widgets/side_panel.dart';
import 'package:wallique/widgets/tab_bar.dart';

/// The floating tab bar in its place at the bottom of the home screen.
///
/// A page that opens above the home screen would cover the bar and cut it in
/// two on the way. So for that time this one is hidden, and the page draws the
/// same bar on top of itself and lets it glide out of the way.
class HomeBar extends StatefulWidget {
  final PageController pages;
  final ValueChanged<int> onTap;
  const HomeBar({super.key, required this.pages, required this.onTap});

  /// The one on screen, if there is a home screen.
  static HomeBarState? now;

  static Widget _place(BuildContext context, Widget bar) => Positioned(
        left: 46,
        right: 46,
        bottom: MediaQuery.paddingOf(context).bottom + 16,
        child: Center(
          child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320), child: bar),
        ),
      );

  /// The bar while a page has opened to [t], or null when it is out of sight.
  /// It has gone when that is [by].
  static Widget? passing(BuildContext context, double t, {double by = 0.8}) {
    final pages = now?.widget.pages;
    final gone = (t / by).clamp(0.0, 1.0).toDouble();
    if (pages == null || gone == 1) return null;
    final far = 88 + MediaQuery.paddingOf(context).bottom;
    return _place(
        context,
        Transform.translate(
            offset: Offset(0, far * gone),
            child: IgnorePointer(
                child: ExcludeSemantics(
                    child: FloatingTabBar(
                        controller: pages, onTap: (_) {})))));
  }

  @override
  State<HomeBar> createState() => HomeBarState();
}

class HomeBarState extends State<HomeBar> {
  final _away = ValueNotifier(false);
  Object? _by; // the page that draws it instead

  /// The home screen.
  ModalRoute<Object?>? route;

  bool get away => _away.value;

  /// The side menu lies over it, so it stays where it is.
  bool get underMenu => SidePanel.of(context)?.isOpen ?? false;

  @override
  void initState() {
    super.initState();
    HomeBar.now = this;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    route = ModalRoute.of(context);
  }

  @override
  void dispose() {
    if (HomeBar.now == this) HomeBar.now = null;
    _away.dispose();
    super.dispose();
  }

  void cover(Object page) {
    if (!mounted) return;
    _by = page;
    _away.value = true;
  }

  void uncover(Object page) {
    if (!mounted || _by != page) return;
    _by = null;
    _away.value = false;
  }

  @override
  Widget build(BuildContext context) => HomeBar._place(
        context,
        ValueListenableBuilder<bool>(
          valueListenable: _away,
          child: FloatingTabBar(controller: widget.pages, onTap: widget.onTap),
          builder: (_, away, bar) => Visibility(
              visible: !away,
              maintainState: true,
              maintainAnimation: true,
              maintainSize: true,
              child: bar!),
        ),
      );
}

/// 0 before [from], 1 after [to] and evenly in between.
double phase(double t, double from, double to) =>
    min(1.0, max(0.0, (t - from) / (to - from)));
