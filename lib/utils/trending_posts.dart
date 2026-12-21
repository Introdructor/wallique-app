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

