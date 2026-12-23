import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:wallique/models/wallpaper_model.dart';
import 'package:wallique/pages/category/category_item_page.dart';
import 'package:wallique/pages/details_page.dart';
import 'package:wallique/theme.dart';
import 'package:wallique/utils/cached_network_image.dart';
import 'package:wallique/utils/motion.dart';
import 'package:wallique/utils/travel.dart';
import 'package:wallique/widgets/glass.dart';
import 'package:wallique/widgets/home_bar.dart';
import 'package:wallique/widgets/name_pill.dart';

/// Every page opens the same way: what was touched grows into the page, and on
/// the way back the page shrinks into it again. [context] is that of the
/// touched thing; with [fromHere] false the page grows from the middle.
///
/// A touch does nothing while another page is opening, so a quick second tap
/// never opens a page twice.
Future<T?> growInto<T>(BuildContext context, Widget page,
    {double radius = 22, bool fromHere = true}) async {
  if (fromHere && ModalRoute.of(context)?.isCurrent == false) return null;
  return _open(
      context,
      GrowRoute<T>(page, source: fromHere ? context : null, radius: radius));
}

/// Opens [wall] from the card with that [context]. The picture itself grows and
/// keeps its round corners. [zoom] is how much larger than its frame the card
/// draws it.
Future<void> openWallpaper(BuildContext context, Wallpaper wall,
    {double radius = 22, double zoom = 1}) async {
  if (ModalRoute.of(context)?.isCurrent == false) return;
  await _open(
      context,
      GrowRoute<void>(DetailsPage(wallpaper: wall),
          source: context,
          radius: radius,
          zoom: zoom,
          cover: Colors.black,
          picture: FlyingPicture(wall.thumbnail)));
}

/// Opens the category called [name] from its banner, whose picture is that of
/// the first of its [walls].
Future<void> openCategory(
    BuildContext context, String name, List<Wallpaper> walls) async {
  if (ModalRoute.of(context)?.isCurrent == false) return;
  final page = CategoryItemPage(title: name, selectedCatagory: name);
  await _open(
      context,
      GrowRoute<void>(page,
          source: context,
          travel: walls.isEmpty
              ? null
              : Travel(
                  picture: walls.first.thumbnail,
                  name: name,
                  detail: wallpapersIn(walls.length),
                  first: walls.first.name)));
}

String wallpapersIn(int count) =>
    count == 1 ? '1 wallpaper' : '$count wallpapers';

/// Has the first pictures ready by the time the finger lets go.
void warmUp(BuildContext context, List<Wallpaper> walls) {
  if (testPicture != null) return;
  for (final wall in walls.take(6)) {
    precacheImage(thumbnail(wall.thumbnail), context, onError: (_, __) {});
  }
}

Future<T?> _open<T>(BuildContext context, GrowRoute<T> route) {
  FocusManager.instance.primaryFocus?.unfocus();
  return Navigator.of(context).push(route);
}

/// The small picture of a wallpaper, there at once when a card has shown it.
class FlyingPicture extends StatelessWidget {
  final String url;
  final Animation<double>? opacity;
  const FlyingPicture(this.url, {super.key, this.opacity});

  @override
  Widget build(BuildContext context) =>
      testPicture?.call(url) ??
      Image(
        image: thumbnail(url),
        opacity: opacity,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        gaplessPlayback: true,
        excludeFromSemantics: true,
        errorBuilder: (_, __, ___) => const SizedBox.expand(),
      );
}

/// Told to the page of a wallpaper: while [picture] is true, the flying picture
/// takes the place of its own, and only its controls are to be seen.
class InFlight extends InheritedWidget {
  final bool picture;
  const InFlight({super.key, required this.picture, required super.child});

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<InFlight>()?.picture ?? false;

  @override
  bool updateShouldNotify(InFlight old) => picture != old.picture;
}

/// Ends where it is, at once.
class _Stop extends Simulation {
  final double at;
  _Stop(this.at);
  @override
  double x(double time) => at;
  @override
  double dx(double time) => 0;
  @override
  bool isDone(double time) => true;
}

