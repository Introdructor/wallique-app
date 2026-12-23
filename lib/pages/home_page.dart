import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import 'package:provider/provider.dart';
import 'package:wallique/utils/haptics.dart';
import 'package:wallique/bloc/auto_bloc.dart';
import 'package:wallique/bloc/data_bloc.dart';
import 'package:wallique/bloc/internet_bloc.dart';
import 'package:wallique/bloc/sign_in_bloc.dart';
import 'package:wallique/bloc/user_bloc.dart';
import 'package:wallique/pages/category/category_item_page.dart';
import 'package:wallique/pages/category/category_page.dart';
import 'package:wallique/pages/details_page.dart';
import 'package:wallique/pages/explore_page.dart';
import 'package:wallique/models/wallpaper_model.dart';
import 'package:wallique/widgets/card_pager.dart';
import 'package:wallique/pages/favourite_page.dart';
import 'package:wallique/pages/new_wallpapers_page.dart';
import 'package:wallique/pages/no_internet_page.dart';
import 'package:wallique/pages/search_page.dart';
import 'package:wallique/utils/grow.dart';
import 'package:wallique/utils/motion.dart';
import 'package:wallique/utils/news.dart';
import 'package:wallique/utils/resume.dart';
import 'package:wallique/widgets/drawer_widget.dart';
import 'package:wallique/widgets/glide.dart';
import 'package:wallique/widgets/name_pill.dart';
import 'package:wallique/widgets/pull_to_refresh.dart';
import 'package:wallique/widgets/search_view.dart';
import 'package:wallique/widgets/story_lines.dart';
import 'package:wallique/widgets/tab_bar.dart';
import 'package:wallique/widgets/wallique_name.dart';

import 'package:wallique/widgets/shimmer_loading_widget.dart';

/// Outer scaffold, so the menu opens above the floating tab bar.
final homeScaffoldKey = GlobalKey<ScaffoldState>();

class HomeTab extends StatefulWidget {
  /// Changes when Home is tapped while it is already open.
  final Listenable toFirst;
  const HomeTab({Key? key, required this.toFirst}) : super(key: key);

  @override
  _HomeTabState createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  final _card = ValueNotifier<double>(0); // the card in front

  Future getData() async {
    await Future.delayed(Duration.zero);
    if (mounted) context.read<SignInBloc>().getDataFromSP();
  }

  @override
  void initState() {
    super.initState();
    getData();
  }

  @override
  void dispose() {
    _card.dispose();
    super.dispose();
  }

  /// Looks for new wallpapers and tells what came of it.
  Future<String> _refresh() async {
    final db = context.read<DataBloc>();
    List<String> urls() => [for (final wall in db.allWallpapers) wall.url];
    final before = urls();
    if (!await db.refresh()) return 'Could not refresh, try again';
    final after = urls();
    final added = after.toSet().difference(before.toSet()).length;
    if (before.isNotEmpty && added > 0) {
      return added == 1 ? '1 new wallpaper' : '$added new wallpapers';
    }
    return listEquals(before, after)
        ? "You're up to date"
        : 'Wallpapers updated'; // moved, removed or loaded for the first time
  }

