import 'package:flutter/services.dart';

/// Short vibrations for things the user does. They follow the phone's own
/// touch feedback setting, so people who switched that off feel nothing.
class Buzz {
  /// Moving between tabs, options and colours.
  static void tick() => HapticFeedback.selectionClick();

  /// Hearts, switches and buttons that do something at once.
  static void tap() => HapticFeedback.lightImpact();

  /// Two beats when a wallpaper is applied or saved.
  static Future<void> success() async {
    await HapticFeedback.lightImpact();
    await Future.delayed(const Duration(milliseconds: 110));
    await HapticFeedback.mediumImpact();
  }
}
