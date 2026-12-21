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
