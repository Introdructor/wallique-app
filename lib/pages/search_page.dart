import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wallique/bloc/data_bloc.dart';
import 'package:wallique/pages/category/category_item_page.dart';
import 'package:wallique/pages/no_data_page.dart';
import 'package:wallique/utils/cached_network_image.dart';
import 'package:wallique/utils/motion.dart';
import 'package:wallique/widgets/category_banner.dart';
import 'package:wallique/widgets/search_view.dart';

/// Searches every wallpaper by name, category and colour.
class SearchPage extends StatefulWidget {
  final String query;
  final String? colour;
  const SearchPage({Key? key, this.query = '', this.colour}) : super(key: key);

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  static const _key = 'recent_searches';
  List<String> _recent = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    if (mounted) setState(() => _recent = p.getStringList(_key) ?? []);
  }

  Future<void> _save(List<String> recent) async {
    setState(() => _recent = recent);
    final p = await SharedPreferences.getInstance();
    await p.setStringList(_key, recent);
  }

  void _remember(String query) => _save([
        query,
        ..._recent.where((r) => r.toLowerCase() != query.toLowerCase()),
      ].take(6).toList());

  @override
  Widget build(BuildContext context) {
    final db = context.watch<DataBloc>();
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        bottom: false,
        child: SearchView(
          source: db.allWallpapers,
          hint: 'Search ${db.allWallpapers.length} wallpapers',
          tag: 'search',
          query: widget.query,
          colour: widget.colour,
          bottom: MediaQuery.of(context).padding.bottom + 24,
          onClose: () => Navigator.pop(context),
          onUsed: _remember,
          countLabel: (found, colour) =>
              '$found ${colour == null ? '' : '$colour '}'
              '${found == 1 ? 'wallpaper' : 'wallpapers'}',
          idle: (search) => _idle(db, search),
          empty: (_, __) => const NoDataPage(
              title: 'No wallpapers found.\nTry another word or colour.',
              icon: Icons.search_off_rounded),
        ),
      ),
    );
  }

  Widget _idle(DataBloc db, ValueChanged<String> search) {
    return JellyScroll(
      builder: (controller) => CustomScrollView(
      controller: controller,
      physics: JellyScroll.physics,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        if (_recent.isNotEmpty)
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SearchHeading('Recent',
                    action: TextButton(
                        style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            minimumSize: const Size(0, 28)),
                        onPressed: () => _save([]),
                        child: const Text('Clear',
                            style: TextStyle(fontSize: 12.5)))),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                  child: Wrap(spacing: 8, runSpacing: 8, children: [
                    for (final r in _recent)
                      SearchChip(
                          label: r,
                          icon: Icons.history_rounded,
                          onTap: () => search(r)),
                  ]),
                ),
              ],
            ),
          ),
        const SliverToBoxAdapter(child: SearchHeading('Categories')),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
              16, 4, 16, MediaQuery.of(context).padding.bottom + 24),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                mainAxisExtent: 104),
            delegate: SliverChildBuilderDelegate((context, i) {
              final name = db.categories[i]['name']!;
              return WavyRow(row: i ~/ 2, child: Bouncy(child: GestureDetector(
                onTap: () {
                  // or the keyboard would pop up again on the way back
                  FocusScope.of(context).unfocus();
                  Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => CategoryItemPage(
                              title: name, selectedCatagory: name)));
                },
                child: CategoryBanner(
                  image: cachedImage(db.categories[i]['thumbnail']!),
                  name: name,
                  count: db.allWallpapers
                      .where((w) => w.collections == name)
                      .length,
                ),
              )));
            }, childCount: db.categories.length),
          ),
        ),
      ],
    ));
  }
}
