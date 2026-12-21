import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:provider/provider.dart';
import 'package:walpixapp/models/config_file.dart';
import 'package:walpixapp/pages/details_page.dart';
import 'package:walpixapp/utils/cached_network_image.dart';
import 'package:walpixapp/utils/snacbar_widget.dart';

import '../../bloc/data_bloc.dart';
import '../../models/wallpaper_model.dart';

class CategoryItemPage extends StatefulWidget {
  final String? title;
  final String? selectedCatagory;

  const CategoryItemPage({Key? key, required this.title, this.selectedCatagory})
      : super(key: key);

  @override
  _CategoryItemPageState createState() => _CategoryItemPageState();
}

class _CategoryItemPageState extends State<CategoryItemPage> {
  ScrollController? scrollController;
  DocumentSnapshot? _lastVisible;
  late bool _isLoading;
  late List<Wallpaper> data;

  // init state
  @override
  void initState() {
    scrollController = ScrollController()..addListener(_scrollListener);
    _isLoading = true;
    _getData();
    super.initState();
  }

  @override
  void dispose() {
    scrollController!.removeListener(_scrollListener);
    super.dispose();
  }

  void _scrollListener() {
    if (!_isLoading) {
      if (scrollController!.position.pixels ==
          scrollController!.position.maxScrollExtent) {
        setState(() => _isLoading = true);
        _getData();
      }
    }
  }

  List<Wallpaper> _filteredWallpapers(
      List<Wallpaper> allWallpapers, String category) {
    return allWallpapers
        .where((wallpaper) => wallpaper.collections == category)
        .toList();
  }

  Future<Null> _getData() async {
    final db = context.read<DataBloc>();

    if (_lastVisible == null) {
      data = _filteredWallpapers(db.allWallpapers, widget.selectedCatagory!);
    } else {}

    setState(() => _isLoading = false);
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFF1E1E1E),
      appBar: AppBar(
        centerTitle: false,
        title: Text(
          widget.title!,
          style: const TextStyle(color: Colors.white),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: StaggeredGridView.countBuilder(
              crossAxisCount: 4,
              controller: scrollController,
              itemCount: data.length + 1,
              itemBuilder: (BuildContext context, int index) {
                if (index < data.length) {
                  final Wallpaper d = data[index];
                  return GestureDetector(
                    child: Stack(
                      children: <Widget>[
                        Hero(tag: 'category$index', child: cachedImage(d.thumbnail)),
                        Positioned(
                          bottom: 0,
                          left: 0,
                          right: 50,
                          child: Container(
                            decoration: BoxDecoration(
                                color: Colors.black.withOpacity(0.5),
                                borderRadius: const BorderRadius.only(
                                    bottomLeft: Radius.circular(10),
                                    topRight: Radius.circular(20))),
                            child: Padding(
                              padding: const EdgeInsets.all(4.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    d.author,
                                    style: const TextStyle(
                                        color: Colors.white, fontSize: 12),
                                  ),
                                  Text(
                                    d.name,
                                    style: const TextStyle(
                                        color: Colors.white, fontSize: 16),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    onTap: () {
                      Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (context) => DetailsPage(
                                    wallpaper: d,
                                  )));
                    },
                  );
                }
                return Center(
                  child: Opacity(
                    opacity: _isLoading ? 1.0 : 0.0,
                    child: const SizedBox(
                        width: 32.0,
                        height: 32.0,
                        child: CupertinoActivityIndicator()),
                  ),
                );
              },
              staggeredTileBuilder: (int index) =>
                  StaggeredTile.count(2, index.isEven ? 4 : 3),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              padding: const EdgeInsets.all(15),
            ),
          ),
        ],
      ),
    );
  }
}
