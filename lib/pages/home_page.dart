import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

// import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';
import 'package:wallique/utils/haptics.dart';
import 'package:wallique/bloc/auto_bloc.dart';
import 'package:wallique/bloc/data_bloc.dart';
import 'package:wallique/bloc/internet_bloc.dart';
import 'package:wallique/bloc/sign_in_bloc.dart';
import 'package:wallique/bloc/user_bloc.dart';
import 'package:dots_indicator/dots_indicator.dart';
import 'package:wallique/models/config_file.dart';
import 'package:wallique/pages/category/category_page.dart';
import 'package:wallique/pages/details_page.dart';
import 'package:wallique/pages/explore_page.dart';
import 'package:wallique/models/wallpaper_model.dart';
import 'package:wallique/widgets/card_pager.dart';
import 'package:wallique/pages/favourite_page.dart';
import 'package:wallique/pages/new_wallpapers_page.dart';
import 'package:wallique/pages/no_internet_page.dart';
import 'package:wallique/pages/search_page.dart';
import 'package:wallique/utils/motion.dart';
import 'package:wallique/utils/news.dart';
import 'package:wallique/utils/resume.dart';
import 'package:wallique/widgets/drawer_widget.dart';
import 'package:wallique/widgets/name_pill.dart';
import 'package:wallique/widgets/profile_card.dart';
import 'package:wallique/widgets/search_view.dart';
import 'package:wallique/widgets/tab_bar.dart';
import 'dart:core';

import 'package:wallique/widgets/shimmer_loading_widget.dart';

/// Outer scaffold, so the menu opens above the floating tab bar.
final homeScaffoldKey = GlobalKey<ScaffoldState>();

class HomeTab extends StatefulWidget {
  const HomeTab({Key? key}) : super(key: key);

  @override
  _HomeTabState createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  int listIndex = 0;
  int currentPage = 0;

  Future getData() async {
    Future.delayed(const Duration(milliseconds: 0)).then((value) {
      final sb = context.read<SignInBloc>();
      final db = context.read<DataBloc>();
      sb.getDataFromSP();
    });
  }

  // initOneSignal() {
  //   OneSignal.shared.setAppId(Config().oneSignalAppId);
  // }

  @override
  void initState() {
    super.initState();
    getData();
    // initOneSignal();
  }

