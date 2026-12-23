import 'dart:math';
import 'dart:ui';

import 'package:flutter/material.dart';

/// A category opens by sending the picture of its banner to its own place, the
/// first in the grid. The other cards keep their gaps to it all the way, so the
/// page moves as one.
///
/// Every place is worked out from the layout of the page and never measured: a
/// page that is still moving would give the wrong ones.
class Travel {
  static const side = 15.0, gap = 10.0;

  final String picture;
  final String name; // on the banner
  final String detail;
  final String first; // name of the first wallpaper
  Travel(
      {required this.picture,
      required this.name,
      required this.detail,
      required this.first});

  /// Set by the page.
  ScrollController? scroll;

  /// Set by the route.
  Animation<double> motion = kAlwaysCompleteAnimation;
  Rect banner = Rect.zero;
  Size screen = Size.zero;
  double top = 0; // of the grid

  /// The page was scrolled away from the picture, so it does not travel back.
  bool stays = false;

  bool get moving => !stays && !motion.isCompleted;

  double get offset {
    final scroll = this.scroll;
    return scroll != null && scroll.hasClients ? scroll.offset : 0;
  }

  double get cardWidth => (screen.width - 2 * side - gap) / 2;

  /// Tall and shorter cards by turns, as [staggered] makes them.
  double heightOf(int index) => cardWidth * (index.isEven ? 2 : 1.5);

  /// Where the picture belongs on the page.
  Rect get home =>
      Rect.fromLTWH(side, top + side - offset, cardWidth, heightOf(0));

  /// Where the picture is when the page has opened to [t]; it may go a little
  /// past both ends.
  Rect pictureAt(double t) {
    final from = banner, to = home;
    return Rect.fromLTWH(
        lerpDouble(from.left, to.left, t)!,
        lerpDouble(from.top, to.top, t)!,
        lerpDouble(from.width, to.width, t)!,
        lerpDouble(from.height, to.height, t)!);
  }

  /// The columns of the first cards: each goes where the most room is.
  static List<int> columns(int count) {
    final ends = [0.0, 0.0];
    return [
      for (var i = 0; i < count; i++)
        () {
          final column = ends[1] < ends[0] ? 1 : 0;
          ends[column] += (i.isEven ? 2 : 1.5) + 0.06; // and the gap
          return column;
        }()
    ];
  }

  static const _most = 14; // more never fit on a screen
  static final _columns = columns(_most);

  /// Moves card [index] along with the picture.
  Matrix4 moveOf(int index, double t) {
    final picture = pictureAt(t), home = this.home;
    if (_columns[index] == 1) {
      return Matrix4.translationValues(picture.width - home.width, 0, 0);
    }
    // those below the picture are as wide as it is
    final size = max(0.1, picture.width / home.width);
    var here = picture.height + gap, rest = home.height + gap;
    for (var i = 1; i < index; i++) {
      if (_columns[i] == 1) continue;
      here += heightOf(i) * size + gap;
      rest += heightOf(i) + gap;
    }
    return Matrix4.diagonal3Values(size, size, 1)
      ..setTranslationRaw(0, here - rest, 0);
  }

  static Travel? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<TravelScope>()?.travel;
}

class TravelScope extends InheritedWidget {
  final Travel travel;
  const TravelScope({super.key, required this.travel, required super.child});

  @override
  bool updateShouldNotify(TravelScope old) => travel != old.travel;
}

/// Card [index] of a page that may open with a [Travel].
class TravelCard extends StatelessWidget {
  final int index;
  final Widget child;
  const TravelCard({super.key, required this.index, required this.child});

  @override
  Widget build(BuildContext context) {
    final travel = Travel.of(context);
    if (travel == null || index >= Travel._most) return child;
    return AnimatedBuilder(
      animation: travel.motion,
      child: child,
      builder: (_, child) {
        final moving = travel.moving;
        return Opacity(
          // the picture on its way is drawn above the page
          opacity: moving && index == 0 ? 0 : 1,
          child: Transform(
              transform: moving && index > 0
                  ? travel.moveOf(index, travel.motion.value)
                  : Matrix4.identity(),
              child: child),
        );
      },
    );
  }
}
