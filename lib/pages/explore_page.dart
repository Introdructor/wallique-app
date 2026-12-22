import 'package:flutter/material.dart';
import 'package:walpixapp/utils/trending_posts.dart';
import 'package:walpixapp/widgets/latest_item.dart';

class ExplorePage extends StatefulWidget {
  const ExplorePage({Key? key}) : super(key: key);

  @override
  _ExplorePageState createState() => _ExplorePageState();
}

class _ExplorePageState extends State<ExplorePage>
    with TickerProviderStateMixin {
  final scaffoldKey = GlobalKey<ScaffoldState>();
  TabController? tabController;

  @override
  void initState() {
    tabController = TabController(length: 2, vsync: this);
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        key: scaffoldKey,
        appBar: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: SafeArea(
            child: TabBar(
              dividerColor: Colors.transparent,
              labelStyle: const TextStyle(
                  fontSize: 15,
                  fontFamily: "Poppins",
                  fontWeight: FontWeight.w500),
              controller: tabController,
              tabs: const [
                Tab(
                  child: Text("Trending"),
                  icon: Icon(Icons.trending_up),
                ),
                Tab(child: Text("Latest"), icon: Icon(Icons.star))
              ],
              labelColor: Theme.of(context).colorScheme.onSurface,
              indicatorColor: Theme.of(context).colorScheme.onSurface,
              unselectedLabelColor: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
            ),
          ),
        ),
        body: Column(
          children: [
            Expanded(
              child: TabBarView(
                controller: tabController,
                children: const [
                  TrendingPostsTab(),
                  LatestItems(),
                ],
              ),
            )
          ],
        ));
  }
}
