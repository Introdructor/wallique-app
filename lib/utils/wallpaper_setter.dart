import 'dart:async';
import 'dart:io';
import 'dart:ui' show Size;

import 'package:flutter/services.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart'
    show CacheManager, Config, DownloadProgress, FileInfo;
import 'package:wallique/utils/wall_adjust.dart';

/// Full-quality files are several MB each, so only a few recent ones are kept.
final fullWallpapers = CacheManager(Config('walliqueFull',
    stalePeriod: const Duration(days: 7), maxNrOfCacheObjects: 12));

/// Downloads a wallpaper and applies it through Android's WallpaperManager.
class WallpaperSetter {
  static const _channel = MethodChannel('wallique/wallpaper');
  static String? _path;

  /// The answer when all went well; any other one says what went wrong.
  static const done = 'Done';

  static Stream<String> imageDownloadProgress(String url) {
    final out = StreamController<String>();
    () async {
      _path = null;
      try {
        // Reuses the full-quality file the page has already loaded.
        final files = fullWallpapers.getFileStream(url, withProgress: true);
        await for (final item in files) {
          if (item is DownloadProgress) {
            final done = item.progress;
            if (done != null) out.add('${(done * 100).toInt()}%');
          } else if (item is FileInfo) {
            _path = item.file.path;
            break;
          }
        }
      } catch (e) {
        out.addError(e);
      } finally {
        await out.close();
      }
    }();
    return out.stream;
  }

  /// Puts the user's changes on the downloaded file before it is set.
  static Future<bool> change(
      WallAdjust adjust, Size screen, double pixelRatio) async {
    final path = _path;
    if (path == null) return true; // [_set] reports the failed download
    try {
      _path = (await adjust.render(File(path), screen, pixelRatio)).path;
      return true;
    } catch (_) {
      _path = null;
      return false;
    }
  }

  static Future<String> _set(int which) async {
    final path = _path;
    if (path == null || !await File(path).exists()) return 'Download failed';
    try {
      await _channel.invokeMethod('set', {'path': path, 'which': which});
      return done;
    } on PlatformException {
      return 'Could not set wallpaper';
    }
  }

  /// Whether this phone has its own window for setting a wallpaper, and
  /// whether only that window keeps the clock and widgets of the lock screen.
  static Future<({bool available, bool keepsClock})> window() async {
    try {
      final found =
          await _channel.invokeMapMethod<String, dynamic>('window') ?? {};
      return (
        available: found['available'] == true,
        keepsClock: found['keepsClock'] == true
      );
    } catch (_) {
      return (available: false, keepsClock: false);
    }
  }

  static Future<String> openWindow() async {
    final path = _path;
    if (path == null || !await File(path).exists()) return 'Download failed';
    try {
      final opened =
          await _channel.invokeMethod<bool>('openWindow', {'path': path});
      if (opened == true) return done;
    } on PlatformException {
      // said below
    }
    return 'Could not open it, try one of the others';
  }

  // WallpaperManager flags: 1 = home, 2 = lock, 3 = both.
  static Future<String> homeScreen() => _set(1);
  static Future<String> lockScreen() => _set(2);
  static Future<String> bothScreen() => _set(3);
}
