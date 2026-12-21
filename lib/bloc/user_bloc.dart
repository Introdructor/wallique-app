import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../models/wallpaper_model.dart';
import 'data_bloc.dart';

class UserBloc extends ChangeNotifier {
  final FirebaseFirestore firebaseFirestore = FirebaseFirestore.instance;

  // handling the press of love icon
  handleLoveIconBeingClicked(BuildContext context, Wallpaper wallpaper, String uid, DataBloc db) async {
    final DocumentReference ref = firebaseFirestore.collection('users').doc(uid);

    DocumentSnapshot snap = await ref.get();

    if (!snap.exists) {
      // If the document does not exist, create it with an empty loved_items array
      await ref.set({
        'loved_items': [],
      });
      snap = await ref.get(); // Fetch the newly created document
    }

    List lovedItems = List.from(snap['loved_items']);

    Map<String, dynamic> wallpaperMap = {
      'author': wallpaper.author,
      'name': wallpaper.name,
      'url': wallpaper.url,
      'collections': wallpaper.collections,
      'thumbnail': wallpaper.thumbnail,
    };

    bool itemExists = lovedItems.any((item) => item['url'] == wallpaper.url);

    if (itemExists) {
      // Remove the item
      lovedItems.removeWhere((item) => item['url'] == wallpaper.url);
      await ref.update({'loved_items': lovedItems});
    } else {
      // Add the item
      lovedItems.add(wallpaperMap);
      await ref.update({'loved_items': lovedItems});
    }

    notifyListeners();
  }
}
