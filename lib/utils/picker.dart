import 'package:shared_preferences/shared_preferences.dart';
import 'package:walpixapp/models/wallpaper_model.dart';

/// Picks wallpapers so that all of them are shown once before any repeats.
class Picker {
  /// Draws [count] ids for the list called [name] and remembers them.
  static Future<List<String>> draw(
      String name, List<String> all, int count) async {
    final p = await SharedPreferences.getInstance();
    final seen = (p.getStringList('${name}_seen') ?? []).toSet();
    final last = (p.getStringList('${name}_now') ?? []).toSet();
    final unseen = all.where((id) => !seen.contains(id)).toList()..shuffle();
    final picked = unseen.take(count).toList();
    if (picked.length < count) {
      // Everything has been shown: start a new round.
      seen.clear();
      final rest = all.where((id) => !picked.contains(id)).toList()..shuffle();
      // Keep what was just on screen for later.
      rest.sort((a, b) =>
          (last.contains(a) ? 1 : 0).compareTo(last.contains(b) ? 1 : 0));
      picked.addAll(rest.take(count - picked.length));
    }
    seen.addAll(picked);
    await p.setStringList('${name}_seen', seen.toList());
    await p.setStringList('${name}_now', picked);
    return picked;
  }

  /// The last draw, or a new one if there is none or [stamp] has changed.
  static Future<List<String>> current(
      String name, List<String> all, int count, String stamp) async {
    final p = await SharedPreferences.getInstance();
    final saved = (p.getStringList('${name}_now') ?? [])
        .where(all.contains)
        .toList();
    if (p.getString('${name}_stamp') == stamp && saved.isNotEmpty) {
      return saved;
    }
    final picked = await draw(name, all, count);
    await p.setString('${name}_stamp', stamp);
    return picked;
  }

  static List<Wallpaper> resolve(List<String> ids, List<Wallpaper> all) {
    final byUrl = {for (final w in all) w.url: w};
    return [for (final id in ids) if (byUrl[id] != null) byUrl[id]!];
  }
}