class GrowRoute<T> extends PageRoute<T> {
  final Widget page;
  final BuildContext? source;
  final double radius; // of the touched thing

  /// Lies over the page while it moves; the app's own background without it.
  final Color? cover;

  /// Shown below the page until that has opened. The page has a background of
  /// its own, which it leaves out with [InFlight].
  final Widget? picture;
  final double zoom;

  /// The picture of the touched banner goes to its own place on the page.
  final Travel? travel;

  /// The page no longer looks like [picture], so it closes without it.
  bool plain = false;

  GrowRoute(this.page,
      {this.source,
      this.radius = 22,
      this.cover,
      this.picture,
      this.zoom = 1,
      this.travel,
      super.fullscreenDialog});

  static GrowRoute<Object?>? _leaving; // the page that is closing

  Rect? _from;
  double _start = 0, _speed = 0; // when it takes over from a closing page
  bool _dropped = false;
  Route<Object?>? _below;
  bool _bar = false; // it draws the tab bar while it moves

  double get _now => controller?.value ?? 0;
  double get _velocity => controller?.velocity ?? 0;

  /// Where the touched thing is now. It may have moved since, or be gone.
  void _measure() {
    final source = this.source;
    if (source == null || !source.mounted) return;
    final box = source.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return;
    final seen = MatrixUtils.transformRect(
        box.getTransformTo(null), Offset.zero & box.size);
    // at its full size, although the finger may still press it in
    final size = Bouncy.sizeOf(source);
    _from = Rect.fromCenter(
        center: seen.center,
        width: seen.width / size,
        height: seen.height / size);
  }

  // It may go past both ends, for the bounce.
  @override
  AnimationController createAnimationController() =>
      AnimationController.unbounded(vsync: navigator!, debugLabel: 'grow');

  @override
  Simulation? createSimulation({required bool forward}) {
    final to = forward ? 1.0 : 0.0;
    if (WidgetsBinding
        .instance.platformDispatcher.accessibilityFeatures.disableAnimations) {
      return _Stop(to);
    }
    return SpringSimulation(
        Springs.page, _now, to, forward ? _speed : _velocity,
        snapToEnd: true,
        tolerance: const Tolerance(distance: 0.0012, velocity: 0.03));
  }

  /// Touched again while its page is still closing: that turns round.
  void _takeOver() {
    final leaving = _leaving;
    if (leaving == null) return;
    if (source != null && leaving.source == source) {
      _start = leaving._now;
      _speed = leaving._velocity;
    }
    leaving._drop();
  }

  @override
  void install() {
    _measure();
    _takeOver();
    super.install();
    controller!.addStatusListener(_changed);
    // Never exactly 0: a page would then stay out of sight for a frame, while
    // the tab bar below has gone already.
    controller!.value = max(_start, 0.0001);
  }

  void _changed(AnimationStatus status) {
    if (status != AnimationStatus.dismissed) return;
    if (_leaving == this) _leaving = null;
    HomeBar.now?.uncover(this);
  }

  /// Gives way to the page that takes over from it.
  void _drop() {
    _dropped = true;
    if (_leaving == this) _leaving = null;
    controller?.animateBackWith(_Stop(_now));
  }

  void _coverBar() {
    final bar = HomeBar.now;
    _bar = bar != null &&
        _below != null &&
        bar.route == _below &&
        !bar.underMenu;
    if (_bar) bar!.cover(this);
  }

  @override
  void didChangePrevious(Route<dynamic>? previousRoute) {
    super.didChangePrevious(previousRoute);
    _below = previousRoute;
    _coverBar();
  }

  @override
  bool didPop(T? result) {
    _measure();
    final travel = this.travel;
    if (travel != null) travel.stays = travel.offset > travel.home.height / 2;
    _leaving = this;
    _coverBar();
    return super.didPop(result);
  }

  @override
  void dispose() {
    if (_leaving == this) _leaving = null;
    super.dispose();
  }

