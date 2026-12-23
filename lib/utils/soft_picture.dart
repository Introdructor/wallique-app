import 'dart:async';
import 'dart:collection';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart' show compute;
import 'package:flutter/painting.dart';
import 'package:wallique/utils/cached_network_image.dart';
import 'package:wallique/utils/wall_hue.dart';

/// A tiny, heavily blurred copy of a picture for the glass on top of it. It is
/// made once and only takes a few KB, so lists stay light and scroll freely.
class SoftPicture {
  static const _width = 32;
  static final _made = <String, SoftPicture>{};
  static final _making = <String, Future<SoftPicture?>>{};

  final ui.Image image;
  final Uint8List _pixels; // RGBA
  final double? hue; // its strongest colour, or null when it is grey
  SoftPicture._(this.image, this._pixels, this.hue);

  static SoftPicture? ready(String url) => _made[url];

  static Future<SoftPicture?> of(String url) =>
      _making[url] ??= _make(url).then((soft) {
        _making.remove(url); // a failed one may be tried again
        if (soft != null) _made[url] = soft;
        return soft;
      });

  // two at a time, so that a fast scroll does not start dozens at once
  static var _free = 2;
  static final _waiting = Queue<Completer<void>>();

  static Future<SoftPicture?> _make(String url) async {
    if (_free > 0) {
      _free--;
    } else {
      final turn = Completer<void>();
      _waiting.add(turn);
      await turn.future;
    }
    try {
      return await _draw(url);
    } finally {
      _waiting.isEmpty ? _free++ : _waiting.removeFirst().complete();
    }
  }

  static Future<SoftPicture?> _draw(String url) async {
    try {
      final picture = CachedNetworkImageProvider(url,
          cacheManager: CustomCacheManager.instance);
      final small = await _load(ResizeImage(picture, width: _width));
      final w = small.width, h = small.height;
      final data = await small.toByteData();
      small.dispose();
      if (data == null) return null;
      var pixels = data.buffer.asUint8List();
      for (var pass = 0; pass < 2; pass++) {
        pixels = _blur(pixels, w, h, 1, w); // sideways
        pixels = _blur(pixels, h, w, w, 1); // up and down
      }
      _enrich(pixels);
      final done = Completer<ui.Image>();
      ui.decodeImageFromPixels(
          pixels, w, h, ui.PixelFormat.rgba8888, done.complete);
      final sample =
          await _load(ResizeImage(picture, width: 64, height: 128));
      final colours = await sample.toByteData();
      sample.dispose();
      final hue = colours == null
          ? null
          : await compute(hueOf, colours.buffer.asUint8List());
      return SoftPicture._(await done.future, pixels, hue);
    } catch (_) {
      return null; // the glass is then only tinted
    }
  }

  static Future<ui.Image> _load(ImageProvider provider) {
    final done = Completer<ui.Image>();
    final stream = provider.resolve(ImageConfiguration.empty);
    late final ImageStreamListener listener;
    listener = ImageStreamListener((info, _) {
      stream.removeListener(listener);
      if (!done.isCompleted) done.complete(info.image.clone());
      info.dispose();
    }, onError: (error, _) {
      stream.removeListener(listener);
      if (!done.isCompleted) done.completeError(error);
    });
    stream.addListener(listener);
    return done.future;
  }

  /// Averages every pixel with two neighbours on each side. A line has
  /// [length] pixels that lie [step] apart; there are [lines] of them, [next]
  /// apart.
  static Uint8List _blur(
      Uint8List from, int length, int lines, int step, int next) {
    final to = Uint8List(from.length);
    for (var line = 0; line < lines; line++) {
      for (var i = 0; i < length; i++) {
        for (var c = 0; c < 4; c++) {
          var sum = 0;
          for (var k = -2; k <= 2; k++) {
            final at = (i + k).clamp(0, length - 1);
            sum += from[(line * next + at * step) * 4 + c];
          }
          to[(line * next + i * step) * 4 + c] = sum ~/ 5;
        }
      }
    }
    return to;
  }

