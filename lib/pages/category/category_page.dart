import 'package:walpixapp/utils/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:walpixapp/bloc/data_bloc.dart';
import 'package:walpixapp/pages/category/category_item_page.dart';
import 'package:walpixapp/widgets/category_banner.dart';

class CategoryPage extends StatefulWidget {
  const CategoryPage({Key? key}) : super(key: key);

  @override
  _CategoryPageState createState() => _CategoryPageState();
}

class _CategoryPageState extends State<CategoryPage> {
  @override
  Widget build(BuildContext context) {
    final databloc = context.watch<DataBloc>();

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: const Text("Categories"),
      ),
      body: databloc.categories.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
              itemCount: databloc.categories.length,
              separatorBuilder: (_, __) => const SizedBox(height: 14),
              itemBuilder: (BuildContext context, int index) {
                final name = databloc.categories[index]['name']!;
                return GestureDetector(
                  child: CategoryBanner(
                    image: cachedImage(
                        databloc.categories[index]['thumbnail']!),
                    name: name,
                    count: databloc.allWallpapers
                        .where((w) => w.collections == name)
                        .length,
                  ),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => CategoryItemPage(
                          title: name, selectedCatagory: name),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