  @override
  Color? get barrierColor => null;
  @override
  String? get barrierLabel => null;
  @override
  bool get maintainState => true;
  // the spring decides how long it takes
  @override
  Duration get transitionDuration => const Duration(milliseconds: 450);

  // The theme gives other pages this background with their transition.
  @override
  Widget buildPage(BuildContext context, Animation<double> animation,
      Animation<double> secondaryAnimation) {
    final travel = this.travel;
    if (travel == null) {
      return picture != null ? page : AppBackground(child: page);
    }
    travel.motion = animation;
    return TravelScope(travel: travel, child: page);
  }

  @override
  Widget buildTransitions(BuildContext context, Animation<double> animation,
      Animation<double> secondaryAnimation, Widget child) {
    if (_dropped) return const SizedBox.shrink();
    final screen = Offset.zero & MediaQuery.sizeOf(context);
    final from = _from ??
        Rect.fromCenter(
            center: screen.center,
            width: screen.width * 0.5,
            height: screen.height * 0.3);
    travel
      ?..banner = from
      ..screen = screen.size
      ..top = MediaQuery.paddingOf(context).top + kToolbarHeight;
    final scheme = Theme.of(context).colorScheme;
    return _Growing(
        route: this,
        animation: animation,
        screen: screen,
        from: from,
        radius: min(radius, from.shortestSide / 2),
        cover: cover ??
            (scheme.brightness == Brightness.dark
                ? Colors.black
                : scheme.surface),
        child: child);
  }
}

/// How round the corners are when a page has opened to [t]: rounder on the way,
/// and square only once its edges have reached those of the screen. Any earlier
/// and sharp corners would show inside the screen.
double cornerAt(double t, double radius) =>
    (radius + (42 - radius) * t) * (1 - phase(t, 0.985, 1));

/// Only shapes, clips and moves are drawn: nothing is faded as a whole, because
/// that would draw the page twice in every frame.
class _Growing extends StatefulWidget {
  final GrowRoute<Object?> route;
  final Animation<double> animation;
  final Rect screen, from;
  final double radius;
  final Color cover;
  final Widget child;
  const _Growing(
      {required this.route,
      required this.animation,
      required this.screen,
      required this.from,
      required this.radius,
      required this.cover,
      required this.child});

  @override
  State<_Growing> createState() => _GrowingState();
}

