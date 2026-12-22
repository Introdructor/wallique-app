import 'package:walpixapp/utils/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:walpixapp/bloc/data_bloc.dart';
import 'package:walpixapp/pages/category/category_item_page.dart';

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
          : Padding(
        padding: const EdgeInsets.fromLTRB(15, 15, 15, 0),
        child: GridView.builder(
          padding: const EdgeInsets.only(bottom: 110),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 14,
            mainAxisSpacing: 14,
            childAspectRatio: 0.85,
          ),
          itemCount: databloc.categories.length,
          itemBuilder: (BuildContext context, int index) {
            return GestureDetector(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                      child: cachedImage(
                          databloc.categories[index]['thumbnail']!)),
                  const SizedBox(height: 8),
                  Text(
                    databloc.categories[index]['name']!,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => CategoryItemPage(
                      title: databloc.categories[index]['name']!,
                      selectedCatagory: databloc.categories[index]['name']!,
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
