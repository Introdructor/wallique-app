import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:provider/provider.dart';
import 'package:wallique/bloc/data_bloc.dart';
import 'package:wallique/models/wallpaper_model.dart';
import 'package:wallique/pages/details_page.dart';
import 'package:wallique/utils/motion.dart';
import 'package:wallique/utils/staggered.dart';
import 'package:wallique/widgets/wallpaper_card.dart';

/// The one page behind every category, new ones included.
class CategoryItemPage extends StatelessWidget {
  final String? title;
  final String? selectedCatagory;

  const CategoryItemPage({Key? key, required this.title, this.selectedCatagory})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    final db = context.watch<DataBloc>();
    final walls = db.allWallpapers
        .where((w) => w.collections == selectedCatagory)
        .toList();
    return Scaffold(
      appBar: AppBar(centerTitle: false, title: Text(title!)),
      body: JellyScroll(
        onRefresh: db.refresh,
        builder: (controller) => MasonryGridView.count(
          controller: controller,
          physics: JellyScroll.physics,
          crossAxisCount: 2,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          padding: EdgeInsets.fromLTRB(
              15, 15, 15, MediaQuery.of(context).padding.bottom + 24),
          itemCount: walls.length,
          itemBuilder: staggered((context, i) => WavyRow(
              row: i ~/ 2, child: Bouncy(child: _card(context, walls[i], i)))),
        ),
      ),
    );
  }

  Widget _card(BuildContext context, Wallpaper wall, int i) {
    return GestureDetector(
      onTap: () => Navigator.push(context,
          MaterialPageRoute(builder: (_) => DetailsPage(wallpaper: wall))),
      child: WallpaperCard(
          imageUrl: wall.thumbnail,
          heroTag: 'category$i',
          title: wall.name,
          subtitle: wall.author),
    );
  }
}