class _GrowingState extends State<_Growing> {
  bool _full = false; // it has filled the screen, and only settles now

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
      animation: widget.animation, child: widget.child, builder: _frame);

  Widget _frame(BuildContext context, Widget? child) {
    final route = widget.route, screen = widget.screen;
    final animation = widget.animation;
    if (route._dropped) return const SizedBox.shrink();
    final t = animation.value;
    final travel = route.travel;
    final travels = travel != null && !travel.stays;
    if (animation.status == AnimationStatus.forward) {
      if (t >= 1) _full = true;
    } else if (animation.status == AnimationStatus.reverse) {
      _full = false;
    }
    final rest = animation.isCompleted;
    final done = rest || (_full && !travels);
    final e = done ? 1.0 : t.clamp(0.0, 1.0).toDouble();

    final picture = done || route.plain ? null : route.picture;
    // a picture may shrink a little too far and spring back
    final rect = done
        ? screen
        : Rect.lerp(widget.from, screen, picture != null ? min(t, 1.0) : e)!;
    final round = done ? 0.0 : cornerAt(e, widget.radius);
    // a page without a picture comes out of plain colour in the first moments
    final bare = picture == null && travel == null && !done;
    final shape = bare ? phase(e, 0, 0.05) : 1.0;
    final veil = bare ? 1 - phase(e, 0.05, 0.4) : 0.0;
    final hidden = shape < 1;

    final Matrix4 move;
    if (done || rest || picture != null) {
      move = Matrix4.identity();
    } else if (travels) {
      final at = travel.pictureAt(t).topLeft - travel.home.topLeft;
      move = Matrix4.translationValues(at.dx, at.dy, 0);
    } else {
      // the page is one sheet, always as wide as the window it is seen through
      final size = rect.width / screen.width;
      move = Matrix4.diagonal3Values(size, size, 1)
        ..setTranslationRaw(rect.left, rect.top, 0);
    }
    final melts = travel != null && !travels && !done;
    final bar =
        done || !route._bar
            ? null
            // the controls of a wallpaper need the room for a moment longer
            : HomeBar.passing(context, e, by: route.picture == null ? 0.8 : 0.55);

    final body = Opacity(
      opacity: hidden ? 0 : 1, // not drawn at all while hidden
      child: Transform(
          transform: move,
          child: InFlight(
              picture: picture != null,
              child: StillGlass(
                  still: !done && picture == null, child: child!))),
    );

    return Stack(fit: StackFit.expand, children: [
      IgnorePointer(
          child: ColoredBox(color: Colors.black.withOpacity(0.4 * e))),
      Positioned.fromRect(
        rect: rect,
        child: IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
                color: widget.cover.withOpacity(shape),
                borderRadius: BorderRadius.circular(round)),
          ),
        ),
      ),
      ClipRRect(
        clipper: _Window(rect, round),
        clipBehavior: done ? Clip.none : Clip.antiAlias,
        child: Stack(fit: StackFit.expand, children: [
          IgnorePointer(
              child: travel == null
                  ? const SizedBox.shrink()
                  : const AppBackground(child: SizedBox.expand())),
          if (picture == null) body,
          if (!hidden && veil > 0)
            IgnorePointer(
                child: ColoredBox(color: widget.cover.withOpacity(veil))),
          if (picture != null)
            Positioned.fromRect(
              rect: rect,
              child: IgnorePointer(
                child: Transform.scale(
                    scale: route.zoom + (1 - route.zoom) * e, child: picture),
              ),
            ),
          if (melts)
            Positioned.fromRect(
              rect: rect,
              child: IgnorePointer(
                  child: FlyingPicture(travel.picture,
                      opacity: AlwaysStoppedAnimation(
                          1 - phase(e, 0.08, 0.5)))),
            ),
        ]),
      ),
      // its controls glide in and out above the picture
      if (picture != null) body,
      if (travels && !rest) _flying(travel, t, e),
      if (bar != null) bar,
    ]);
  }

  /// The picture on its way, with the name of the banner or its own.
  Widget _flying(Travel travel, double t, double e) {
    const corners = BorderRadius.all(Radius.circular(22));
    // The names keep the size of the card they belong to, at the lower left.
    Widget name(double seen, Size card, Widget pill) => Positioned(
          left: 0,
          bottom: 0,
          width: card.width,
          height: card.height,
          child: Opacity(opacity: seen, child: Stack(children: [pill])),
        );
    final before = 1 - phase(e, 0, 0.45), after = phase(e, 0.5, 1);
    return Positioned.fromRect(
      rect: travel.pictureAt(t),
      child: IgnorePointer(
        child: ExcludeSemantics(
          child: Container(
            foregroundDecoration: BoxDecoration(
                borderRadius: corners,
                border: Border.all(color: Colors.white.withOpacity(0.14))),
            child: ClipRRect(
              borderRadius: corners,
              child: Stack(
                  key: const ValueKey('travelling'),
                  fit: StackFit.expand,
                  clipBehavior: Clip.none,
                  children: [
                    FlyingPicture(travel.picture),
                    if (before > 0)
                      name(
                          before,
                          travel.banner.size,
                          NamePill(
                              imageUrl: travel.picture,
                              name: travel.name,
                              detail: travel.detail)),
                    if (after > 0)
                      name(
                          after,
                          travel.home.size,
                          NamePill(
                              imageUrl: travel.picture,
                              name: travel.first,
                              size: PillSize.small)),
                  ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _Window extends CustomClipper<RRect> {
  final Rect rect;
  final double round;
  const _Window(this.rect, this.round);

  @override
  RRect getClip(Size size) =>
      RRect.fromRectAndRadius(rect, Radius.circular(round));

  @override
  bool shouldReclip(_Window old) => old.rect != rect || old.round != round;
}
