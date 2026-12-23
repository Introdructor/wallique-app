import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:wallique/utils/haptics.dart';
import 'package:wallique/bloc/auto_bloc.dart';
import 'package:wallique/bloc/data_bloc.dart';
import 'package:wallique/utils/cached_network_image.dart';
import 'package:wallique/utils/motion.dart';
import 'package:wallique/widgets/rich_glass.dart';

/// Lets the user tick categories. Null when it is closed without Done.
Future<List<String>?> pickCategories(
    BuildContext context, List<String> chosen) {
  return showModalBottomSheet<List<String>>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    elevation: 0,
    barrierColor: Colors.black38,
    builder: (_) => FractionallySizedBox(
        heightFactor: 0.84,
        // it slides up by itself already
        child: Arrive(
            from: 0.94,
            rise: 0,
            alignment: Alignment.bottomCenter,
            child: _Picker(chosen))),
  );
}

class _Picker extends StatefulWidget {
  final List<String> chosen;
  const _Picker(this.chosen);

  @override
  State<_Picker> createState() => _PickerState();
}

class _PickerState extends State<_Picker> {
  late final _picked = [...widget.chosen];

  @override
  Widget build(BuildContext context) {
    final db = context.watch<DataBloc>();
    final auto = context.watch<AutoBloc>();
    final scheme = Theme.of(context).colorScheme;
    final dark = scheme.brightness == Brightness.dark;
    final names = [for (final c in db.categories) c['name']!];
    // a category that no longer exists cannot be unticked, so leave it out
    final picked = _picked.where(names.contains).toList();
    final total = auto.countIn(picked);
    return Padding(
      padding: EdgeInsets.fromLTRB(
          10, 0, 10, MediaQuery.of(context).padding.bottom + 10),
      child: RichGlass(
        child: Column(children: [
          Container(
            width: 38,
            height: 4,
            margin: const EdgeInsets.only(top: 11, bottom: 8),
            decoration: BoxDecoration(
                color: scheme.onSurface.withOpacity(0.35),
                borderRadius: BorderRadius.circular(2)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 4, 12, 8),
            child: Row(children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Pick categories',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w600)),
                    Text(
                        picked.isEmpty
                            ? 'Pick at least one'
                            : '${picked.length} picked, $total wallpapers',
                        style: TextStyle(
                            color: scheme.onSurfaceVariant, fontSize: 12)),
                  ],
                ),
              ),
              TextButton(
                  onPressed:
                      _picked.isEmpty ? null : () => setState(_picked.clear),
                  child: const Text('Clear')),
            ]),
          ),
          Expanded(
            child: Stack(children: [
              GridView.builder(
                physics: JellyScroll.physics,
                padding: const EdgeInsets.fromLTRB(14, 6, 14, 100),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 4,
                    mainAxisExtent: 136),
                itemCount: names.length,
                itemBuilder: (context, i) => _cell(scheme, names[i],
                    db.categories[i]['thumbnail']!, auto.countIn([names[i]])),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(18, 34, 18, 18),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: const [0, 0.45],
                        colors: dark
                            ? const [Color(0x0015131C), Color(0xF515131C)]
                            : const [Color(0x00F8F5FB), Color(0xF5F8F5FB)]),
                  ),
                  child: _done(scheme, dark, picked),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _done(ColorScheme scheme, bool dark, List<String> picked) {
    final ready = picked.isNotEmpty;
    return Bouncy(
      pressed: ready ? 0.95 : 1,
      child: FilledButton(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(50),
          shape: const StadiumBorder(),
          elevation: 0,
          // solid, so names do not show through while scrolling
          backgroundColor:
              dark ? const Color(0xFF55525E) : const Color(0xFFE6E1F0),
          disabledBackgroundColor:
              dark ? const Color(0xFF34323B) : const Color(0xFFEFEBF5),
          foregroundColor: scheme.onSurface,
          side: BorderSide(color: scheme.onSurface.withOpacity(0.22)),
        ),
        onPressed: ready ? () => Navigator.pop(context, picked) : null,
        child: const Text('Done',
            style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 15,
                fontWeight: FontWeight.w600)),
      ),
    );
  }

  Widget _cell(ColorScheme scheme, String name, String image, int count) {
    final on = _picked.contains(name);
    return Semantics(
      button: true,
      selected: on,
      label: '$name, $count wallpapers',
      excludeSemantics: true,
      onTap: () => _toggle(name),
      child: Bouncy(
        pressed: 0.9,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _toggle(name),
          child: Column(children: [
            SizedBox(
              width: 94,
              height: 94,
              child: Stack(clipBehavior: Clip.none, children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOut,
                  margin: EdgeInsets.all(on ? 0 : 3),
                  padding: EdgeInsets.all(on ? 5 : 0),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(
                        width: on ? 2 : 0,
                        color: on ? scheme.primary : Colors.transparent),
                    boxShadow: on
                        ? [
                            BoxShadow(
                                color: scheme.primary.withOpacity(0.28),
                                blurRadius: 20,
                                blurStyle: BlurStyle.outer)
                          ]
                        : null,
                  ),
                  child: SizedBox.expand(child: cachedImage(image)),
                ),
                Positioned(
                  right: -3,
                  bottom: -3,
                  child: SpringTo(
                    value: on ? 1 : 0,
                    builder: (_, size, tick) =>
                        Transform.scale(scale: max(0, size), child: tick),
                    child: Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                          color: scheme.primary, shape: BoxShape.circle),
                      child: Icon(Icons.check_rounded,
                          size: 17, color: scheme.onPrimary),
                    ),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 5),
            Text(name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textScaler: TextScaler.noScaling,
                style: TextStyle(
                    color: on ? scheme.primary : scheme.onSurface,
                    fontSize: 12.5,
                    height: 1.3,
                    fontWeight: FontWeight.w600)),
            Text('$count',
                textScaler: TextScaler.noScaling,
                style: TextStyle(
                    color: scheme.onSurfaceVariant,
                    fontSize: 11,
                    height: 1.3)),
          ]),
        ),
      ),
    );
  }

  void _toggle(String name) {
    Buzz.tick();
    setState(() =>
        _picked.contains(name) ? _picked.remove(name) : _picked.add(name));
  }
}
