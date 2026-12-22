import 'package:flutter/material.dart';
import 'package:walpixapp/widgets/glass.dart';

/// Wide picture with the category name on a small glass label.
class CategoryBanner extends StatelessWidget {
  final Widget image;
  final String name;
  final int count;

  const CategoryBanner(
      {Key? key, required this.image, required this.name, required this.count})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 148,
      child: Stack(fit: StackFit.expand, children: [
        image,
        Positioned(
          left: 10,
          bottom: 10,
          right: 10,
          child: Align(
            alignment: Alignment.bottomLeft,
            child: Glass(
              radius: BorderRadius.circular(16),
              onPhoto: true,
              child: Container(
                color: Colors.black26, // keeps white text clear on pale pictures
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w600)),
                    Text(count == 1 ? '1 wallpaper' : '$count wallpapers',
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 11)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}
