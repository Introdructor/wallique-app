import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wallique/models/wallpaper_model.dart';

/// Android may close the app in the background when the phone needs memory.
/// This keeps the app light there, and remembers the tab and the wallpaper that
/// were open, so that coming back does not feel like a restart.
class Resume with WidgetsBindingObserver {
  static const _channel = MethodChannel('wallique/app');
  static const _key = 'last_place';

  static int tab = 0;
  static final List<Wallpaper> _open = []; // wallpaper pages, newest last

  /// True until the last place is shown again, and only when Android closed the
  /// app. Swiping it away from recents starts fresh.
  static bool waiting = false;
  static Wallpaper? _last;

  static Future<void> load() async {
    WidgetsBinding.instance.addObserver(Resume());
    // enough to scroll back without decoding again; it is emptied in the
    // background, see below
    PaintingBinding.instance.imageCache.maximumSizeBytes = 100 << 20;
    try {
      final closed = await _channel.invokeMethod<bool>('closedBySystem');
      if (closed != true) return;
      final p = await SharedPreferences.getInstance();
      final saved = json.decode(p.getString(_key) ?? '{}') as Map;
      tab = ((saved['tab'] as int?) ?? 0).clamp(0, 3).toInt();
      final wall = saved['wall'];
      if (wall is Map) {
        _last = Wallpaper.fromJson(Map<String, dynamic>.from(wall));
      }
      waiting = true;
    } catch (_) {
      // nothing usable was saved, so the app starts as usual
    }
  }

  /// The wallpaper to open again, once.
  static Wallpaper? take() {
    final wall = _last;
    _last = null;
    waiting = false;
    return wall;
  }

  static void opened(Wallpaper wall) => _open.add(wall);
  static void left(Wallpaper wall) => _open.remove(wall);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.paused) return;
    // what is on screen stays; the rest loads again from the phone's storage
    PaintingBinding.instance.imageCache.clear();
    if (!waiting) _save();
  }

  static Future<void> _save() async {
    final wall = _open.isEmpty ? null : _open.last;
    final p = await SharedPreferences.getInstance();
    await p.setString(
        _key,
        json.encode({
          'tab': tab,
          if (wall != null)
            'wall': {
              'author': wall.author,
              'name': wall.name,
              'url': wall.url,
              'collections': wall.collections,
              'thumbnail': wall.thumbnail,
            },
        }));
  }
}
