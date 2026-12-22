import 'package:flutter/painting.dart';
import 'package:wallique/models/wallpaper_model.dart';

/// Colours people can filter by. The keys match those in colors.json.
const searchColours = <(String, Color)>[
  ('red', Color(0xFFE5484D)),
  ('orange', Color(0xFFF5903D)),
  ('yellow', Color(0xFFF5D13D)),
  ('green', Color(0xFF46A758)),
  ('teal', Color(0xFF2BA8A0)),
  ('blue', Color(0xFF3E7BFA)),
  ('purple', Color(0xFF8E5CF0)),
  ('pink', Color(0xFFF06BB0)),
  ('black', Color(0xFF0C0C0E)),
  ('white', Color(0xFFF4F4F6)),
];

/// Wallpapers whose name or category has every typed word, best matches first.
/// [colours] maps a wallpaper's url to how much of it each colour fills.
List<Wallpaper> searchWallpapers(
  List<Wallpaper> all, {
  String query = '',
  String? colour,
  Map<String, Map<String, int>> colours = const {},
}) {
  final words = query
      .toLowerCase()
      .split(RegExp(r'[^\p{L}\p{N}]+', unicode: true))
      .where((w) => w.isNotEmpty)
      // so that "waves" also finds "The Wave"
      .map((w) => w.length > 3 && w.endsWith('s')
          ? w.substring(0, w.length - 1)
          : w)
      .toList();

  final found = <(Wallpaper, int, int)>[];
  for (var i = 0; i < all.length; i++) {
    final wall = all[i];
    final name = wall.name.toLowerCase();
    final category = wall.collections.toLowerCase();
    if (!words.every((w) => name.contains(w) || category.contains(w))) continue;
    var score = words.where(name.contains).length * 1000;
    if (colour != null) {
      final share = colours[wall.url]?[colour];
      if (share == null) continue;
      score += share;
    }
    found.add((wall, score, i));
  }
  found.sort((a, b) => a.$2 != b.$2 ? b.$2.compareTo(a.$2) : a.$3 - b.$3);
  return [for (final f in found) f.$1];
}

/// Category names in [walls], most common first.
List<String> categoriesIn(List<Wallpaper> walls) {
  final counts = <String, int>{};
  for (final w in walls) {
    counts[w.collections] = (counts[w.collections] ?? 0) + 1;
  }
  return counts.keys.toList()..sort((a, b) => counts[b]! - counts[a]!);
}
