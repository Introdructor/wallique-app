import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:wallique/utils/haptics.dart';
import 'package:wallique/utils/news.dart';
import 'package:wallique/bloc/auto_bloc.dart';
import 'package:wallique/bloc/sign_in_bloc.dart';
import 'package:wallique/main.dart';
import 'package:wallique/models/config_file.dart';
import 'package:wallique/pages/auto_wallpaper_page.dart';
import 'package:wallique/utils/cached_network_image.dart';
import 'package:wallique/utils/greeting.dart';
import 'package:wallique/utils/grow.dart';
import 'package:wallique/utils/motion.dart';
import 'package:wallique/widgets/glass_dialog.dart';
import 'package:wallique/widgets/glide.dart';
import 'package:wallique/widgets/profile_card.dart';
import 'package:wallique/widgets/rich_glass.dart';
import 'package:wallique/widgets/sliding_segments.dart';
import 'package:wallique/widgets/theme_reveal.dart';

/// Side menu: a floating glass card that is only as tall as it needs to be.
class DrawerWidget extends StatelessWidget {
  /// The page below, which stays when the menu closes.
  final BuildContext page;
  const DrawerWidget({Key? key, required this.page}) : super(key: key);

  void _rate() => launchUrl(
      Uri.parse(
          'https://play.google.com/store/apps/details?id=${Config().packageName}'),
      mode: LaunchMode.externalApplication);

  void _about() => showAboutDialog(
      context: page,
      applicationVersion: Config().appVersion,
      applicationName: Config().appName,
      applicationLegalese: "Designed & Developed By\nIntrodructor",
      applicationIcon: Image(
          image: AssetImage(Config().appIcon), height: 40, width: 40));

  @override
  Widget build(BuildContext context) {
    void close() => Navigator.pop(context);
    return Drawer(
      width: 328,
      backgroundColor: Colors.transparent,
      elevation: 0,
      shape: const RoundedRectangleBorder(),
      clipBehavior: Clip.none, // the shadow reaches past the edge
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: close, // beside or below the card
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            child: Align(
              alignment: Alignment.topLeft,
              child: GestureDetector(
                onTap: () {}, // taps on the card itself do not close it
                child: RichGlass(
                  child: Glide(child: SingleChildScrollView(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _profile(context, close),
                        const SizedBox(height: 13),
                        const _AutoCard(),
                        const SizedBox(height: 13),
                        const GlassGroup(child: _Appearance()),
                        const SizedBox(height: 13),
                        GlassGroup(
                          child: Column(children: [
                            _MenuRow(
                                icon: Icons.star_outline_rounded,
                                color: const Color(0xFFFFD58A),
                                label: 'Rate & Review',
                                onTap: () {
                                  close();
                                  _rate();
                                }),
                            const _Line(),
                            _MenuRow(
                                icon: Icons.info_outline_rounded,
                                color: const Color(0xFFB9BCC9),
                                label: 'About Us',
                                onTap: () {
                                  close();
                                  _about();
                                }),
                          ]),
                        ),
                      ],
                    ),
                  )),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _profile(BuildContext context, VoidCallback close) {
    final sb = context.watch<SignInBloc>();
    final scheme = Theme.of(context).colorScheme;
    final (hello, icon, color) = greeting();
    return Row(children: [
      Expanded(
        child: Bouncy(
          pressed: 0.97,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              close();
              showProfileCard(page);
            },
            child: Row(children: [
              const UserAvatar(size: 52),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Icon(icon, size: 14, color: color),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(hello,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                color: scheme.onSurfaceVariant,
                                fontSize: 12)),
                      ),
                    ]),
                    Text(sb.isSignedIn ? sb.name ?? 'Signed in' : 'Guest',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ]),
          ),
        ),
      ),
      const SizedBox(width: 8),
      RoundClose(onTap: close),
    ]);
  }
}

/// The current wallpaper with the switch; a tap opens all settings. The menu
/// stays open below them, so that they can shrink back into this card.
class _AutoCard extends StatelessWidget {
  const _AutoCard();

