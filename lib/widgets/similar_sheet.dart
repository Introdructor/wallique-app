import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:wallique/bloc/data_bloc.dart';
import 'package:wallique/models/wallpaper_model.dart';
import 'package:wallique/utils/cached_network_image.dart';
import 'package:wallique/utils/haptics.dart';
import 'package:wallique/utils/motion.dart';
import 'package:wallique/utils/similar.dart';
import 'package:wallique/widgets/rich_glass.dart';
import 'package:wallique/widgets/wallpaper_tile.dart';

/// Slides up over the wallpaper with a small bounce.
Future<void> showSimilar(BuildContext context, Wallpaper wall) {
  return showGeneralDialog(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close',
    barrierColor: Colors.black.withOpacity(0.3),
    transitionDuration: const Duration(milliseconds: 460),
    pageBuilder: (_, animation, __) => _SimilarSheet(wall, animation),
    transitionBuilder: (_, animation, __, child) => SlideTransition(
      position: Tween(begin: const Offset(0, 1), end: Offset.zero).animate(
          CurvedAnimation(
              parent: animation,
              curve: const Cubic(0.2, 1.12, 0.35, 1),
              reverseCurve: Curves.easeInCubic)),
      child: child,
    ),
  );
}

class _SimilarSheet extends StatefulWidget {
  final Wallpaper wall;
  final Animation<double> animation;
  const _SimilarSheet(this.wall, this.animation);

  @override
  State<_SimilarSheet> createState() => _SimilarSheetState();
}

class _SimilarSheetState extends State<_SimilarSheet> {
  static const _below = 40.0; // hidden part, so the bounce shows no gap
  static const _names = {
    Likeness.best: 'Best match',
    Likeness.style: 'Same style',
    Likeness.colours: 'Same colours',
  };

  Likeness _by = Likeness.best;
  double _pulled = 0;
  bool _holding = false;

  @override
  void initState() {
    super.initState();
    widget.animation.addStatusListener(_locked);
  }

  @override
  void dispose() {
    widget.animation.removeStatusListener(_locked);
    super.dispose();
  }

  // a tick when it locks open, and when it starts to close
  void _locked(AnimationStatus status) {
    if (status == AnimationStatus.completed ||
        status == AnimationStatus.reverse) {
      Buzz.tick();
    }
  }

  void _letGo(DragEndDetails d) {
    if (_pulled > 110 || (d.primaryVelocity ?? 0) > 700) {
      Navigator.pop(context);
      return;
    }
    setState(() {
      _pulled = 0;
      _holding = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final db = context.watch<DataBloc>();
    final walls = similarTo(widget.wall, db.allWallpapers, db.colours, _by);
    final media = MediaQuery.of(context);
    final theme = Theme.of(context);
    // always dark glass, as it lies over a picture
    return Theme(
      data: theme.copyWith(
          colorScheme: ColorScheme.fromSeed(
              seedColor: theme.colorScheme.primary,
              brightness: Brightness.dark)),
      child: Builder(
        builder: (context) => Stack(children: [
          AnimatedPositioned(
            duration: Duration(milliseconds: _holding ? 0 : 420),
            curve: Curves.easeOutBack,
            left: 10,
            right: 10,
            height: media.size.height * 0.79 + _below,
            bottom: -_below - _pulled,
            child: RichGlass(
                child: Column(children: [
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onVerticalDragStart: (_) =>
                        setState(() => _holding = true),
                    onVerticalDragUpdate: (d) => setState(() => _pulled =
                        (_pulled + d.delta.dy).clamp(0.0, 600.0).toDouble()),
                    onVerticalDragEnd: _letGo,
                    child: _header(),
                  ),
                  _chips(),
                  Expanded(
                    child: walls.isEmpty
                        ? _nothing()
                        : WallpaperGrid(
                            key: ValueKey(_by),
                            walls: walls,
                            tag: 'similar',
                            side: 14,
                            bottom: media.padding.bottom + _below + 20),
                  ),
                ]),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _header() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 11, 18, 12),
      child: Column(children: [
        Container(
          width: 38,
          height: 4,
          decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.4),
              borderRadius: BorderRadius.circular(2)),
        ),
        const SizedBox(height: 12),
        Row(children: [
          SizedBox(
            width: 36,
            height: 46,
            child: ClipRRect(
                borderRadius: BorderRadius.circular(11),
                child: cachedImage(widget.wall.thumbnail)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('More like this',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w600)),
                Text(widget.wall.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style:
                        const TextStyle(color: Colors.white70, fontSize: 12)),
              ],
            ),
          ),
        ]),
      ]),
    );
  }

  Widget _chips() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
      child: Row(children: [
        for (final by in Likeness.values) ...[
          if (by != Likeness.values.first) const SizedBox(width: 6),
          Expanded(child: _chip(by)),
        ],
      ]),
    );
  }

  Widget _chip(Likeness by) {
    final on = by == _by;
    return Semantics(
      button: true,
      selected: on,
      child: Bouncy(
        pressed: 0.92,
        child: GestureDetector(
          onTap: () {
            if (on) return;
            Buzz.tick();
            setState(() => _by = by);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            height: 36,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(on ? 0.26 : 0.08),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                  color: Colors.white.withOpacity(on ? 0.45 : 0.16)),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(_names[by]!,
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: on ? FontWeight.w600 : FontWeight.w500)),
            ),
          ),
        ),
      ),
    );
  }

  Widget _nothing() {
    return const Padding(
      padding: EdgeInsets.fromLTRB(32, 60, 32, 0),
      child: Text(
          'Nothing close enough yet.\nTry one of the other two buttons.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white70, fontSize: 13.5)),
    );
  }
}
