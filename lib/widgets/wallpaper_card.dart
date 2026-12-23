import 'package:flutter/material.dart';
import 'package:wallique/utils/cached_network_image.dart';
import 'package:wallique/widgets/card_pager.dart';
import 'package:wallique/widgets/name_pill.dart';

/// Picture with its name on glass inside it.
class WallpaperCard extends StatelessWidget {
  final String imageUrl;
  final String heroTag;
  final String title;
  final String subtitle;

  /// Set in swipeable decks, where the picture drifts inside the card.
  final double? shift;

  const WallpaperCard(
      {Key? key,
      required this.imageUrl,
      required this.heroTag,
      required this.title,
      required this.subtitle,
      this.shift})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Stack(fit: StackFit.expand, children: [
      Hero(
          tag: heroTag,
          child: shift == null
              ? cachedImage(imageUrl)
              : ParallaxImage(url: imageUrl, shift: shift!)),
      NamePill(
          imageUrl: imageUrl,
          name: title,
          detail: subtitle,
          shift: shift,
          size: shift == null ? PillSize.small : PillSize.large),
    ]);
  }
}
