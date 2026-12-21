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

