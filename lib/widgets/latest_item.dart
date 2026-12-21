import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:provider/provider.dart';
import 'package:walpixapp/models/config_file.dart';
import 'package:walpixapp/pages/details_page.dart';
import 'package:walpixapp/utils/cached_network_image.dart';

import '../bloc/data_bloc.dart';
import '../models/wallpaper_model.dart';

class LatestItems extends StatefulWidget {
  const LatestItems({Key? key}) : super(key: key);

  @override
  _LatestItemsState createState() => _LatestItemsState();
}

class _LatestItemsState extends State<LatestItems>
    with AutomaticKeepAliveClientMixin {

  ScrollController? scrollController;
  DocumentSnapshot? _lastVisible;
  late bool _isLoading;
  late List<Wallpaper> data = [];

