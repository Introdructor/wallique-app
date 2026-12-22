import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:walpixapp/widgets/shimmer_loading_widget.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

Widget cachedImage(imageUrl) {
  return CachedNetworkImage(
    imageUrl: imageUrl,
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
  static const key = 'walliqueCache';
  static CacheManager instance = CacheManager(
    Config(
      key,
      stalePeriod: const Duration(days: 7),
      maxNrOfCacheObjects: 50,
      repo: JsonCacheInfoRepository(databaseName: key),
    ),
  );
}