  Widget _featured(Wallpaper i, double shift) {
    return GestureDetector(
      onTap: () => Navigator.push(context,
          MaterialPageRoute(builder: (context) => DetailsPage(wallpaper: i))),
      child: Padding(
        padding:
            const EdgeInsets.only(left: 10, right: 10, top: 10, bottom: 50),
        child: Stack(fit: StackFit.expand, children: [
          Hero(
              tag: i.name,
              child: ParallaxImage(
                  url: i.thumbnail, shift: shift, radius: 20)),
          NamePill(
              imageUrl: i.thumbnail,
              name: i.name,
              detail: i.collections,
              shift: shift,
              size: PillSize.large),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // our bloc
    final internetbloc = context.watch<InternetBloc>();
    double h = MediaQuery.of(context).size.height;
    double w = MediaQuery.of(context).size.width;

    // blocs
    final db = context.watch<DataBloc>();

    return internetbloc.hasInternet == false
        ? const NoInternetPage()
        : Scaffold(
            body: SafeArea(
              child: Column(children: <Widget>[
                // navigation bar
                Wave(depth: 0, child: Container(
                    padding: const EdgeInsets.only(left: 8, right: 10),
                    alignment: Alignment.centerLeft,
                    height: 70,
                    child: Row(children: <Widget>[
                      IconButton(
                          onPressed: () {
                            homeScaffoldKey.currentState!.openDrawer();
                          },
                          icon: const Icon(FontAwesomeIcons.stream,
                              size: 20)),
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
                      SearchIconButton(
                          onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const SearchPage()))),
                      const SizedBox(width: 12),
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
                          showProfileCard(context);
                        },
                      ),
                      const SizedBox(width: 10)
                    ]))),
                // carousel effect
                Wave(depth: 0.5, child: Stack(children: <Widget>[
                  SizedBox(
                    height: h * 0.68,
                    child: db.allWallpapers.isEmpty
                        ? const ShimmerLoadingWidget()
                        : CardPager(
                            viewportFraction: 0.90,
                            count: db.allWallpapers.take(6).length,
                            onPageChanged: (index) =>
                                setState(() => listIndex = index),
                            itemBuilder: (context, index, shift) =>
                                _featured(db.allWallpapers[index], shift),
                          ),
                  ),
                ])),
                //dots indicator
                db.allWallpapers.isEmpty
                    ? const SizedBox.shrink()
                    : Wave(depth: 1, child: DotsIndicator(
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
                      )),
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
  final PageController _pages = PageController(initialPage: Resume.tab);
  int _jumps = 0; // taps still sliding to their tab
  late final _data = context.read<DataBloc>();
  late final _user = context.read<UserBloc>();

  @override
  void initState() {
    super.initState();
    _data.addListener(_feedAuto);
    _user.addListener(_feedAuto);
    _feedAuto();
    News.onOpen = _openNews;
    _openNews();
  }

  // A tapped notification: one wallpaper opens, more come as a list.
  Future<void> _openNews() async {
    final news = await News.take();
    if (news == null || !mounted) return;
    List<Wallpaper> find() => [
          for (final wall in _data.allWallpapers)
            if (news.urls.contains(wall.url)) wall
        ];
    var walls = find();
    if (walls.length < news.urls.length) {
      await _data.refresh(); // newer than the list on the phone
      walls = find();
    }
    if (walls.isEmpty || !mounted) return;
    Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => walls.length == 1
                ? DetailsPage(wallpaper: walls.first, apply: news.apply)
                : NewWallpapersPage(walls: walls)));
  }

  // New and newly saved wallpapers join the automatic changer.
  Future<void> _feedAuto() async {
    final auto = context.read<AutoBloc>();
    final sb = context.read<SignInBloc>();
    if (_data.allWallpapers.isEmpty) return;
    var saved = _user.localUrls;
    try {
      saved = await _user.savedUrls(sb.isSignedIn ? sb.uid : null);
    } catch (_) {
      // offline: what is known already has to do
    }
    await auto.feed(_data.allWallpapers, saved);
  }

  @override
  void dispose() {
    _data.removeListener(_feedAuto);
    _user.removeListener(_feedAuto);
    News.onOpen = null;
    _pages.dispose();
    Resume.tab = 0; // signing in again starts on Home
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
        if (homeScaffoldKey.currentState?.isDrawerOpen ?? false) {
          homeScaffoldKey.currentState!.closeDrawer();
          return;
        }
        if ((_pages.page ?? 0) > 2.5 && savedSearchOpen.value) {
          savedSearchOpen.value = false;
          return;
        }
        if ((_pages.page ?? 0) > 0.5) {
          _goTo(0);
        } else {
          SystemNavigator.pop();
        }
      },
      child: Scaffold(
        key: homeScaffoldKey,
        resizeToAvoidBottomInset: false, // the tab bar stays under the keyboard
        drawer: DrawerWidget(page: context),
        drawerScrimColor: Colors.black54,
        body: Stack(children: [
          PageView(
            controller: _pages,
            onPageChanged: (i) {
              Resume.tab = i;
              // a tap has already vibrated, also when it passes other tabs
              if (_jumps == 0) Buzz.tick();
            },
            // no sliding to another tab while the keyboard is up
            physics: MediaQuery.viewInsetsOf(context).bottom > 0
                ? const NeverScrollableScrollPhysics()
                : const BouncyPagePhysics(parent: BouncingScrollPhysics()),
            children: [
              for (final (i, page) in [
                const HomeTab(),
                const CategoryPage(),
                const Padding(
                    padding: EdgeInsets.only(bottom: 90),
                    child: ExplorePage()),
                FavouritePage(key: ValueKey(uid), uid: uid),
              ].indexed)
                WavyPage(controller: _pages, page: i, child: page),
            ],
          ),
          Positioned(
            left: 46,
            right: 46,
            bottom: MediaQuery.of(context).padding.bottom + 16,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 320),
                child: FloatingTabBar(controller: _pages, onTap: _goTo),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  // Lands with a small bounce, which does not grow with the distance.
  Future<void> _goTo(int index) async {
    final steps = ((_pages.page ?? 0) - index).abs();
    if (steps > 0.5) Buzz.tick();
    _jumps++;
    await _pages.animateToPage(index,
        duration: const Duration(milliseconds: 550),
        curve: Cubic(0.175, 0.885, 0.32, 1 + 0.275 / (steps < 1 ? 1 : steps)));
    _jumps--;
  }
}
