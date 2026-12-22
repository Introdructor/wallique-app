import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

/// Downloads a wallpaper and applies it through Android's WallpaperManager.
class WallpaperSetter {
  static const _channel = MethodChannel('wallique/wallpaper');
  static String? _path;

  static Stream<String> imageDownloadProgress(String url) {
    final out = StreamController<String>();
    () async {
      try {
        final path = '${(await getTemporaryDirectory()).path}/wallpaper';
        await Dio().download(url, path, onReceiveProgress: (got, total) {
          if (total > 0) out.add('${got * 100 ~/ total}%');
        });
        _path = path;
      } catch (e) {
        _path = null;
        out.addError(e);
      } finally {
        await out.close();
      }
    }();
    return out.stream;
  }

  static Future<String> _set(int which) async {
    final path = _path;
    if (path == null || !await File(path).exists()) return 'Download failed';
    try {
      await _channel.invokeMethod('set', {'path': path, 'which': which});
      return 'Wallpaper set';
    } on PlatformException {
      return 'Could not set wallpaper';
    }
  }

  // WallpaperManager flags: 1 = home, 2 = lock, 3 = both.
  static Future<String> homeScreen() => _set(1);
  static Future<String> lockScreen() => _set(2);
  static Future<String> bothScreen() => _set(3);
}
