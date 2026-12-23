import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wallique/bloc/data_bloc.dart';
import 'package:wallique/utils/cached_network_image.dart';
import 'package:wallique/widgets/glass_dialog.dart';

class TappedNews {
  final List<String> urls;
  final bool apply; // "Set wallpaper" was tapped
  final String? category;
  const TappedNews(this.urls, this.apply, this.category);
}

/// Notifications about new wallpapers and other news. Android handles them, see
/// NewWallpapers.kt and AppNews.kt; this switches them on and opens what was
/// tapped.
class News {
  static const _channel = MethodChannel('wallique/news');
  static const _askedKey = 'asked_new_wallpapers';

  static final on = ValueNotifier(false);

  /// Called when a notification is tapped while the app is running.
  static VoidCallback? onOpen;

  static Future<void> load() async {
    if (!Platform.isAndroid) return;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'open') onOpen?.call();
    });
    try {
      on.value = await _channel.invokeMethod<bool>('state') ?? false;
    } catch (_) {
      on.value = false;
    }
  }

  /// Asks for permission when that is needed. False when it was not given.
  static Future<bool> turn(bool value) async {
    if (!Platform.isAndroid) return false;
    try {
      on.value = await _channel.invokeMethod<bool>('turn', value) ?? false;
    } catch (_) {
      on.value = false;
    }
    return on.value == value;
  }

  /// [list] is on screen now, so nothing in it is new any more.
  static Future<void> seen(String list) async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('seen', list);
    } catch (_) {
      // at worst one of these is announced again
    }
  }

  /// What the tapped notification was about, once.
  static Future<TappedNews?> take() async {
    if (!Platform.isAndroid) return null;
    try {
      final data = await _channel.invokeMapMethod<String, dynamic>('opened');
      if (data == null) return null;
      return TappedNews(List<String>.from(data['urls']), data['set'] == true,
          data['category'] as String?);
    } catch (_) {
      return null;
    }
  }

  static Future<void> openSettings() =>
      const MethodChannel('wallique/auto').invokeMethod('settings');

  /// The first time Home opens: says what it is for, then Android asks.
  static Future<void> askOnce(NavigatorState navigator) async {
    if (!Platform.isAndroid || on.value) return;
    final p = await SharedPreferences.getInstance();
    if (p.getBool(_askedKey) ?? false) return;
    // the first screen should be in place before something covers it
    await Future.delayed(const Duration(milliseconds: 700));
    if (!navigator.mounted) return;
    await p.setBool(_askedKey, true);
    if (!navigator.mounted) return;
    await showGlassDialog(
      navigator.context,
      header: const _Fan(),
      title: 'Want to know about new wallpapers?',
      message: 'Quiet notifications with the pictures, and sometimes news about Wallique.',
      actions: [
        GlassAction('Yes, tell me', () => turn(true),
            icon: Icons.notifications_none_rounded, primary: true),
        GlassAction('Not now', () {}),
      ],
    );
  }
}

/// The three newest wallpapers like cards in a hand.
class _Fan extends StatelessWidget {
  const _Fan();

  @override
  Widget build(BuildContext context) {
    final walls = context.watch<DataBloc>().allWallpapers.take(3).toList();
    if (walls.length < 3) {
      return Icon(Icons.notifications_none_rounded,
          size: 44, color: Theme.of(context).colorScheme.primary);
    }
    Widget card(int i, double x, double y, double turn) => Transform.translate(
          offset: Offset(x, y),
          child: Transform.rotate(
            angle: turn,
            child: Container(
              width: 68,
              height: 106,
              // a frame around the picture, not on it, so that no dark specks
              // of the picture show along the edge
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.7),
                  borderRadius: BorderRadius.circular(24)),
              child: cachedImage(walls[i].thumbnail),
            ),
          ),
        );
    return SizedBox(
      width: 210,
      height: 122,
      child: Stack(alignment: Alignment.center, children: [
        card(1, -48, 6, -0.16),
        card(2, 48, 6, 0.16),
        card(0, 0, -3, 0),
      ]),
    );
  }
}
