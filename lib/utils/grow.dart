import 'dart:math';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:wallique/models/wallpaper_model.dart';
import 'package:wallique/pages/details_page.dart';
import 'package:wallique/theme.dart';
import 'package:wallique/utils/cached_network_image.dart';
import 'package:wallique/widgets/glass.dart';

/// Every page opens the same way: what was touched grows into the page, and on
/// the way back the page shrinks into it again. [context] is that of the
/// touched thing; with [fromHere] false the page grows from the middle.
///
/// A touch does nothing while another page is opening, so a quick second tap
/// never opens a page twice.
Future<T?> growInto<T>(BuildContext context, Widget page,
    {double radius = 22, bool fromHere = true}) async {
  if (fromHere && ModalRoute.of(context)?.isCurrent == false) return null;
  FocusManager.instance.primaryFocus?.unfocus();
  return Navigator.of(context).push(
      GrowRoute<T>(page, source: fromHere ? context : null, radius: radius));
}

/// Opens [wall] from the card with that [context]. The picture itself grows and
/// keeps its round corners. [zoom] is how much larger than its frame the card
/// draws it.
Future<void> openWallpaper(BuildContext context, Wallpaper wall,
    {double radius = 22, double zoom = 1}) async {
  if (ModalRoute.of(context)?.isCurrent == false) return;
  FocusManager.instance.primaryFocus?.unfocus();
  await Navigator.of(context).push(GrowRoute<void>(
      DetailsPage(wallpaper: wall),
      source: context,
      radius: radius,
      zoom: zoom,
      cover: Colors.black,
      picture: FlyingPicture(wall.thumbnail)));
}

/// The small picture of a wallpaper, there at once when a card has shown it.
class FlyingPicture extends StatelessWidget {
  final String url;
  const FlyingPicture(this.url, {super.key});

  @override
  Widget build(BuildContext context) => Image(
        // the same width as the cards use, so that it is not decoded again
        image: ResizeImage(
            CachedNetworkImageProvider(url,
                cacheManager: CustomCacheManager.instance),
            width: 540),
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        gaplessPlayback: true,
        excludeFromSemantics: true,
        errorBuilder: (_, __, ___) => const SizedBox.expand(),
      );
}

class GrowRoute<T> extends PageRoute<T> {
  final Widget page;
  final BuildContext? source;
  final double radius; // of the touched thing

  /// Lies over the page while it moves; the app's own background without it.
  final Color? cover;

  /// Shown instead of the page until that has opened.
  final Widget? picture;
  final double zoom;

  /// The page no longer looks like [picture], so it closes without it.
  bool plain = false;

  GrowRoute(this.page,
      {this.source,
      this.radius = 22,
      this.cover,
      this.picture,
      this.zoom = 1,
      super.fullscreenDialog});

  Rect? _from;

  /// Where the touched thing is now. It may have moved since, or be gone.
  void _measure() {
    final source = this.source;
    if (source == null || !source.mounted) return;
    final box = source.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return;
    _from = MatrixUtils.transformRect(
        box.getTransformTo(null), Offset.zero & box.size);
  }

  @override
  void install() {
    _measure();
    super.install();
  }

  @override
  bool didPop(T? result) {
    _measure();
    return super.didPop(result);
  }

  @override
  Color? get barrierColor => null;
  @override
  String? get barrierLabel => null;
  @override
  bool get maintainState => true;
  @override
  Duration get transitionDuration => const Duration(milliseconds: 480);
  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 400);

  // The theme gives other pages this background with their transition.
  @override
  Widget buildPage(BuildContext context, Animation<double> animation,
          Animation<double> secondaryAnimation) =>
      AppBackground(child: page);

  @override
  Widget buildTransitions(BuildContext context, Animation<double> animation,
      Animation<double> secondaryAnimation, Widget child) {
    final screen = Offset.zero & MediaQuery.sizeOf(context);
    final from = _from ??
        Rect.fromCenter(
            center: screen.center,
            width: screen.width * 0.5,
            height: screen.height * 0.3);
    final scheme = Theme.of(context).colorScheme;
    return _Growing(
        animation: animation,
        screen: screen,
        from: from,
        radius: min(radius, from.shortestSide / 2),
        cover: cover ??
            (scheme.brightness == Brightness.dark
                ? Colors.black
                : scheme.surface),
        picture: plain ? null : picture,
        zoom: zoom,
        child: child);
  }
}

double _part(double t, double from, double to) =>
    ((t - from) / (to - from)).clamp(0.0, 1.0).toDouble();

/// How round the corners are when a page has opened to [t]: rounder on the way,
/// and square only once its edges have reached those of the screen. Any earlier
/// and sharp corners would show inside the screen.
double cornerAt(double t, double radius) =>
    (radius + (42 - radius) * t) * (1 - _part(t, 0.985, 1));

/// Only a shape, a clip and a move are drawn: nothing is faded as a whole,
/// because that would draw the page twice in every frame.
class _Growing extends StatelessWidget {
  final Animation<double> animation;
  final Rect screen, from;
  final double radius;
  final Color cover;
  final Widget? picture;
  final double zoom;
  final Widget child;
  const _Growing(
      {required this.animation,
      required this.screen,
      required this.from,
      required this.radius,
      required this.cover,
      required this.picture,
      required this.zoom,
      required this.child});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) {
        final closing = animation.status == AnimationStatus.reverse;
        final t =
            (closing ? Curves.fastOutSlowIn.flipped : Curves.fastOutSlowIn)
                .transform(animation.value.clamp(0.0, 1.0).toDouble());
        final done = animation.isCompleted;
        final picture = done ? null : this.picture;
        final rect = done ? screen : Rect.lerp(from, screen, t)!;
        final round = done ? 0.0 : cornerAt(t, radius);
        // The page is under a veil of plain colour that lifts as it grows,
        // and below that the empty shape melts into the page behind.
        final shape = picture != null || done ? 1.0 : _part(t, 0, 0.12);
        final veil = done ? 0.0 : 1 - _part(t, 0.12, 0.6);
        final hidden = picture != null || shape < 1;
        final size = 0.9 + 0.1 * t;
        final drift = (rect.center - screen.center) * 0.35;
        return Stack(fit: StackFit.expand, children: [
          IgnorePointer(
              child: ColoredBox(color: Colors.black.withOpacity(0.4 * t))),
          Positioned.fromRect(
            rect: rect,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                    color: cover.withOpacity(shape),
                    borderRadius: BorderRadius.circular(round)),
              ),
            ),
          ),
          ClipRRect(
            clipper: _Window(rect, round),
            clipBehavior: done ? Clip.none : Clip.antiAlias,
            child: Stack(fit: StackFit.expand, children: [
              Opacity(
                opacity: hidden ? 0 : 1, // not drawn at all while hidden
                child: Transform(
                  transform: done
                      ? Matrix4.identity()
                      : (Matrix4.diagonal3Values(size, size, 1)
                        ..setTranslationRaw(
                            screen.width * (1 - size) / 2 + drift.dx,
                            screen.height * (1 - size) / 2 + drift.dy,
                            0)),
                  child: StillGlass(still: !done, child: child!),
                ),
              ),
              if (!hidden && veil > 0)
                IgnorePointer(
                    child: ColoredBox(color: cover.withOpacity(veil))),
              if (picture != null)
                Positioned.fromRect(
                  rect: rect,
                  child: IgnorePointer(
                    child: Transform.scale(
                        scale: zoom + (1 - zoom) * t, child: picture),
                  ),
                ),
            ]),
          ),
        ]);
      },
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
