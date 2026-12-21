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

