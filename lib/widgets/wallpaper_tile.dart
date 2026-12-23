import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:wallique/models/wallpaper_model.dart';
import 'package:wallique/utils/cached_network_image.dart';
import 'package:wallique/utils/grow.dart';
import 'package:wallique/utils/motion.dart';
import 'package:wallique/utils/staggered.dart';
import 'package:wallique/widgets/name_pill.dart';

/// Two uneven columns of wallpapers with their names on the pictures.
class WallpaperGrid extends StatelessWidget {
  final List<Wallpaper> walls;
  final double bottom;
  final double side;
  final VoidCallback? onOpen;
  const WallpaperGrid(
      {Key? key,
      required this.walls,
      this.bottom = 24,
      this.side = 16,
      this.onOpen})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return JellyScroll(
      builder: (controller) => MasonryGridView.count(
        controller: controller,
        physics: JellyScroll.physics,
        crossAxisCount: 2,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        padding: EdgeInsets.fromLTRB(side, 0, side, bottom),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        itemCount: walls.length,
        itemBuilder: staggered((context, i) => WavyRow(
            row: i ~/ 2, child: Bouncy(child: _card(walls[i])))),
      ),
    );
  }

  Widget _card(Wallpaper wall) {
    return Builder(
      builder: (card) => GestureDetector(
        onTap: () {
          FocusScope.of(card).unfocus();
          onOpen?.call();
          openWallpaper(card, wall);
        },
        child: Stack(fit: StackFit.expand, children: [
          cachedImage(wall.thumbnail),
          NamePill(
              imageUrl: wall.thumbnail, name: wall.name, size: PillSize.small),
        ]),
      ),
    );
  }
}
