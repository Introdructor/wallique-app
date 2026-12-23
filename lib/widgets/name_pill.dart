import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:wallique/utils/cached_network_image.dart';
import 'package:wallique/widgets/card_pager.dart';

enum PillSize { small, medium, large }

/// Name on frosted glass, in the bottom left corner of a picture. Goes on top
/// of the picture in a [Stack].
///
/// What shows through is the same picture decoded very small, which looks
/// blurred without the cost of blurring while scrolling.
class NamePill extends StatelessWidget {
  final String imageUrl;
  final String name;
  final String detail;
  final PillSize size;

  /// The drift of a [ParallaxImage], so that the glass moves with it.
  final double? shift;

  const NamePill(
      {Key? key,
      required this.imageUrl,
      required this.name,
      required this.detail,
      this.size = PillSize.small,
      this.shift})
      : super(key: key);

  static const _shadow = [Shadow(color: Color(0x73000000), blurRadius: 3)];

  // gap to the edge, corner, padding, name and detail text
  static const _sizes = {
    PillSize.small:
        (8.0, 14.0, EdgeInsets.symmetric(horizontal: 11, vertical: 6), 12.5, 10.5),
    PillSize.medium:
        (10.0, 16.0, EdgeInsets.symmetric(horizontal: 14, vertical: 8), 16.0, 11.0),
    PillSize.large:
        (14.0, 20.0, EdgeInsets.symmetric(horizontal: 17, vertical: 10), 18.0, 12.0),
  };

  @override
  Widget build(BuildContext context) {
    final gap = _sizes[size]!.$1;
    return Positioned.fill(
      child: LayoutBuilder(
        builder: (context, box) => Padding(
          padding: EdgeInsets.all(gap),
          child: Align(
              alignment: Alignment.bottomLeft, child: _glass(box.biggest)),
        ),
      ),
    );
  }

  Widget _glass(Size card) {
    final (gap, corner, padding, nameSize, detailSize) = _sizes[size]!;
    final radius = BorderRadius.circular(corner);
    return Container(
      foregroundDecoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(color: Colors.white.withOpacity(0.30)),
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(children: [
          // lined up with the picture behind it
          Positioned(
            left: -gap,
            bottom: -gap,
            width: card.width,
            height: card.height,
            child: _picture(),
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
            padding: padding,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: nameSize,
                        fontWeight: FontWeight.w600,
                        decoration: TextDecoration.none,
                        shadows: _shadow)),
                Text(detail,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        color: Colors.white.withOpacity(0.85),
                        fontSize: detailSize,
                        decoration: TextDecoration.none,
                        shadows: _shadow)),
              ],
            ),
          ),
        ]),
      ),
    );
  }

  Widget _picture() {
    final image = Image(
      image: ResizeImage(
          CachedNetworkImageProvider(imageUrl,
              cacheManager: CustomCacheManager.instance),
          width: 10),
      fit: BoxFit.cover,
      filterQuality: FilterQuality.high,
      gaplessPlayback: true,
      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
    );
    if (shift == null) return image;
    return FractionalTranslation(
      translation: Offset(shift!, 0),
      child: Transform.scale(
          scale: ParallaxImage.zoom, child: SizedBox.expand(child: image)),
    );
  }
}
