import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:walpixapp/widgets/glass.dart';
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

  // initOneSignal() {
  //   OneSignal.shared.setAppId(Config().oneSignalAppId);
  // }

  @override
  void initState() {
    super.initState();
    getData();
    admobADS();
    // initOneSignal();
  }

  @override
  Widget build(BuildContext context) {
    // our bloc
    final internetbloc = context.watch<InternetBloc>();
    final signinbloc = context.watch<SignInBloc>();
    double h = MediaQuery.of(context).size.height;
    double w = MediaQuery.of(context).size.width;

    // blocs
    final db = context.watch<DataBloc>();

    return internetbloc.hasInternet == false
        ? const NoInternetPage()
        : Scaffold(
            key: _scaffoldKey,
            backgroundColor: const Color(0xFF000000),
            drawer: DrawerWidget(ctx: context),
            drawerScrimColor: Colors.black26,
            body: SafeArea(
              child: Column(children: <Widget>[
                // navigation bar
                Container(
                    padding: const EdgeInsets.only(left: 8, right: 10),
                    alignment: Alignment.centerLeft,
                    height: 70,
                    child: Row(children: <Widget>[
                      IconButton(
                          onPressed: () {
                            _scaffoldKey.currentState!.openDrawer();
                          },
                          icon: const Icon(FontAwesomeIcons.stream,
                              size: 20, color: Colors.white)),
                      const SizedBox(width: 8),
                      Shimmer.fromColors(
                          child: Text(Config().appName,
                              style: const TextStyle(
                                fontSize: 18,
                                color: Colors.black,
                                fontWeight: FontWeight.w800,
                              )),
                          baseColor: const Color(0xffbc4e9c),
                          highlightColor: const Color(0xfff80759)),
                      const Spacer(),
                      GestureDetector(
                        child: Container(
                          height: 40,
                          width: 40,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.grey[300],
                            image: !context.watch<SignInBloc>().isSignedIn ||
                                    context.watch<SignInBloc>().imageUrl == null
                                ? DecorationImage(
                                    image: AssetImage(Config().guestAvatar))
                                : DecorationImage(
                                    image: CachedNetworkImageProvider(
                                        context.watch<SignInBloc>().imageUrl!)),
                          ),
                        ),
                        onTap: () {
                          !signinbloc.isSignedIn
                              ? showGuestUserInfo(context)
                              : showUserInfo(context, signinbloc.name,
                                  signinbloc.email, signinbloc.imageUrl);
                        },
                      ),
                      const SizedBox(width: 10)
                    ])),
                // carousel effect
                Stack(children: <Widget>[
                  CarouselSlider(
                    options: CarouselOptions(
                        enlargeStrategy: CenterPageEnlargeStrategy.height,
                        initialPage: 0,
                        viewportFraction: 0.90,
                        enlargeCenterPage: true,
                        enableInfiniteScroll: false,
                        height: h * 0.70,
                        onPageChanged: (int index, r) {
                          setState(() {
                            listIndex = index;
                          });
                        }),
                    items: db.allWallpapers.isEmpty
                        ? [0, 1]
                            .take(1)
                            .map((f) => const ShimmerLoadingWidget())
                            .toList()
                        : db.allWallpapers.take(6).map((i) {
                            return Builder(
                              builder: (BuildContext context) {
                                return Container(
                                    width: MediaQuery.of(context).size.width,
                                    margin: const EdgeInsets.symmetric(
                                        horizontal: 0),
                                    child: GestureDetector(
                                      child: CachedNetworkImage(
                                        imageUrl: i.thumbnail,
                                        imageBuilder:
                                            (context, imageProvider) => Hero(
                                          tag: i.name,
                                          child: Container(
                                            margin: const EdgeInsets.only(
                                                left: 10,
                                                right: 10,
                                                top: 10,
                                                bottom: 50),
                                            decoration: BoxDecoration(
                                                color: Colors.grey[200],
                                                borderRadius:
                                                    BorderRadius.circular(20),
                                                boxShadow: <BoxShadow>[
                                                  BoxShadow(
                                                    color: Colors.black
                                                        .withOpacity(0.5),
                                                    blurRadius: 20,
                                                    offset: const Offset(5, 10),
                                                  ),
                                                ],
                                                image: DecorationImage(
                                                    image: imageProvider,
                                                    fit: BoxFit.cover)),
                                            child: Padding(
                                                padding: const EdgeInsets.only(
                                                    left: 30, bottom: 30),
                                                child: Row(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.end,
                                                  children: <Widget>[
                                                    Flexible(
                                                      fit: FlexFit.loose,
                                                      child: Column(
                                                        mainAxisAlignment:
                                                            MainAxisAlignment
                                                                .end,
                                                        crossAxisAlignment:
                                                            CrossAxisAlignment
                                                                .start,
                                                        children: <Widget>[
                                                          Text(
                                                            i.collections,
                                                            style: const TextStyle(
                                                                decoration:
                                                                    TextDecoration
                                                                        .none,
                                                                color: Colors
                                                                    .white,
                                                                fontSize: 14),
                                                          ),
                                                          Text(
                                                            i.name,
                                                            style: const TextStyle(
                                                                decoration:
                                                                    TextDecoration
                                                                        .none,
                                                                color: Colors
                                                                    .white,
                                                                fontSize: 25),
                                                          )
                                                        ],
                                                      ),
                                                    ),
                                                    const Spacer(),
                                                  ],
                                                )),
                                          ),
                                        ),
                                        placeholder: (context, url) =>
                                            const ShimmerLoadingWidget(),
                                        errorWidget: (context, url, error) =>
                                            const Icon(
                                          Icons.error,
                                          size: 40,
                                        ),
                                      ),
                                      onTap: () {
                                        Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                                builder: (context) =>
                                                    DetailsPage(wallpaper: i)));
                                      },
                                    ));
                              },
                            );
                          }).toList(),
                  ),
                ]),
                //dots indicator
                db.allWallpapers.isEmpty
                    ? const SizedBox.shrink()
                    : DotsIndicator(
                        dotsCount: db.allWallpapers.length < 6
                            ? db.allWallpapers.length
                            : 6,
                        position: listIndex.toDouble(),
                        decorator: DotsDecorator(
                          activeColor: const Color(0xfff80759),
                          color: Colors.grey,
                          spacing: const EdgeInsets.all(3),
                          size: const Size.square(6.0),
                          activeSize: const Size(18.0, 6.0),
                          activeShape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10.0)),
                        ),
                      ),
                const Spacer(),
                Glass(
                  radius: BorderRadius.circular(30),
                  child: SizedBox(
                  height: MediaQuery.of(context).size.height * 0.06,
                  width: w * 0.80,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: <Widget>[
                      // home
                      IconButton(
                          icon: Icon(FontAwesomeIcons.home,
                              color: Colors.white, size: 20),
                          onPressed: () {}),
                      // categories
                      IconButton(
                        icon: Icon(FontAwesomeIcons.thLarge,
                            color: Colors.white54, size: 20),
                        onPressed: () {
                          Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (context) => const CategoryPage()));
                        },
                      ),
                      //
                      IconButton(
                        icon: Icon(FontAwesomeIcons.solidCompass,
                            color: Colors.white54, size: 20),
                        onPressed: () {
                          Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (context) => const ExplorePage()));
                        },
                      ),
                      IconButton(
                        icon: Icon(FontAwesomeIcons.solidHeart,
                            color: Colors.white54, size: 20),
                        onPressed: () {
                          Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (context) => FavouritePage(
                                      uid: context.read<SignInBloc>().uid)));
                        },
                      )
                    ],
                  ),
                  ),
                ),
                const SizedBox(height: 30),
                // bottom navigation bar
              ]),
            ));
  }
}
