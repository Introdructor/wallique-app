import 'package:flutter/material.dart';
import 'package:walpixapp/utils/cached_network_image.dart';
import 'package:walpixapp/widgets/card_pager.dart';

/// Picture with its caption underneath, so nothing covers the wallpaper.
class WallpaperCard extends StatelessWidget {
  final String imageUrl;
  final String heroTag;
  final String title;
  final String? subtitle;

  /// Set in swipeable decks, where the picture drifts inside the card.
  final double? shift;

  const WallpaperCard(
      {Key? key,
      required this.imageUrl,
      required this.heroTag,
      required this.title,
      this.subtitle,
      this.shift})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
            child: Hero(
                tag: heroTag,
                child: shift == null
                    ? cachedImage(imageUrl)
                    : ParallaxImage(url: imageUrl, shift: shift!))),
        Padding(
          padding: const EdgeInsets.fromLTRB(6, 8, 6, 2),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      color: scheme.onSurface,
                      fontSize: 13,
                      fontWeight: FontWeight.w600)),
              if (subtitle != null)
                Text(subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        color: scheme.onSurfaceVariant, fontSize: 11)),
            ],
          ),
        ),
      ],
    );
  }
}
