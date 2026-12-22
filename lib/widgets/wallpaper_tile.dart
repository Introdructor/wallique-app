import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:wallique/models/wallpaper_model.dart';
import 'package:wallique/pages/details_page.dart';
import 'package:wallique/utils/cached_network_image.dart';
import 'package:wallique/utils/motion.dart';
import 'package:wallique/utils/staggered.dart';

/// Two uneven columns of wallpapers with their names on the pictures.
class WallpaperGrid extends StatelessWidget {
  final List<Wallpaper> walls;
  final String tag; // keeps hero tags apart from those on other tabs
  final double bottom;
  final VoidCallback? onOpen;
  const WallpaperGrid(
      {Key? key,
      required this.walls,
      required this.tag,
      this.bottom = 24,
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
      padding: EdgeInsets.fromLTRB(16, 0, 16, bottom),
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
            Positioned(
              left: 8,
              right: 8,
              bottom: 8,
              child: Align(
                alignment: Alignment.bottomLeft,
                child: _NamePill(wall.name, wall.collections),
              ),
            ),
          ]),
        )));
      }),
    ));
  }
}

/// Plain tint rather than a blur, so long lists scroll smoothly.
class _NamePill extends StatelessWidget {
  final String name;
  final String category;
  const _NamePill(this.name, this.category);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.52),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.16)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600)),
          Text(category,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white70, fontSize: 10.5)),
        ],
      ),
    );
  }
}
