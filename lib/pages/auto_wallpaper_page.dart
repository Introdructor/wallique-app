import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:wallique/utils/haptics.dart';
import 'package:wallique/bloc/auto_bloc.dart';
import 'package:wallique/models/wallpaper_model.dart';
import 'package:wallique/utils/cached_network_image.dart';
import 'package:wallique/utils/motion.dart';
import 'package:wallique/widgets/category_picker.dart';
import 'package:wallique/widgets/auto_icon.dart';
import 'package:wallique/widgets/rich_glass.dart';
import 'package:wallique/widgets/sliding_segments.dart';

/// "Next around 11:00 AM". Android decides the exact minute.
String autoNextLabel(BuildContext context, AutoBloc auto) {
  final at = auto.nextAt;
  final now = DateTime.now();
  if (at == null || at.isBefore(now)) return 'Changing soon';
  final time = TimeOfDay.fromDateTime(at).format(context);
  return at.day == now.day ? 'Next around $time' : 'Tomorrow around $time';
}

class AutoWallpaperPage extends StatefulWidget {
  const AutoWallpaperPage({Key? key}) : super(key: key);

  @override
  State<AutoWallpaperPage> createState() => _AutoWallpaperPageState();
}

class _AutoWallpaperPageState extends State<AutoWallpaperPage>
    with WidgetsBindingObserver {
  static const _hours = [3, 6, 12, 24];
  static const _which = [1, 2, 3];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // after the page has slid in
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) context.read<AutoBloc>().reload();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) context.read<AutoBloc>().reload();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _say(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
        SnackBar(content: Text(text), behavior: SnackBarBehavior.floating));

  Future<void> _turn(AutoBloc auto, bool on) async {
    Buzz.tap();
    if (!await auto.turn(on) && mounted) {
      Buzz.fail();
      _say('No wallpapers to choose from yet. Check your connection.');
    }
  }

  Future<void> _source(AutoBloc auto, AutoSource source) async {
    if (source == AutoSource.saved && auto.savedCount == 0) {
      _say('Save a wallpaper with the heart first.');
      return;
    }
    if (source == AutoSource.categories && auto.countIn(auto.categories) == 0) {
      return _pick(auto);
    }
    await auto.choose(source);
  }

  Future<void> _pick(AutoBloc auto) async {
    final names = await pickCategories(context, auto.categories);
    if (names != null) await auto.choose(AutoSource.categories, names: names);
  }

  void _wifi(AutoBloc auto, bool on) {
    Buzz.tap();
    auto.setWifi(on);
  }

  Future<void> _changeNow(AutoBloc auto) async {
    final changed = await auto.changeNow();
    if (!mounted) return;
    changed ? Buzz.success() : Buzz.fail();
    _say(changed
        ? 'Wallpaper changed'
        : 'Could not change it. Check your connection.');
  }

  @override
  Widget build(BuildContext context) {
    final auto = context.watch<AutoBloc>();
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          physics: JellyScroll.physics,
          padding: EdgeInsets.fromLTRB(
              16, 8, 16, MediaQuery.of(context).padding.bottom + 24),
          children: [
            _header(auto),
            // not dimmed, as it should be read before this is switched on
            _folding(auto.showWarning
                ? _note(
                    icon: Icons.lock_reset_rounded,
                    title: 'Your lock screen may reset',
                    text: 'On this phone, every automatic change also resets '
                        'the clock and widgets on your lock screen. To keep '
                        'them, set wallpapers yourself with "Use phone\'s own '
                        'screen".',
                    onHide: auto.hideWarning)
                : null),
            IgnorePointer(
              ignoring: !auto.on,
              child: AnimatedOpacity(
                opacity: auto.on ? 1 : 0.38,
                duration: const Duration(milliseconds: 250),
                child: _settings(auto),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header(AutoBloc auto) {
    final scheme = Theme.of(context).colorScheme;
    return Row(children: [
      IconButton(
          tooltip: 'Back',
          visualDensity: VisualDensity.compact,
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19)),
      const SizedBox(width: 2),
      Expanded(
        child: GlassGroup(
          padding: const EdgeInsets.fromLTRB(11, 8, 8, 8),
          child: Row(children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                  color: scheme.primary.withOpacity(0.18),
                  shape: BoxShape.circle),
              child: const Center(child: AutoIcon()),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Auto wallpaper',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w600)),
                  Text(auto.on ? autoNextLabel(context, auto) : 'Off',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: scheme.onSurfaceVariant, fontSize: 11.5)),
                ],
              ),
            ),
            Switch(value: auto.on, onChanged: (v) => _turn(auto, v)),
          ]),
        ),
      ),
    ]);
  }

  Widget _settings(AutoBloc auto) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 18),
        RepaintBoundary(
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            _screen(auto.now, 'Now'),
            const SizedBox(width: 14),
            _screen(auto.next, 'Next', big: true),
            const SizedBox(width: 14),
            _screen(auto.later, 'Later'),
          ]),
        ),
        _heading('Choose from'),
        _segments(
            const ['Saved', 'Categories', 'All'],
            auto.source.index,
            (i) => _source(auto, AutoSource.values[i])),
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          alignment: Alignment.topCenter,
          child: auto.source != AutoSource.categories
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Bouncy(
                    pressed: 0.97,
                    child: GlassGroup(
                      radius: 23,
                      child: InkWell(
                        onTap: () => _pick(auto),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 10, 12),
                          child: Row(children: [
                            Expanded(
                              child: Text(auto.categories.join(', '),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 13)),
                            ),
                            Text('Change',
                                style: TextStyle(
                                    color: scheme.primary,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600)),
                            Icon(Icons.chevron_right_rounded,
                                size: 18, color: scheme.primary),
                          ]),
                        ),
                      ),
                    ),
                  ),
                ),
        ),
        _heading('Change every'),
        _segments(
            const ['3 h', '6 h', '12 h', 'Day'],
            _hours.contains(auto.hours) ? _hours.indexOf(auto.hours) : 1,
            (i) => auto.setHours(_hours[i])),
        _heading('Apply to'),
        _segments(
            const ['Home', 'Lock', 'Both'],
            _which.contains(auto.which) ? _which.indexOf(auto.which) : 2,
            (i) => auto.setWhich(_which[i])),
        const SizedBox(height: 14),
        GlassGroup(
          radius: 23,
          child: InkWell(
            onTap: () => _wifi(auto, !auto.wifi),
            child: Padding(
              padding: const EdgeInsets.only(left: 16, right: 8),
              child: Row(children: [
                const Icon(Icons.wifi_rounded, size: 19),
                const SizedBox(width: 12),
                const Expanded(
                    child: Text('Only on Wi-Fi',
                        style: TextStyle(fontSize: 13.5))),
                Switch(value: auto.wifi, onChanged: (v) => _wifi(auto, v)),
              ]),
            ),
          ),
        ),
        _folding(auto.showTip
            ? _note(
                icon: Icons.battery_alert_rounded,
                title: 'Your phone may stop this',
                text: 'If the wallpaper stops changing, allow background '
                    'activity or autostart for Wallique in its settings.',
                onHide: auto.hideTip,
                onSettings: auto.openSettings)
            : null),
        const SizedBox(height: 14),
        Bouncy(
          child: FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(50),
              shape: const StadiumBorder(),
              elevation: 0,
              backgroundColor: scheme.onSurface.withOpacity(0.14),
              foregroundColor: scheme.onSurface,
              side: BorderSide(color: scheme.onSurface.withOpacity(0.24)),
            ),
            onPressed: auto.changing ? null : () => _changeNow(auto),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              if (auto.changing) ...[
                const SizedBox(
                    width: 17,
                    height: 17,
                    child: CircularProgressIndicator(strokeWidth: 2)),
                const SizedBox(width: 9),
              ],
              Text(auto.changing ? 'Changing…' : 'Change now',
                  style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 14,
                      fontWeight: FontWeight.w600)),
            ]),
          ),
        ),
      ],
    );
  }

  Widget _heading(String text) => Padding(
        padding: const EdgeInsets.fromLTRB(2, 16, 2, 8),
        child: Text(text,
            style:
                const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
      );

  Widget _segments(
      List<String> labels, int selected, ValueChanged<int> onSelect) {
    return GlassGroup(
      radius: 23,
      padding: const EdgeInsets.all(4),
      child: SlidingSegments(
        height: 38,
        count: labels.length,
        selected: selected,
        labels: labels,
        onSelect: (i) {
          if (i != selected) onSelect(i);
        },
        itemBuilder: (context, i, amount) {
          final scheme = Theme.of(context).colorScheme;
          return ExcludeSemantics(
            child: Center(
              child: Text(labels[i],
                  maxLines: 1,
                  style: TextStyle(
                      color: Color.lerp(
                          scheme.onSurfaceVariant, scheme.primary, amount),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600)),
            ),
          );
        },
      ),
    );
  }

  Widget _screen(Wallpaper? wall, String label, {bool big = false}) {
    final scheme = Theme.of(context).colorScheme;
    return Column(children: [
      SizedBox(
        width: big ? 94 : 76,
        height: big ? 188 : 152,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 450),
          child: wall == null
              // nothing changed yet, so this is the user's own wallpaper
              ? GlassGroup(
                  key: const ValueKey('none'),
                  radius: 22,
                  child: Center(
                      child: Icon(Icons.smartphone_rounded,
                          color: scheme.onSurface.withOpacity(0.35))))
              : Opacity(
                  key: ValueKey(wall.url),
                  opacity: big ? 1 : 0.75,
                  child: SizedBox.expand(child: cachedImage(wall.thumbnail))),
        ),
      ),
      const SizedBox(height: 6),
      Text(label,
          style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 11.5)),
    ]);
  }

  // Shown on phones known for stopping apps in the background.
  /// Opens and closes softly when [child] comes and goes.
  Widget _folding(Widget? child) => AnimatedSize(
        duration: const Duration(milliseconds: 220),
        alignment: Alignment.topCenter,
        child: child ?? const SizedBox(width: double.infinity),
      );

  Widget _note(
      {required IconData icon,
      required String title,
      required String text,
      required VoidCallback onHide,
      VoidCallback? onSettings}) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: GlassGroup(
        padding: EdgeInsets.fromLTRB(16, 12, 6, onSettings == null ? 14 : 6),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, size: 19, color: scheme.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 13.5, fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(text,
                    style: TextStyle(
                        color: scheme.onSurfaceVariant, fontSize: 12)),
                if (onSettings != null)
                  TextButton(
                      style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          alignment: Alignment.centerLeft),
                      onPressed: onSettings,
                      child: const Text('Open settings',
                          style: TextStyle(fontSize: 12.5))),
              ],
            ),
          ),
          IconButton(
              tooltip: 'Hide this',
              visualDensity: VisualDensity.compact,
              onPressed: onHide,
              icon: const Icon(Icons.close_rounded, size: 18)),
        ]),
      ),
    );
  }
}
