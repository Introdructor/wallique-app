import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:wallique/bloc/data_bloc.dart';
import 'package:wallique/pages/category/category_item_page.dart';
import 'package:wallique/utils/cached_network_image.dart';
import 'package:wallique/utils/motion.dart';
import 'package:wallique/widgets/category_banner.dart';

class CategoryPage extends StatelessWidget {
  const CategoryPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final db = context.watch<DataBloc>();
    return Scaffold(
      appBar: AppBar(centerTitle: true, title: const Text("Categories")),
      body: db.categories.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : JellyScroll(
              onRefresh: db.refresh,
              builder: (controller) => ListView.separated(
                controller: controller,
                physics: JellyScroll.physics,
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
                itemCount: db.categories.length,
                separatorBuilder: (_, __) => const SizedBox(height: 14),
                itemBuilder: (context, i) => WavyRow(
                  row: i,
                  child: Bouncy(pressed: 0.97, child: _banner(context, db, i)),
                ),
              ),
            ),
    );
  }

  Widget _banner(BuildContext context, DataBloc db, int i) {
    final name = db.categories[i]['name']!;
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) =>
                CategoryItemPage(title: name, selectedCatagory: name)),
      ),
      child: CategoryBanner(
        image: cachedImage(db.categories[i]['thumbnail']!),
        name: name,
        count: db.allWallpapers.where((w) => w.collections == name).length,
      ),
    );
  }
}
