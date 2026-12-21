import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:provider/provider.dart';
import 'package:walpixapp/pages/details_page.dart';

import '../bloc/data_bloc.dart';
import '../models/wallpaper_model.dart';
import 'cached_network_image.dart';

class TrendingPostsTab extends StatefulWidget {
  const TrendingPostsTab({Key? key}) : super(key: key);

  @override
  _TrendingPostsTabState createState() => _TrendingPostsTabState();
}

class _TrendingPostsTabState extends State<TrendingPostsTab>
    with AutomaticKeepAliveClientMixin {

  ScrollController? scrollController;
  DocumentSnapshot? _lastVisible;
  late bool _isLoading;
  late List<Wallpaper> data;

  @override
  void initState() {
    scrollController = ScrollController()..addListener(_scrollListener);
    super.initState();
    _isLoading = true;
    _getData();
  }

  List<Wallpaper> _shuffleWallpapers(List<Wallpaper> wallpapers) {
    List<Wallpaper> shuffledList = List.from(wallpapers);
    Random random = Random();
    for (int i = shuffledList.length - 1; i > 0; i--) {
      int j = random.nextInt(i + 1);
      Wallpaper temp = shuffledList[i];
      shuffledList[i] = shuffledList[j];
      shuffledList[j] = temp;
    }

    return shuffledList;
  }

  Future<Null> _getData() async {
    final db = context.read<DataBloc>();

    if (_lastVisible == null) {
      data = _shuffleWallpapers(db.allWallpapers);
    } else {}

    setState(() => _isLoading = false);
    return null;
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

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Column(
      children: [
        Expanded(
          child: StaggeredGridView.countBuilder(
            controller: scrollController,
            crossAxisCount: 4,
            itemCount: data.length + 1,
            itemBuilder: (BuildContext context, int index) {
              if (index < data.length) {
                final Wallpaper d = data[index];
                return GestureDetector(
                  child: Stack(
                    children: <Widget>[
                      Hero(
                          tag: 'trending$index',
                          child: cachedImage(d.thumbnail)),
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
                            padding: const EdgeInsets.all(5.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  d.collections,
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
            padding: const EdgeInsets.all(16),
          ),
        ),
      ],
    );
  }

  @override
  bool get wantKeepAlive => true;
}
