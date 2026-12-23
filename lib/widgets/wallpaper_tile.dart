import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:wallique/models/wallpaper_model.dart';
import 'package:wallique/pages/details_page.dart';
import 'package:wallique/utils/cached_network_image.dart';
import 'package:wallique/utils/motion.dart';
import 'package:wallique/utils/staggered.dart';
import 'package:wallique/widgets/name_pill.dart';

/// Two uneven columns of wallpapers with their names on the pictures.
class WallpaperGrid extends StatelessWidget {
  final List<Wallpaper> walls;
  final String tag; // keeps hero tags apart from those on other tabs
  final double bottom;
  final double side;
  final VoidCallback? onOpen;
  const WallpaperGrid(
      {Key? key,
      required this.walls,
      required this.tag,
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
      itemBuilder: staggered((context, i) {
        final wall = walls[i];
        return WavyRow(row: i ~/ 2, child: Bouncy(child: GestureDetector(
          onTap: () {
            FocusScope.of(context).unfocus();
            onOpen?.call();
            Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => DetailsPage(wallpaper: wall)));
          },
          child: Stack(fit: StackFit.expand, children: [
            Hero(tag: '$tag-${wall.url}', child: cachedImage(wall.thumbnail)),
            NamePill(
                imageUrl: wall.thumbnail,
                name: wall.name,
                detail: wall.collections),
          ]),
        )));
      }),
    ));
  }
}