  @override
  Widget build(BuildContext context) {
    final auto = context.watch<AutoBloc>();
    final wall = auto.now ?? auto.next;
    void open() => growInto<void>(context, const AutoWallpaperPage());
    return Bouncy(
      pressed: 0.97,
      child: GestureDetector(
        onTap: open,
        child: SizedBox(
          height: 150,
          child: Stack(fit: StackFit.expand, children: [
            if (wall == null)
              const GlassGroup(radius: 22, child: SizedBox.expand())
            else
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 400),
                child: SizedBox.expand(
                    key: ValueKey(wall.url),
                    child: cachedImage(wall.thumbnail)),
              ),
            DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                gradient: const LinearGradient(
                    begin: Alignment.bottomLeft,
                    end: Alignment.topRight,
                    colors: [Color(0xD906090D), Color(0x1406090D)]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 10, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('AUTO WALLPAPER',
                            maxLines: 1,
                            style: TextStyle(
                                color: Colors.white70,
                                fontSize: 10,
                                letterSpacing: 1.1,
                                fontWeight: FontWeight.w600)),
                        Text(auto.on ? autoNextLabel(context, auto) : 'Off',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 17,
                                fontWeight: FontWeight.w600)),
                        Text(
                            auto.on
                                ? '${auto.everyLabel}, ${auto.sourceLabel}'
                                : 'Tap to set it up',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: Colors.white70, fontSize: 11.5)),
                      ],
                    ),
                  ),
                  Switch(
                    value: auto.on,
                    onChanged: (v) async {
                      Buzz.tap();
                      // nothing to show yet
                      if (!await auto.turn(v) && context.mounted) open();
                    },
                  ),
                ],
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _Appearance extends StatefulWidget {
  const _Appearance();

  @override
  State<_Appearance> createState() => _AppearanceState();
}

