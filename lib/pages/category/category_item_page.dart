import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:provider/provider.dart';
import 'package:wallique/bloc/data_bloc.dart';
import 'package:wallique/models/wallpaper_model.dart';
import 'package:wallique/utils/grow.dart';
import 'package:wallique/utils/motion.dart';
import 'package:wallique/utils/staggered.dart';
import 'package:wallique/utils/travel.dart';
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
    final travel = Travel.of(context); // when it opened from its banner
    return Scaffold(
      appBar: AppBar(centerTitle: false, title: Text(title!)),
      body: JellyScroll(
        onRefresh: db.refresh,
        builder: (controller) {
          travel?.scroll = controller;
          return MasonryGridView.count(
          controller: controller,
          physics: JellyScroll.physics,
          crossAxisCount: 2,
          mainAxisSpacing: Travel.gap,
          crossAxisSpacing: Travel.gap,
          padding: EdgeInsets.fromLTRB(
              Travel.side, Travel.side, Travel.side, MediaQuery.of(context).padding.bottom + 24),
          itemCount: walls.length,
          itemBuilder: staggered((context, i) => TravelCard(
              index: i,
              child: WavyRow(
                  row: i ~/ 2, child: Bouncy(child: _card(walls[i]))))),
          );
        },
      ),
    );
  }

  Widget _card(Wallpaper wall) {
    return Builder(
      builder: (card) => GestureDetector(
        onTap: () => openWallpaper(card, wall),
        child: WallpaperCard(imageUrl: wall.thumbnail, title: wall.name),
      ),
    );
  }
}
