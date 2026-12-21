import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

// import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';
import 'package:walpixapp/bloc/ads_bloc.dart';
import 'package:walpixapp/bloc/data_bloc.dart';
import 'package:walpixapp/bloc/internet_bloc.dart';
import 'package:walpixapp/bloc/sign_in_bloc.dart';
import 'package:dots_indicator/dots_indicator.dart';
import 'package:walpixapp/models/config_file.dart';
import 'package:walpixapp/pages/category/category_page.dart';
import 'package:walpixapp/pages/details_page.dart';
import 'package:walpixapp/pages/explore_page.dart';
import 'package:walpixapp/pages/favourite_page.dart';
import 'package:walpixapp/pages/no_internet_page.dart';
import 'package:walpixapp/utils/dialog.dart';
import 'package:walpixapp/widgets/drawer_widget.dart';
import 'dart:core';

import 'package:walpixapp/widgets/shimmer_loading_widget.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int listIndex = 0;
  int currentPage = 0;
  final _scaffoldKey = GlobalKey<ScaffoldState>();

  Future getData() async {
    Future.delayed(const Duration(milliseconds: 0)).then((value) {
      final sb = context.read<SignInBloc>();
      final db = context.read<DataBloc>();
      sb.getDataFromSP();
    });
  }

  // one signal and admob initialization
  Future admobADS() async {
    await MobileAds.instance
        .initialize()
        .then((value) => context.read<AdsBloc>().loadAdmobInterstitialAd());
  }

