import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Short vibrations for things the user does. They also follow the phone's own
/// touch feedback setting, so people who switched that off feel nothing.
class Buzz {
  static const _key = 'vibration';
  static bool on = true;

  static Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    on = p.getBool(_key) ?? true;
  }

  static Future<void> turn(bool value) async {
    on = value;
    tap(); // felt only when it was switched on
    final p = await SharedPreferences.getInstance();
    await p.setBool(_key, value);
  }

  /// Moving between tabs, cards, options and colours.
  static void tick() {
    if (on) HapticFeedback.selectionClick();
  }

  /// Hearts, switches and buttons that do something at once.
  static void tap() {
    if (on) HapticFeedback.lightImpact();
  }

  /// Things that matter more, such as logging out.
  static void firm() {
    if (on) HapticFeedback.mediumImpact();
  }

  /// Two beats when a wallpaper is applied or saved.
  static Future<void> success() async {
    tap();
    await Future.delayed(const Duration(milliseconds: 110));
    firm();
  }

  /// Two quick, sharper beats when something did not work.
  static Future<void> fail() async {
    for (var i = 0; i < 2; i++) {
      if (on) HapticFeedback.heavyImpact();
      await Future.delayed(const Duration(milliseconds: 75));
    }
  }
}
