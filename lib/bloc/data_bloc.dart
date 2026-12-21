import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/wallpaper_model.dart';

class DataBloc extends ChangeNotifier {
  DataBloc() {
    getWallpapers();
  }

  final List<Wallpaper> _allWallpapers = [];
  List<Wallpaper> get allWallpapers => _allWallpapers;

  final List<Map<String, String>> _categories = [];
  List<Map<String, String>> get categories => _categories;

  Future<void> getWallpapers() async {
    final response = await http.get(
        Uri.parse('https://raw.githubusercontent.com/Introdructor/wallique_json/wallique/wallique.json')
    );

    if (kDebugMode) {
      print("Wallpapers reponse : ${response.body}");
    }
    if (response.statusCode == 200) {
      final List<dynamic> data = json.decode(response.body);

      if (kDebugMode) {
        print("Wallpapers fetched: ${data.length}");
      }

      _allWallpapers.clear();
      for (var item in data) {
        _allWallpapers.add(Wallpaper.fromJson(item));
      }

      // Extract categories from the wallpapers
      _categories.clear();
      final Map<String, String> tempCategories = {};
      for (var wallpaper in _allWallpapers) {
        if (!tempCategories.containsKey(wallpaper.collections)) {
          tempCategories[wallpaper.collections] = wallpaper.thumbnail;
        }
      }
      tempCategories.forEach((key, value) {
        _categories.add({'name': key, 'thumbnail': value});
      });

      notifyListeners();
    } else {
      throw Exception('Failed to load wallpapers');
    }
  }
}
