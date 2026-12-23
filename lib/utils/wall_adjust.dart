import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// How a wallpaper is changed before it is applied.
@immutable
class WallAdjust {
  static const maxZoom = 3.0;

  final double zoom; // 1 just fills the screen
  final double x, y; // which part shows: -1 left or top, 1 right or bottom
  final double blur; // 0 to 1
  final double dim; // 0 to 1
  const WallAdjust(
      {this.zoom = 1, this.x = 0, this.y = 0, this.blur = 0, this.dim = 0});

  bool get changed => zoom != 1 || x != 0 || y != 0 || blur != 0 || dim != 0;

  WallAdjust copyWith(
          {double? zoom, double? x, double? y, double? blur, double? dim}) =>
      WallAdjust(
          zoom: zoom ?? this.zoom,
          x: x ?? this.x,
          y: y ?? this.y,
          blur: blur ?? this.blur,
          dim: dim ?? this.dim);

  /// Soft at first, so that a light blur is easy to choose.
  double get sigma => 22 * pow(blur, 1.8).toDouble();

  /// Never fully black.
  double get shade => 0.75 * dim;

  /// Where the whole picture lies when [screen] shows a part of it. [aspect]
  /// is width over height. It always covers the screen.
  Rect place(Size screen, double aspect) {
    final width = max(screen.width, screen.height * aspect) * zoom;
    final size = Size(width, width / aspect);
    return Offset((screen.width - size.width) * (x + 1) / 2,
            (screen.height - size.height) * (y + 1) / 2) &
        size;
  }

  /// Zooms to [newZoom] with the point under [finger] staying there, after the
  /// finger has moved by [delta].
  WallAdjust moved(Size screen, double aspect,
      {required double newZoom,
      required Offset finger,
      Offset delta = Offset.zero}) {
    final from = place(screen, aspect);
    final to = newZoom.clamp(1.0, maxZoom).toDouble();
    final size = from.size * (to / zoom);
    final topLeft =
        finger - (finger - delta - from.topLeft) * (to / zoom);
    double part(double start, double room) =>
        room > -0.5 ? 0 : (2 * start / room - 1).clamp(-1.0, 1.0).toDouble();
    return copyWith(
        zoom: to,
        x: part(topLeft.dx, screen.width - size.width),
        y: part(topLeft.dy, screen.height - size.height));
  }

  /// Draws the changed wallpaper for a screen of [screen] points and gives the
  /// file. The full-quality [original] is used, not what is on screen.
  Future<File> render(File original, Size screen, double pixelRatio) async {
    final codec =
        await ui.instantiateImageCodec(await original.readAsBytes());
    final image = (await codec.getNextFrame()).image;
    codec.dispose();
    final all = Offset.zero & screen;

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(pixelRatio);
    canvas.clipRect(all);
    canvas.saveLayer(
        all,
        Paint()
          ..imageFilter = sigma < 0.1
              ? null
              : ui.ImageFilter.blur(
                  sigmaX: sigma, sigmaY: sigma, tileMode: TileMode.clamp));
    canvas.drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        place(screen, image.width / image.height),
        Paint()..filterQuality = FilterQuality.medium);
    canvas.restore();
    canvas.drawRect(all, Paint()..color = Colors.black.withOpacity(shade));

    final picture = recorder.endRecording();
    final result = await picture.toImage((screen.width * pixelRatio).round(),
        (screen.height * pixelRatio).round());
    picture.dispose();
    image.dispose();
    final data = await result.toByteData(format: ui.ImageByteFormat.png);
    result.dispose();
    final file = File('${Directory.systemTemp.path}/adjusted.png');
    return file.writeAsBytes(data!.buffer.asUint8List(), flush: true);
  }
}

/// Width over height of a picture file, without decoding all of it.
Future<double> aspectOf(File file) async {
  final buffer = await ui.ImmutableBuffer.fromUint8List(await file.readAsBytes());
  final picture = await ui.ImageDescriptor.encoded(buffer);
  final aspect = picture.width / picture.height;
  picture.dispose();
  buffer.dispose();
  return aspect;
}

/// Shows [child], a picture that fills its space, with the changes on it.
class AdjustedPicture extends StatelessWidget {
  final WallAdjust adjust;
  final double? aspect; // null until the full picture is there
  final Widget child;
  const AdjustedPicture(
      {Key? key,
      required this.adjust,
      required this.aspect,
      required this.child})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final screen = box.biggest;
      final at = aspect == null
          ? Offset.zero & screen
          : adjust.place(screen, aspect!);
      return ClipRect(
        child: ImageFiltered(
          enabled: adjust.sigma >= 0.1,
          imageFilter: ui.ImageFilter.blur(
              sigmaX: adjust.sigma,
              sigmaY: adjust.sigma,
              tileMode: TileMode.clamp),
          child: Stack(clipBehavior: Clip.hardEdge, children: [
            Positioned.fromRect(rect: at, child: child),
            Positioned.fill(
              child: IgnorePointer(
                child: ColoredBox(
                    color: Colors.black.withOpacity(adjust.shade)),
              ),
            ),
          ]),
        ),
      );
    });
  }
}
