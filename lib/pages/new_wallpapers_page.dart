import 'package:flutter/material.dart';
import 'package:wallique/models/wallpaper_model.dart';
import 'package:wallique/widgets/wallpaper_tile.dart';

/// The wallpapers that a notification was about.
class NewWallpapersPage extends StatelessWidget {
  final List<Wallpaper> walls;
  const NewWallpapersPage({Key? key, required this.walls}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(centerTitle: false, title: const Text('New wallpapers')),
      body: Padding(
        padding: const EdgeInsets.only(top: 8),
        child: WallpaperGrid(
            walls: walls,
            tag: 'new',
            bottom: MediaQuery.of(context).padding.bottom + 24),
      ),
    );
  }
}