  /// Blurring dulls colours, so they get a little of their strength back.
  static void _enrich(Uint8List p) {
    for (var i = 0; i < p.length; i += 4) {
      final light = 0.2126 * p[i] + 0.7152 * p[i + 1] + 0.0722 * p[i + 2];
      for (var c = i; c < i + 3; c++) {
        p[c] = (light + (p[c] - light) * 1.35).round().clamp(0, 255);
      }
    }
  }

  /// Where this picture lies on a card of [card], filling it. [zoom] and
  /// [shift] are those of a drifting picture.
  Rect place(Size card, {double zoom = 1, double shift = 0}) {
    final scale =
        max(card.width / image.width, card.height / image.height) * zoom;
    return Rect.fromCenter(
        center: Offset(card.width * (0.5 + shift), card.height / 2),
        width: image.width * scale,
        height: image.height * scale);
  }

  /// The glass over [label]: the picture's own colour, as strong as white
  /// text (in dark mode) or black text needs to be easy to read.
  Color glassFor(Size card, Rect label, {required bool dark}) {
    final color = colorOf(hue, dark: dark);
    final at = place(card);
    var most = dark ? 0.55 : 0.80;
    for (var i = 0; i < 5; i++) {
      for (var j = 0; j < 2; j++) {
        final x = label.left + label.width * (i + 0.5) / 5;
        final y = label.top + label.height * (j + 0.5) / 2;
        final px = ((x - at.left) / at.width * image.width)
            .floor()
            .clamp(0, image.width - 1);
        final py = ((y - at.top) / at.height * image.height)
            .floor()
            .clamp(0, image.height - 1);
        final p = (py * image.width + px) * 4;
        while (most < 0.95 && !_clear(p, color, most, dark)) {
          most += 0.01;
        }
      }
    }
    return color.withOpacity(most.clamp(0.0, 1.0).toDouble());
  }

  /// White that clear glass adds to the picture behind it.
  static const frost = 0.14;

  /// The least shade that keeps white text on clear glass over [label] easy to
  /// read. Most pictures need none or very little.
  Color shadeFor(Size card, Rect label) {
    const shade = Color(0xFF0C0E12);
    final at = place(card);
    var most = 0.0;
    for (var i = 0; i < 5; i++) {
      final x = label.left + label.width * (i + 0.5) / 5;
      final px = ((x - at.left) / at.width * image.width)
          .floor()
          .clamp(0, image.width - 1);
      final py = ((label.center.dy - at.top) / at.height * image.height)
          .floor()
          .clamp(0, image.height - 1);
      final p = (py * image.width + px) * 4;
      final glass = Color.lerp(
          Color.fromARGB(255, _pixels[p], _pixels[p + 1], _pixels[p + 2]),
          const Color(0xFFFFFFFF),
          frost)!;
      while (most < 0.8 &&
          1.05 / (Color.lerp(glass, shade, most)!.computeLuminance() + 0.05) <
              4.5) {
        most += 0.01;
      }
    }
    return shade.withOpacity(most.clamp(0.0, 1.0).toDouble());
  }

  /// Deep in dark mode, pastel in light mode, plain for grey pictures.
  static Color colorOf(double? hue, {required bool dark}) {
    if (hue == null) {
      return dark ? const Color(0xFF1A1622) : const Color(0xFFFAFAFC);
    }
    return HSLColor.fromAHSL(1, hue % 360, dark ? 0.75 : 0.9, dark ? 0.33 : 0.84)
        .toColor();
  }

  // contrast of at least 4.5 to 1
  bool _clear(int p, Color tint, double amount, bool dark) {
    final light = Color.fromARGB(255, _pixels[p], _pixels[p + 1], _pixels[p + 2]);
    final glass = Color.lerp(light, tint, amount)!.computeLuminance();
    return dark ? 1.05 / (glass + 0.05) >= 4.5 : (glass + 0.05) / 0.0575 >= 4.5;
  }
}
