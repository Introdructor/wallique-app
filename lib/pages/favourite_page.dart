import 'package:walpixapp/widgets/wallpaper_card.dart';
import 'package:walpixapp/utils/staggered.dart';


import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:walpixapp/pages/sign_in_page.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';
import 'package:walpixapp/bloc/sign_in_bloc.dart';
import 'package:walpixapp/models/config_file.dart';
import 'package:walpixapp/pages/details_page.dart';
import 'package:walpixapp/pages/no_data_page.dart';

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
                  // without this an error leaves the spinner turning for ever
                  if (snapshot.hasError) {
                    // the app can remember a user whom Firebase has signed out,
                    // for example after a reinstall restores its settings
                    if (FirebaseAuth.instance.currentUser?.uid != widget.uid) {
                      return _signInAgain(context, sb);
                    }
                    final error = snapshot.error;
                    final code = error is FirebaseException
                        ? error.code
                        : error.toString();
                    return NoDataPage(
                        title: "Could not load saved wallpapers\n($code)",
                        icon: FontAwesomeIcons.triangleExclamation);
                  }
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  // a new account may have no document or no list yet
                  final data = snapshot.data.data() as Map<String, dynamic>?;
                  final List bookmarkedList = data?[_snapshotText] ?? [];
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

  Widget _signInAgain(BuildContext context, SignInBloc sb) {
    return Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      const Text('Your sign-in has expired.', textAlign: TextAlign.center),
      const SizedBox(height: 16),
      Center(
        child: FilledButton(
          onPressed: () async {
            final navigator = Navigator.of(context, rootNavigator: true);
            await sb.userSignOut();
            navigator.pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const SignInPage()),
                (route) => false);
          },
          child: const Text('Sign in again'),
        ),
      ),
      const SizedBox(height: 90),
    ]);
  }

  // building the snapshot list
  Widget _buildList(List<Wallpaper> wallpapers) {
    return MasonryGridView.count(
        crossAxisCount: 2,
        itemBuilder: staggered((BuildContext context, int index) {
          Wallpaper wallpaper = wallpapers[index];
          return GestureDetector(
              child: WallpaperCard(
                      imageUrl: wallpaper.thumbnail,
                      heroTag: wallpaper.name,
                      title: wallpaper.collections,
                      subtitle: Config().hashTag),
                  onTap: () {
                Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (context) =>
                            DetailsPage(wallpaper: wallpaper)));
              });
        }),
        itemCount: wallpapers.length,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        padding: const EdgeInsets.fromLTRB(15, 15, 15, 110),);
  }
}
