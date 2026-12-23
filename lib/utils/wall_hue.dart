import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/painting.dart';

/// The hue (0 to 360) that stands for a picture, or null when it is grey.
/// The admin app chooses its label colours in the same way.
///
/// The colours are split into twelve groups (median cut) and the group that is
/// both common and vivid wins.
double? hueOf(Uint8List rgba) {
  final boxes = <List<int>>[
    [
      for (var i = 0; i + 3 < rgba.length; i += 4)
        rgba[i] << 16 | rgba[i + 1] << 8 | rgba[i + 2]
    ]
  ];
  if (boxes.first.isEmpty) return null;
  int channel(int pixel, int shift) => pixel >> shift & 255;
  while (boxes.length < 12) {
    // split the fullest box that still holds more than one colour
    boxes.sort((a, b) => b.length - a.length);
    final at = boxes.indexWhere((box) => box.any((p) => p != box.first));
    if (at < 0) break;
    final box = boxes.removeAt(at);
    var widest = 0, range = -1;
    for (final shift in const [16, 8, 0]) {
      var low = 255, high = 0;
      for (final p in box) {
        low = min(low, channel(p, shift));
        high = max(high, channel(p, shift));
      }
      if (high - low > range) {
        widest = shift;
        range = high - low;
      }
    }
    box.sort((a, b) => channel(a, widest) - channel(b, widest));
    // cut at the median, but never between two equal values
    final middle = channel(box[box.length ~/ 2], widest);
    var cut = box.indexWhere((p) => channel(p, widest) == middle);
    if (cut == 0) cut = box.indexWhere((p) => channel(p, widest) > middle);
    boxes
      ..add(box.sublist(0, cut))
      ..add(box.sublist(cut));
  }
  HSVColor? best;
  var score = 0.0;
  for (final box in boxes) {
    int mean(int shift) =>
        box.fold(0, (n, p) => n + channel(p, shift)) ~/ box.length;
    final color = HSVColor.fromColor(
        Color.fromARGB(255, mean(16), mean(8), mean(0)));
    final worth = sqrt(box.length) *
        color.saturation *
        color.saturation *
        color.value;
    if (worth > score) {
      best = color;
      score = worth;
    }
  }
  if (best == null || best.saturation < 0.18 || best.value < 0.1) return null;
  return best.hue;
}
