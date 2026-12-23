import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wallique/models/config_file.dart';
import 'package:wallique/models/wallpaper_model.dart';
import 'package:wallique/utils/cached_network_image.dart';
import 'package:wallique/utils/soft_picture.dart';
import 'package:wallique/utils/wallpaper_setter.dart';

/// Draws a card with the wallpaper on a phone and opens the share menu.
class ShareCard {
  static const _channel = MethodChannel('wallique/share');
  static const _size = Size(268, 426); // points, drawn four times as large
  static const _scale = 4.0;

  static Future<void> share(Wallpaper wall) async {
    final bytes = await _draw(wall);
    await _channel.invokeMethod('share', {
      'picture': bytes,
      'text': '${wall.name}, from ${Config().appName}\n'
          'https://play.google.com/store/apps/details?id=${Config().packageName}',
    });
  }

  static Future<Uint8List> _draw(Wallpaper wall) async {
    // the full picture when the page has loaded it, the small one otherwise
    final full = await fullWallpapers.getFileFromCache(wall.url);
    final File file = full?.file ??
        await CustomCacheManager.instance.getSingleFile(wall.thumbnail);
    final picture = await _decode(await file.readAsBytes(), 700);
    final icon = await _decode(
        (await rootBundle.load('assets/images/icon.png')).buffer.asUint8List(),
        200);
    final hue = (await SoftPicture.of(wall.thumbnail))?.hue;

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(_scale);
    final card = Offset.zero & _size;
    canvas.drawRect(
        card,
        Paint()
          ..shader = LinearGradient(
              begin: const Alignment(-0.6, -1),
              end: const Alignment(0.6, 1),
              colors: [
                hue == null
                    ? const Color(0xFF3A3D46)
                    : HSLColor.fromAHSL(1, hue % 360, 0.62, 0.24).toColor(),
                const Color(0xFF0A0E12),
              ]).createShader(card));

    // the phone
    const phone = Rect.fromLTWH(55, 20, 158, 330);
    final body = RRect.fromRectAndRadius(phone, const Radius.circular(26));
    canvas.drawRRect(
        body.shift(const Offset(0, 12)),
        Paint()
          ..color = Colors.black.withOpacity(0.5)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14));
    canvas.drawRRect(body, Paint()..color = const Color(0xFF0B0D10));
    canvas.save();
    canvas.clipRRect(body.deflate(4));
    paintImage(
        canvas: canvas,
        rect: phone.deflate(4),
        image: picture,
        fit: BoxFit.cover,
        filterQuality: FilterQuality.medium);
    canvas.restore();
    canvas.drawRRect(
        body,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = Colors.white.withOpacity(0.3));

    // icon and words
    const mark = Rect.fromLTWH(22, 369, 38, 38);
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(mark, const Radius.circular(11)));
    paintImage(
        canvas: canvas,
        rect: mark,
        image: icon,
        fit: BoxFit.cover,
        filterQuality: FilterQuality.medium);
    canvas.restore();
    void words(String text, double y, double size, FontWeight weight,
        double opacity) {
      final painter = TextPainter(
        text: TextSpan(
            text: text,
            style: TextStyle(
                fontFamily: 'Poppins',
                color: Colors.white.withOpacity(opacity),
                fontSize: size,
                fontWeight: weight)),
        textDirection: TextDirection.ltr,
        maxLines: 1,
        ellipsis: '…',
      )..layout(maxWidth: _size.width - 71 - 18);
      painter.paint(canvas, Offset(71, y - painter.height / 2));
      painter.dispose();
    }

    words(wall.name, 378, 15, FontWeight.w600, 1);
    words('Get it free on ${Config().appName}', 398, 12, FontWeight.w400, 0.82);

    final drawing = recorder.endRecording();
    final result = await drawing.toImage((_size.width * _scale).round(),
        (_size.height * _scale).round());
    drawing.dispose();
    picture.dispose();
    icon.dispose();
    final data = await result.toByteData(format: ui.ImageByteFormat.png);
    result.dispose();
    return data!.buffer.asUint8List();
  }

  static Future<ui.Image> _decode(Uint8List bytes, int width) async {
    final codec = await ui.instantiateImageCodec(bytes, targetWidth: width);
    final image = (await codec.getNextFrame()).image;
    codec.dispose();
    return image;
  }
}
