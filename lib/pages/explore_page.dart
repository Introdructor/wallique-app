import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:walpixapp/bloc/data_bloc.dart';
import 'package:walpixapp/models/wallpaper_model.dart';
import 'package:walpixapp/pages/details_page.dart';
import 'package:walpixapp/utils/picker.dart';
import 'package:walpixapp/widgets/glass.dart';
import 'package:walpixapp/widgets/wallpaper_card.dart';

class ExplorePage extends StatefulWidget {
  const ExplorePage({Key? key}) : super(key: key);

  @override
  State<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends State<ExplorePage> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final all = context.watch<DataBloc>().allWallpapers;
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(40, 12, 40, 8),
            child: _Switcher(
                selected: _tab, onSelect: (i) => setState(() => _tab = i)),
          ),
          Expanded(
            child: all.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : IndexedStack(
                    index: _tab,
                    children: [_DailyPicks(all), _Shuffle(all)],
                  ),
          ),
        ]),
      ),
    );
  }
}

class _Switcher extends StatelessWidget {
  final int selected;
  final ValueChanged<int> onSelect;
  const _Switcher({required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Widget item(int i, IconData icon, String label) => Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onSelect(i),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon,
                    size: 17,
                    color: i == selected
                        ? scheme.primary
                        : scheme.onSurfaceVariant),
                const SizedBox(width: 6),
                Text(label,
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: i == selected
                            ? scheme.primary
                            : scheme.onSurfaceVariant)),
              ],
            ),
          ),
        );
    return Glass(
      radius: BorderRadius.circular(28),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: SizedBox(
          height: 44,
          child: Stack(children: [
            AnimatedAlign(
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              alignment: Alignment(selected == 0 ? -1 : 1, 0),
              child: FractionallySizedBox(
                widthFactor: 0.5,
                heightFactor: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                      color: scheme.onSurface.withOpacity(0.11),
                      borderRadius: BorderRadius.circular(24)),
                ),
              ),
            ),
            Row(children: [
              item(0, Icons.auto_awesome, 'Daily picks'),
              item(1, Icons.shuffle, 'Shuffle'),
            ]),
          ]),
        ),
      ),
    );
  }
}

Widget _tile(BuildContext context, Wallpaper w, String tag) => GestureDetector(
      onTap: () => Navigator.push(context,
          MaterialPageRoute(builder: (context) => DetailsPage(wallpaper: w))),
      child: WallpaperCard(
          imageUrl: w.thumbnail,
          heroTag: tag,
          title: w.name,
          subtitle: w.collections),
    );

/// Ten wallpapers that stay the same for the whole day.
class _DailyPicks extends StatefulWidget {
  final List<Wallpaper> all;
  const _DailyPicks(this.all);

  @override
  State<_DailyPicks> createState() => _DailyPicksState();
}

class _DailyPicksState extends State<_DailyPicks> with WidgetsBindingObserver {
  final _pages = PageController(viewportFraction: 0.82);
  List<Wallpaper> _picks = [];
  int _page = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _load(); // the day may have changed
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pages.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final now = DateTime.now();
    final ids = await Picker.current(
        'daily',
        widget.all.map((w) => w.url).toList(),
        10,
        '${now.year}-${now.month}-${now.day}');
    if (mounted) setState(() => _picks = Picker.resolve(ids, widget.all));
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Expanded(
        child: PageView.builder(
          controller: _pages,
          itemCount: _picks.length,
          onPageChanged: (i) => setState(() => _page = i),
          itemBuilder: (context, i) => AnimatedScale(
            scale: i == _page ? 1 : 0.92,
            duration: const Duration(milliseconds: 250),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: _tile(context, _picks[i], 'daily$i'),
            ),
          ),
        ),
      ),
      Text(_picks.isEmpty ? '' : '${_page + 1} of ${_picks.length}',
          style: TextStyle(
              fontSize: 12,
              color: Theme.of(context).colorScheme.onSurfaceVariant)),
      const SizedBox(height: 8),
    ]);
  }
}

/// Five random wallpapers, with a short pause between shuffles.
class _Shuffle extends StatefulWidget {
  final List<Wallpaper> all;
  const _Shuffle(this.all);

  @override
  State<_Shuffle> createState() => _ShuffleState();
}

class _ShuffleState extends State<_Shuffle> {
  List<Wallpaper> _picks = [];
  bool _waiting = false;
  Timer? _timer;
  int _round = 0;

  List<String> get _ids => widget.all.map((w) => w.url).toList();

  @override
  void initState() {
    super.initState();
    Picker.current('shuffle', _ids, 5, 'saved').then(_show);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _show(List<String> ids) {
    if (!mounted) return;
    setState(() {
      _picks = Picker.resolve(ids, widget.all);
      _round++;
    });
  }

  Future<void> _shuffle() async {
    if (_waiting) return;
    setState(() => _waiting = true);
    _timer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _waiting = false);
    });
    _show(await Picker.draw('shuffle', _ids, 5));
  }

  Widget _cell(int i) => Expanded(
        child: Padding(
          padding: const EdgeInsets.all(5),
          child: i < _picks.length
              ? _tile(context, _picks[i], 'shuffle$i')
              : const SizedBox.shrink(),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(children: [
      Expanded(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 350),
          child: Padding(
            key: ValueKey(_round),
            padding: const EdgeInsets.symmetric(horizontal: 11),
            // one wide picture on top, four smaller ones below
            child: Column(children: [
              Expanded(flex: 4, child: Row(children: [_cell(0)])),
              Expanded(flex: 3, child: Row(children: [_cell(1), _cell(2)])),
              Expanded(flex: 3, child: Row(children: [_cell(3), _cell(4)])),
            ]),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Glass(
          radius: BorderRadius.circular(26),
          child: TextButton.icon(
            style: TextButton.styleFrom(
                minimumSize: const Size(170, 48),
                foregroundColor: scheme.primary),
            onPressed: _waiting ? null : _shuffle,
            icon: _waiting
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.shuffle, size: 18),
            label: Text(_waiting ? 'Wait…' : 'Shuffle'),
          ),
        ),
      ),
    ]);
  }
}
