import 'dart:math';

import 'package:wallique/models/wallpaper_model.dart';

enum Likeness { best, style, colours }

/// How much of the picture two wallpapers have in the same colours, 0 to 100.
int colourOverlap(Map<String, int>? a, Map<String, int>? b) {
  if (a == null || b == null) return 0;
  var shared = 0;
  a.forEach((name, share) => shared += min(share, b[name] ?? 0));
  return shared;
}

/// Wallpapers like [wall], closest first.
List<Wallpaper> similarTo(
  Wallpaper wall,
  List<Wallpaper> all,
  Map<String, Map<String, int>> colours,
  Likeness by,
) {
  final own = colours[wall.url];
  final found = <(Wallpaper, int, int)>[];
  for (var i = 0; i < all.length; i++) {
    final other = all[i];
    if (other.url == wall.url) continue;
    final sameStyle = other.collections == wall.collections;
    final overlap = colourOverlap(own, colours[other.url]);
    final int score;
    switch (by) {
      case Likeness.best:
        if (!sameStyle && overlap < 45) continue;
        score = overlap + (sameStyle ? 60 : 0);
        break;
      case Likeness.style:
        if (!sameStyle) continue;
        score = overlap;
        break;
      case Likeness.colours:
        if (overlap < 25) continue;
        score = overlap;
        break;
    }
    found.add((other, score, i));
  }
  found.sort((a, b) => a.$2 != b.$2 ? b.$2 - a.$2 : a.$3 - b.$3);
  return [for (final f in found.take(80)) f.$1];
}
