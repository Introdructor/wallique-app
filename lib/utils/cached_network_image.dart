import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:wallique/widgets/shimmer_loading_widget.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

/// Replaces pictures from the internet in tests.
Widget Function(String url)? testPicture;

/// The small picture at [url], in the one size that all cards use, so that it
/// is never decoded twice.
ImageProvider thumbnail(String url) => ResizeImage(
    CachedNetworkImageProvider(url, cacheManager: CustomCacheManager.instance),
    width: 540);

Widget cachedImage(imageUrl) {
  if (testPicture != null) return testPicture!(imageUrl);
  return CachedNetworkImage(
    // short, or the pictures of a page come long after the page itself
    fadeInDuration: const Duration(milliseconds: 150),
    fadeOutDuration: const Duration(milliseconds: 150),
    imageUrl: imageUrl,
    // some wallpapers have no small thumbnail; full size takes 46 MB each
    memCacheWidth: 540,
    filterQuality: FilterQuality.none,
    imageBuilder: (context, imageProvider) => Container(
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          image: DecorationImage(image: imageProvider, fit: BoxFit.cover)),
      foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: Colors.white.withOpacity(0.14))),
    ),
    placeholder: (context, url) {
      return const LoadingWidget1();
    },
    errorWidget: (context, url, error) {
      return const Center(
        child: Icon(Icons.error),
      );
    },
    cacheManager: CustomCacheManager.instance,
  );
}

class CustomCacheManager {
  static const key = 'walliqueThumbs';
  static CacheManager instance = CacheManager(
    Config(
      key,
      // room for every thumbnail, so that scrolling never downloads one twice
      stalePeriod: const Duration(days: 30),
      maxNrOfCacheObjects: 1000,
    ),
  );
}