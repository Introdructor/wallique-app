import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wallique/models/wallpaper_model.dart';

/// Favourites: in the account when signed in, on the phone for guests.
class UserBloc extends ChangeNotifier {
  static const _key = 'guest_loved_items';
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  List<Map<String, dynamic>> _local = [];
  bool _merging = false;
  late final Future<void> _loaded = _load();

  UserBloc() {
    _loaded;
  }

  Set<String> get localUrls => {for (final item in _local) '${item['url']}'};

  /// The urls of everything saved, from the account or, for guests, the phone.
  Future<Set<String>> savedUrls(String? uid) async {
    await _loaded;
    if (uid == null) return localUrls;
    final data = (await _firestore.collection('users').doc(uid).get()).data();
    return {
      for (final item in data?['loved_items'] as List? ?? []) '${item['url']}',
      ...localUrls,
    };
  }

  Future<void> _load() async {
    try {
      final p = await SharedPreferences.getInstance();
      final text = p.getString(_key);
      if (text == null) return;
      _local = [
        for (final item in json.decode(text) as List)
          Map<String, dynamic>.from(item as Map)
      ];
      notifyListeners();
    } catch (e) {
      if (kDebugMode) print('Could not read guest favourites: $e');
    }
  }

  Future<void> _saveLocal() async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_key, json.encode(_local));
  }

  Map<String, dynamic> _entry(Wallpaper w) => {
        'author': w.author,
        'name': w.name,
        'url': w.url,
        'collections': w.collections,
        'thumbnail': w.thumbnail,
      };

  /// Saves or removes a guest's favourite on this phone.
  Future<void> toggleLocal(Wallpaper wallpaper) async {
    await _loaded;
    if (localUrls.contains(wallpaper.url)) {
      _local.removeWhere((item) => item['url'] == wallpaper.url);
    } else {
      _local.add(_entry(wallpaper));
    }
    notifyListeners();
    await _saveLocal();
  }

  /// Moves a guest's favourites into the account they signed in to.
  /// They stay on the phone if this fails, and it is tried again later.
  Future<void> mergeLocal(String uid) async {
    await _loaded;
    if (_local.isEmpty || _merging) return;
    _merging = true;
    try {
      final ref = _firestore.collection('users').doc(uid);
      final loved = List.from((await ref.get()).data()?['loved_items'] ?? []);
      final known = {for (final item in loved) item['url']};
      loved.addAll(_local.where((item) => !known.contains(item['url'])));
      await ref.set({'loved_items': loved}, SetOptions(merge: true));
      _local = [];
      await _saveLocal();
      notifyListeners();
    } catch (e) {
      if (kDebugMode) print('Could not move guest favourites: $e');
    } finally {
      _merging = false;
    }
  }

  /// Saves or removes a favourite in the signed-in account.
  Future<void> toggleAccount(Wallpaper wallpaper, String uid) async {
    final ref = _firestore.collection('users').doc(uid);
    final loved = List.from((await ref.get()).data()?['loved_items'] ?? []);
    if (loved.any((item) => item['url'] == wallpaper.url)) {
      loved.removeWhere((item) => item['url'] == wallpaper.url);
    } else {
      loved.add(_entry(wallpaper));
    }
    await ref.set({'loved_items': loved}, SetOptions(merge: true));
    notifyListeners();
  }
}
