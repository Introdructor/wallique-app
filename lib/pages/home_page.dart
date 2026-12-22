import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
import 'package:walpixapp/widgets/tab_bar.dart';
import 'dart:core';

import 'package:walpixapp/widgets/shimmer_loading_widget.dart';

class HomeTab extends StatefulWidget {
  const HomeTab({Key? key}) : super(key: key);

  @override
  _HomeTabState createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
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
                        height: h * 0.68,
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
                const SizedBox(height: 96), // room for the floating tab bar
                // bottom navigation bar
              ]),
            ));
  }
}

/// Keeps the four main pages side by side under one floating tab bar.
class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final PageController _pages = PageController();

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final uid = context.watch<SignInBloc>().uid;
    return PopScope(
      canPop: false,
      // Back goes to the Home tab first, then leaves the app.
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if ((_pages.page ?? 0) > 0.5) {
          _goTo(0);
        } else {
          SystemNavigator.pop();
        }
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(children: [
          PageView(
            controller: _pages,
            children: [
              const _KeepAlive(child: HomeTab()),
              const _KeepAlive(child: CategoryPage()),
              const _KeepAlive(
                  child: Padding(
                      padding: EdgeInsets.only(bottom: 90),
                      child: ExplorePage())),
              _KeepAlive(child: FavouritePage(key: ValueKey(uid), uid: uid)),
            ],
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: MediaQuery.of(context).padding.bottom + 14,
            child: FloatingTabBar(controller: _pages, onTap: _goTo),
          ),
        ]),
      ),
    );
  }

  void _goTo(int index) => _pages.animateToPage(index,
      duration: const Duration(milliseconds: 320), curve: Curves.easeOutCubic);
}

class _KeepAlive extends StatefulWidget {
  final Widget child;
  const _KeepAlive({required this.child});

  @override
  State<_KeepAlive> createState() => _KeepAliveState();
}

class _KeepAliveState extends State<_KeepAlive>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}
