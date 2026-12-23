import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:wallique/utils/news.dart';

import '../models/wallpaper_model.dart';

// Reading long lists happens beside the screen, so it cannot hold it up.
dynamic _read(String text) => json.decode(text);

class DataBloc extends ChangeNotifier with WidgetsBindingObserver {
  DataBloc() {
    WidgetsBinding.instance.addObserver(this);
    _loadSaved();
    getWallpapers();
    _getColours();
  }

  DateTime _asked = DateTime.now();

  // Android can keep the app open for days, so coming back to it looks for new
  // wallpapers too. GitHub hands out the same list for five minutes anyway.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    if (DateTime.now().difference(_asked) < const Duration(minutes: 5)) return;
    refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// How much of each wallpaper every main colour fills, by url. In percent.
  Map<String, Map<String, int>> _colours = {};
  Map<String, Map<String, int>> get colours => _colours;

  // Search simply hides its colours if this list cannot be read.
  Future<void> _getColours() async {
    try {
      final response = await http.get(Uri.parse(
          'https://raw.githubusercontent.com/Introdructor/wallique_json/wallique/colors.json'));
      if (response.statusCode != 200) return;
      final data = await compute(_read, response.body) as Map<String, dynamic>;
      _colours = data.map(
          (url, shares) => MapEntry(url, Map<String, int>.from(shares as Map)));
      notifyListeners();
    } catch (e) {
      if (kDebugMode) print('Could not load colours: $e');
    }
  }

  final List<Wallpaper> _allWallpapers = [];
  List<Wallpaper> get allWallpapers => _allWallpapers;

  final List<Map<String, String>> _categories = [];
  List<Map<String, String>> get categories => _categories;

  /// Fetches the list again; keeps the current one if that fails.
  Future<void> refresh() async {
    _asked = DateTime.now();
    try {
      await getWallpapers().timeout(const Duration(seconds: 20));
      await _getColours().timeout(const Duration(seconds: 20));
    } catch (e) {
      if (kDebugMode) print('Could not refresh: $e');
    }
  }

  static const _savedList = 'wallpaper_list';

  /// The list from last time shows at once, until the new one arrives.
  Future<void> _loadSaved() async {
    try {
      final p = await SharedPreferences.getInstance();
      final saved = p.getString(_savedList);
      if (saved != null && _allWallpapers.isEmpty) {
        _show(json.decode(saved) as List<dynamic>);
      }
    } catch (e) {
      if (kDebugMode) print('Could not read the saved list: $e');
    }
  }

  Future<void> getWallpapers() async {
    final response = await http.get(
        Uri.parse('https://raw.githubusercontent.com/Introdructor/wallique_json/wallique/wallique.json')
    );

    if (kDebugMode) {
      print("Wallpapers reponse : ${response.body}");
    }
    if (response.statusCode == 200) {
      final p = await SharedPreferences.getInstance();
      final known = p.getString(_savedList) == response.body;
      if (known && _allWallpapers.isNotEmpty) {
        News.seen(response.body);
        return; // it is on screen already
      }
      final data = await compute(_read, response.body) as List<dynamic>;

      if (kDebugMode) {
        print("Wallpapers fetched: ${data.length}");
      }

      _show(data);
      News.seen(response.body);
      if (!known) await p.setString(_savedList, response.body);
    } else {
      throw Exception('Failed to load wallpapers');
    }
  }

  void _show(List<dynamic> data) {
    final walls = [for (final item in data) Wallpaper.fromJson(item)];
    _allWallpapers.clear();
    _allWallpapers.addAll(walls);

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
  }
}