class _AppearanceState extends State<_Appearance>
    with SingleTickerProviderStateMixin {
  static const _modes = [
    (ThemeMode.light, 'Day'),
    (ThemeMode.dark, 'Night'),
    (ThemeMode.system, 'Auto'),
  ];

  final _choices = GlobalKey();
  final _youSwitch = GlobalKey();
  late final AnimationController _picked; // the move of the chosen icon
  int _last = -1;

  @override
  void initState() {
    super.initState();
    _picked = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1200), value: 1);
    News.load(); // it may have changed in the phone settings
  }

  @override
  void dispose() {
    _picked.dispose();
    super.dispose();
  }

  /// A point of a widget on screen; [across] goes from 0 to 1.
  Offset _on(GlobalKey key, double across) {
    final box = key.currentContext!.findRenderObject() as RenderBox;
    return box.localToGlobal(
        Offset(box.size.width * across, box.size.height / 2));
  }

  void _choose(int i) {
    if (_modes[i].$1 == themeController.mode) return;
    _last = i;
    _picked.forward(from: 0);
    switchLook(_on(_choices, (i + 0.5) / _modes.length), mode: _modes[i].$1);
  }

  void _you(bool value) {
    Buzz.tap();
    switchLook(_on(_youSwitch, 0.5), you: value);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: themeController,
      builder: (context, _) => Column(children: [
        _MenuRow(
          icon: Icons.palette_outlined,
          color: const Color(0xFFC3BDF7),
          label: 'Theme',
          trailing: Container(
            key: _choices,
            width: 130,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: scheme.onSurface.withOpacity(0.07),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: scheme.onSurface.withOpacity(0.12)),
            ),
            child: SlidingSegments(
              height: 28,
              count: _modes.length,
              selected:
                  _modes.indexWhere((m) => m.$1 == themeController.mode),
              labels: [for (final m in _modes) m.$2],
              onSelect: _choose,
              itemBuilder: (context, i, amount) => Center(
                child: AnimatedBuilder(
                  animation: _picked,
                  builder: (context, _) => _modeIcon(
                      i,
                      Color.lerp(scheme.onSurface, scheme.primary, amount)!,
                      i == _last && _picked.isAnimating
                          ? _picked.value * 1.2
                          : null),
                ),
              ),
            ),
          ),
        ),
        const _Line(),
        _MenuRow(
          icon: Icons.water_drop_outlined,
          color: const Color(0xFFF0A6DC),
          label: 'Material You',
          onTap: () => _you(!themeController.materialYou),
          trailing: _switch(themeController.materialYou, _you, _youSwitch),
        ),
        const _Line(),
        _MenuRow(
          icon: Icons.vibration_rounded,
          color: const Color(0xFF8FD3E8),
          label: 'Vibration',
          onTap: () => _vibration(!Buzz.on),
          trailing: _switch(Buzz.on, _vibration),
        ),
        const _Line(),
        ValueListenableBuilder<bool>(
          valueListenable: News.on,
          builder: (context, on, _) => _MenuRow(
            icon: Icons.notifications_none_rounded,
            color: const Color(0xFFA5E6B4),
            label: 'Notifications',
            onTap: () => _news(!on),
            trailing: _switch(on, _news),
          ),
        ),
      ]),
    );
  }

  Future<void> _news(bool value) async {
    Buzz.tap();
    if (await News.turn(value) || !value || !mounted) return;
    // Android does not ask again after it was refused
    showGlassDialog(context,
        title: 'Notifications are off',
        message: 'Allow notifications for Wallique in the phone settings, '
            'then switch this on again.',
        actions: [
          GlassAction('Open settings', () => News.openSettings(),
              icon: Icons.settings_outlined, primary: true),
          GlassAction('Not now', () {}),
        ]);
  }

  void _vibration(bool value) {
    Buzz.turn(value);
    setState(() {});
  }

  Widget _switch(bool value, ValueChanged<bool> onChanged, [Key? key]) =>
      Transform.scale(
        key: key,
        scale: 0.85,
        alignment: Alignment.centerRight,
        child: Switch(value: value, onChanged: onChanged),
      );

  /// [t] is seconds since it was chosen, or null at rest. The sun spins, the
  /// moon rocks, and "Auto" shows for a moment which of the two it picked.
  Widget _modeIcon(int i, Color color, double? t) {
    double part(double from, double length) =>
        (((t ?? 0) - from) / length).clamp(0.0, 1.0).toDouble();
    final turn = part(0, 0.75);
    if (i < 2) {
      return Transform.rotate(
        angle: t == null
            ? 0
            : i == 0
                ? pi * Curves.easeOutCubic.transform(turn)
                : -0.49 * sin(2 * pi * turn),
        child: Transform.scale(
          scale: t == null ? 1 : 1 + 0.25 * sin(pi * turn),
          child: Icon(
              i == 0 ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
              size: 17,
              color: color),
        ),
      );
    }
    final shown = t == null ? 0.0 : part(0, 0.22) * (1 - part(0.95, 0.25));
    final dark = WidgetsBinding
            .instance.platformDispatcher.platformBrightness ==
        Brightness.dark;
    return Stack(alignment: Alignment.center, children: [
      Opacity(
        opacity: 1 - shown,
        child: Transform.scale(
          scale: 1 - 0.4 * shown,
          child: Text('Auto',
              textScaler: TextScaler.noScaling,
              style: TextStyle(
                  color: color, fontSize: 11.5, fontWeight: FontWeight.w600)),
        ),
      ),
      if (shown > 0)
        Opacity(
          opacity: shown,
          child: Transform.rotate(
            angle: (shown - 1) * pi / 2,
            child: Transform.scale(
              scale: 0.4 + 0.6 * shown,
              child: Icon(
                  dark ? Icons.dark_mode_outlined : Icons.light_mode_outlined,
                  size: 17,
                  color: color),
            ),
          ),
        ),
    ]);
  }
}

class _Line extends StatelessWidget {
  const _Line();

  @override
  Widget build(BuildContext context) => Divider(
      height: 1,
      indent: 12,
      endIndent: 12,
      color: Theme.of(context).colorScheme.onSurface.withOpacity(0.08));
}

class _MenuRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final Widget? trailing;
  final VoidCallback? onTap;
  const _MenuRow(
      {required this.icon,
      required this.color,
      required this.label,
      this.trailing,
      this.onTap});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = scheme.brightness == Brightness.dark;
    // pastel icons need more depth on light glass
    final ink = dark ? color : Color.lerp(color, Colors.black, 0.45)!;
    final row = InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20), // it shrinks when pressed
      child: SizedBox(
        height: 56,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11),
          child: Row(children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: scheme.onSurface.withOpacity(0.12)),
                gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [color.withOpacity(0.42), color.withOpacity(0.16)]),
              ),
              child: Icon(icon, size: 19, color: ink),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w600)),
            ),
            trailing ??
                Icon(Icons.chevron_right_rounded,
                    size: 20, color: scheme.onSurface.withOpacity(0.4)),
          ]),
        ),
      ),
    );
    return onTap == null ? row : Bouncy(pressed: 0.97, child: row);
  }
}
