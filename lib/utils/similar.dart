import 'dart:math';

import 'package:wallique/models/wallpaper_model.dart';

enum Likeness { best, style, colours }

// Categories that go well together.
const _families = [
  {'Glows', 'Moonlight', 'Sceneries', 'Views', 'Spooky'},
  {'Gradients', 'Mesh Gradients', 'Fluids', 'Glassmorphism', 'Pastels'},
  {'Abstract', 'Shapes', 'Memphis', 'Waves', 'Fluids', '3D'},
  {'Minimals', 'Amoled', 'Typography', 'Shapes'},
  {'Flowers', 'Leaves', 'Pastels', 'Sceneries'},
  {'Her', 'Gals', 'Cute Animals'},
];

bool _related(String? a, String? b) =>
    _families.any((family) => family.contains(a) && family.contains(b));

/// How alike the main colours of two wallpapers are, 0 to 100.
int colourMatch(Map<String, int>? a, Map<String, int>? b) {
  if (a == null || b == null) return 0;
  var shared = 0;
  a.forEach((name, share) => shared += min(share, b[name] ?? 0));
  var total = 0;
  for (final share in a.values.followedBy(b.values)) {
    total += share;
  }
  return total == 0 ? 0 : 200 * shared ~/ total;
}

/// Wallpapers like [wall], closest first.
///
/// * style: its own category, newest first
/// * colours: the same colours, whatever the category
/// * best: its own and related categories, closest colours first
List<Wallpaper> similarTo(
  Wallpaper wall,
  List<Wallpaper> all,
  Map<String, Map<String, int>> colours,
  Likeness by,
) {
  final own = colours[wall.url];
  final hasColours = own != null && own.isNotEmpty;
  final found = <(Wallpaper, int, int)>[];
  for (var i = 0; i < all.length; i++) {
    final other = all[i];
    if (other.url == wall.url) continue;
    final sameStyle = other.collections == wall.collections;
    final match = colourMatch(own, colours[other.url]);
    final int score;
    switch (by) {
      case Likeness.best:
        final related =
            !sameStyle && _related(other.collections, wall.collections);
        if (!sameStyle && !related && match < 80) continue;
        if (sameStyle && hasColours) {
          score = match + 45;
        } else if (sameStyle || related) {
          score = match + 35;
        } else {
          score = match - 10;
        }
        break;
      case Likeness.style:
        if (!sameStyle) continue;
        score = 0; // stays in the order of the list
        break;
      case Likeness.colours:
        if (match < 30) continue;
        score = match;
        break;
    }
    found.add((other, score, i));
  }
  found.sort((a, b) => a.$2 != b.$2 ? b.$2 - a.$2 : a.$3 - b.$3);
  return [for (final f in found.take(80)) f.$1];
}
