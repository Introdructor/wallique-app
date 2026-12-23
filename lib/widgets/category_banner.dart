import 'package:flutter/material.dart';
import 'package:wallique/utils/cached_network_image.dart';
import 'package:wallique/widgets/name_pill.dart';

/// Wide picture with the category name on glass inside it.
class CategoryBanner extends StatelessWidget {
  final String imageUrl;
  final String name;
  final int count;

  const CategoryBanner(
      {Key? key,
      required this.imageUrl,
      required this.name,
      required this.count})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 148,
      child: Stack(fit: StackFit.expand, children: [
        cachedImage(imageUrl),
        NamePill(
            imageUrl: imageUrl,
            name: name,
            detail: count == 1 ? '1 wallpaper' : '$count wallpapers',
            size: PillSize.medium),
      ]),
    );
  }
}
