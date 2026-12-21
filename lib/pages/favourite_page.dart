

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';
import 'package:walpixapp/bloc/sign_in_bloc.dart';
import 'package:walpixapp/models/config_file.dart';
import 'package:walpixapp/pages/details_page.dart';
import 'package:walpixapp/pages/no_data_page.dart';
import 'package:walpixapp/utils/cached_network_image.dart';

import '../bloc/data_bloc.dart';
import '../models/wallpaper_model.dart';

class FavouritePage extends StatefulWidget {
  final String? uid;

  const FavouritePage({Key? key, required this.uid}) : super(key: key);

  @override
  _FavouritePageState createState() => _FavouritePageState();
}

class _FavouritePageState extends State<FavouritePage> {
  Future<List<Wallpaper>> _getData(List<dynamic> bookmarkedList) async {
    final db = context.read<DataBloc>();

    // Convert bookmarkedList to Set<String> for faster lookup
    final Set<String> bookmarkedUrls = bookmarkedList.map((item) => item['url'] as String).toSet();

    // Filter the wallpapers that match the bookmarked URLs
    return db.allWallpapers.where((wallpaper) => bookmarkedUrls.contains(wallpaper.url)).toList();
  }

  @override
  Widget build(BuildContext context) {
    final sb = context.read<SignInBloc>();
    const String _collectionName = 'users';
    const String _snapshotText = 'loved_items';
    return Scaffold(
        appBar: AppBar(title: const Text("Saved Items"), centerTitle: true),
        body: (sb.guestUser == true || widget.uid == null)
            ? const NoDataPage(
                title: "No wallpapers found. \n Sign in to access this feature",
                icon: FontAwesomeIcons.heart)
            : StreamBuilder(
                stream: FirebaseFirestore.instance
                    .collection(_collectionName)
                    .doc(widget.uid!)
                    .snapshots(),
                builder: (BuildContext context, AsyncSnapshot snapshot) {
                  if (!snapshot.hasData) {
                    return const CircularProgressIndicator();
                  }
                  List bookmarkedList = snapshot.data[_snapshotText];
                  return FutureBuilder<List<Wallpaper>>(
                    future: _getData(bookmarkedList),
                    builder: (BuildContext context, AsyncSnapshot snapshot) {
                      if (!snapshot.hasData || snapshot.data.length == 0) {
                        return const NoDataPage(
                            title: "No Wallpaper are saved to your collection!",
                            icon: FontAwesomeIcons.heart);
                      } else if (snapshot.hasError) {
                        return const Center(child: Text("Error"));
                      } else if (!snapshot.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      } else {
                        return _buildList(snapshot.data);
                      }
                    },
                  );
                },
              ));
  }

  // building the snapshot list
  Widget _buildList(List<Wallpaper> wallpapers) {
    return StaggeredGridView.countBuilder(
        crossAxisCount: 4,
        itemBuilder: (BuildContext context, int index) {
          Wallpaper wallpaper = wallpapers[index];
          return GestureDetector(
              child: Stack(children: <Widget>[
                Hero(tag: wallpaper.name, child: cachedImage(wallpaper.thumbnail)),
                // category name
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
                              Config().hashTag,
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 12),
                            ),
                            Text(
                              wallpaper.collections,
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 16),
                            ),
                          ],
                        ),
                      ),
                    )),
              ]),
              onTap: () {
                Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (context) =>
                            DetailsPage(wallpaper: wallpaper)));
              });
        },
        itemCount: wallpapers.length,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        padding: const EdgeInsets.all(15),
        staggeredTileBuilder: (int index) =>
            StaggeredTile.count(2, index.isEven ? 4 : 3));
  }
}
