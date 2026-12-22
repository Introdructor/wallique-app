import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:walpixapp/widgets/glass.dart';

/// Saved appearance choices.
class ThemeController extends ChangeNotifier {
  ThemeMode mode = ThemeMode.system;
  bool materialYou = true;

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    mode = ThemeMode.values[p.getInt('theme_mode') ?? 0];
    materialYou = p.getBool('material_you') ?? true;
    notifyListeners();
  }

  Future<void> update({ThemeMode? newMode, bool? you}) async {
    mode = newMode ?? mode;
    materialYou = you ?? materialYou;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setInt('theme_mode', mode.index);
    await p.setBool('material_you', materialYou);
  }
}

ThemeData buildTheme(Brightness brightness, Color seed) {
  final scheme = ColorScheme.fromSeed(seedColor: seed, brightness: brightness);
  final dark = brightness == Brightness.dark;
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: 'Poppins',
    scaffoldBackgroundColor: Colors.transparent,
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      elevation: 0,
      titleTextStyle: TextStyle(
          color: scheme.onSurface,
          fontSize: 18,
          fontFamily: 'Poppins',
          fontWeight: FontWeight.w600),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: scheme.surfaceContainerHigh.withOpacity(0.9),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
          side: BorderSide(color: scheme.onSurface.withOpacity(0.18))),
    ),
    dividerColor: scheme.onSurface.withOpacity(dark ? 0.12 : 0.15),
    pageTransitionsTheme: const PageTransitionsTheme(
        builders: {TargetPlatform.android: _BackdropTransitions()}),
  );
}

/// Soft colour glows behind the screens, so the glass has something to blur.
class AppBackground extends StatelessWidget {
  final Widget child;
  const AppBackground({Key? key, required this.child}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = scheme.brightness == Brightness.dark;
    BoxDecoration glow(Alignment at, Color color) => BoxDecoration(
          gradient: RadialGradient(
              center: at,
              radius: 1.1,
              colors: [color.withOpacity(dark ? 0.22 : 0.30), color.withOpacity(0)]),
        );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
          .copyWith(statusBarColor: Colors.transparent),
      child: ColoredBox(
        color: dark ? Colors.black : scheme.surface,
        child: DecoratedBox(
          decoration: glow(Alignment.topLeft, scheme.primary),
          child: DecoratedBox(
            decoration: glow(Alignment.bottomRight, scheme.tertiary),
            child: child,
          ),
        ),
      ),
    );
  }
}

// Gives every page its own background so pages don't show through each other.
class _BackdropTransitions extends PageTransitionsBuilder {
  const _BackdropTransitions();

  @override
  Widget buildTransitions<T>(
          PageRoute<T> route,
          BuildContext context,
          Animation<double> animation,
          Animation<double> secondary,
          Widget child) =>
      const FadeForwardsPageTransitionsBuilder().buildTransitions(route, context,
          animation, secondary, AppBackground(child: child));
}

void showAppearanceSheet(BuildContext context, ThemeController theme) {
  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (context) => Glass(
      radius: const BorderRadius.vertical(top: Radius.circular(28)),
      child: Material(
        color: Theme.of(context).colorScheme.surface.withOpacity(0.65),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: ListenableBuilder(
              listenable: theme,
              builder: (context, _) => Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SegmentedButton<ThemeMode>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(value: ThemeMode.light, label: Text('Day')),
                      ButtonSegment(value: ThemeMode.dark, label: Text('Night')),
                      ButtonSegment(value: ThemeMode.system, label: Text('System')),
                    ],
                    selected: {theme.mode},
                    onSelectionChanged: (s) => theme.update(newMode: s.first),
                  ),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    title: const Text('Material You colours'),
                    subtitle: const Text('Match your device palette (Android 12+)'),
                    value: theme.materialYou,
                    onChanged: (v) => theme.update(you: v),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