  Widget _featured(Wallpaper i, double shift) {
    return Padding(
      padding: const EdgeInsets.only(left: 10, right: 10, top: 10),
      child: Builder(
        builder: (card) => GestureDetector(
          onTap: () => openWallpaper(card, i,
              radius: 20, zoom: ParallaxImage.zoom),
          child: Stack(fit: StackFit.expand, children: [
            ParallaxImage(url: i.thumbnail, shift: shift, radius: 20),
            NamePill(
                imageUrl: i.thumbnail,
                name: i.name,
                detail: i.collections,
                shift: shift,
                size: PillSize.large),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // our bloc
    final internetbloc = context.watch<InternetBloc>();

    // blocs
    final db = context.watch<DataBloc>();

    return internetbloc.hasInternet == false
        ? const NoInternetPage()
        : Scaffold(
            body: SafeArea(
              child: PullToRefresh(
                onRefresh: _refresh,
                child: Column(children: <Widget>[
                  // navigation bar
                  Wave(depth: 0, child: Container(
                      padding: const EdgeInsets.only(left: 8, right: 10),
                      alignment: Alignment.centerLeft,
                      height: 70,
                      child: Glide(child: Row(children: <Widget>[
                        Bouncy(pressed: 0.88, child: IconButton(
                            onPressed: () {
                              homeScaffoldKey.currentState!.openDrawer();
                            },
                            icon: const Icon(FontAwesomeIcons.stream,
                                size: 20))),
                        const SizedBox(width: 8),
                        const WalliqueName(),
                        const Spacer(),
                        Builder(
                            builder: (button) => SearchIconButton(
                                onTap: () => growInto<void>(
                                    button, const SearchPage()))),
                        const SizedBox(width: 10)
                      ])))),
                  // the cards take all the height that is left
                  Expanded(
                    child: Wave(
                      depth: 0.5,
                      child: db.allWallpapers.isEmpty
                          ? const ShimmerLoadingWidget()
                          : CardPager(
                              viewportFraction: 0.90,
                              count: db.allWallpapers.take(6).length,
                              position: _card,
                              toFirst: widget.toFirst,
                              itemBuilder: (context, index, shift) =>
                                  _featured(db.allWallpapers[index], shift),
                            ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  // which card is in front
                  Wave(
                    depth: 1,
                    child: StoryLines(
                        count: db.allWallpapers.take(6).length, page: _card),
                  ),
                  // the floating tab bar (68) and the same gap as above the lines
                  const SizedBox(height: 80),
                ]),
              ),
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
  final _homeAgain = ValueNotifier<int>(0);
  int _jumps = 0; // taps still sliding to their tab
  late final _data = context.read<DataBloc>();
  late final _user = context.read<UserBloc>();

  @override
  void initState() {
    super.initState();
    _data.addListener(_feedSoon);
    _user.addListener(_feedSoon);
    _feedSoon();
    News.onOpen = _openNews;
    _openNews();
    // only here, so that signing in or going on as a guest comes first
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) News.askOnce(Navigator.of(context));
    });
  }

  // A tapped notification: one wallpaper opens, more come as a list. News can
  // also be about a category.
  Future<void> _openNews() async {
    final news = await News.take();
    if (news == null || !mounted) return;
    final category = news.category;
    if (category != null) {
      bool known() =>
          _data.allWallpapers.any((wall) => wall.collections == category);
      if (!known()) await _data.refresh();
      if (!known() || !mounted) return;
      growInto<void>(context,
          CategoryItemPage(title: category, selectedCatagory: category),
          fromHere: false);
      return;
    }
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
    // also from above another page, as a notification can come at any time
    walls.length == 1
        ? Navigator.push(
            context,
            GrowRoute<void>(
                DetailsPage(wallpaper: walls.first, apply: news.apply),
                cover: Colors.black))
        : growInto<void>(context, NewWallpapersPage(walls: walls),
            fromHere: false);
  }

  Timer? _feed;

  // Several changes in a row are handled once, when things are quiet again.
  void _feedSoon() {
    _feed?.cancel();
    _feed = Timer(const Duration(milliseconds: 900), () {
      if (mounted) _feedAuto();
    });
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
    _data.removeListener(_feedSoon);
    _user.removeListener(_feedSoon);
    _feed?.cancel();
    News.onOpen = null;
    _pages.dispose();
    _homeAgain.dispose();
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
                HomeTab(toFirst: _homeAgain),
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
    // Home while Home is open goes back to the first card
    if (index == 0 && steps < 0.5) _homeAgain.value++;
    if (steps > 0.5) Buzz.tick();
    _jumps++;
    await _pages.animateToPage(index,
        duration: const Duration(milliseconds: 550),
        curve: Cubic(0.175, 0.885, 0.32, 1 + 0.275 / (steps < 1 ? 1 : steps)));
    _jumps--;
  }
}
