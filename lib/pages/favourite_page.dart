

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

