import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:wallique/models/wallpaper_model.dart';
import 'package:wallique/pages/details_page.dart';
import 'package:wallique/utils/cached_network_image.dart';
import 'package:wallique/utils/motion.dart';
import 'package:wallique/utils/staggered.dart';

/// Two uneven columns of wallpapers with their names on the pictures.
class WallpaperGrid extends StatelessWidget {
  static const inset = 8.0; // from the edge of a card to its name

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
          child: LayoutBuilder(builder: (context, box) => Stack(fit: StackFit.expand, children: [
            Hero(tag: '$tag-${wall.url}', child: cachedImage(wall.thumbnail)),
            Positioned(
              left: inset,
              right: inset,
              bottom: inset,
              child: Align(
                alignment: Alignment.bottomLeft,
                child: _NamePill(wall, box.biggest),
              ),
            ),
          ])),
        )));
      }),
    ));
  }
}

/// Name on frosted glass. What shows through is the same picture decoded very
/// small, which looks blurred without the cost of blurring while scrolling.
class _NamePill extends StatelessWidget {
  final Wallpaper wall;
  final Size card;
  const _NamePill(this.wall, this.card);

  static const _shadow = [Shadow(color: Color(0x73000000), blurRadius: 3)];

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(14);
    return Container(
      foregroundDecoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(color: Colors.white.withOpacity(0.30)),
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(children: [
          // lined up with the card behind it
          Positioned(
            left: -WallpaperGrid.inset,
            bottom: -WallpaperGrid.inset,
            width: card.width,
            height: card.height,
            child: Image(
              image: ResizeImage(
                  CachedNetworkImageProvider(wall.thumbnail,
                      cacheManager: CustomCacheManager.instance),
                  width: 10),
              fit: BoxFit.cover,
              filterQuality: FilterQuality.high,
              gaplessPlayback: true,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
          ),
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0x2EFFFFFF), Color(0x6B0A141A)]),
              ),
            ),
          ),
          const Positioned.fill(child: ColoredBox(color: Color(0x2E000000))),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(wall.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        shadows: _shadow)),
                Text(wall.collections,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        color: Colors.white.withOpacity(0.85),
                        fontSize: 10.5,
                        shadows: _shadow)),
              ],
            ),
          ),
        ]),
      ),
    );
  }
}
