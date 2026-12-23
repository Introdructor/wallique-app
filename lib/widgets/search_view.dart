import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:wallique/utils/haptics.dart';
import 'package:wallique/bloc/data_bloc.dart';
import 'package:wallique/models/wallpaper_model.dart';
import 'package:wallique/utils/motion.dart';
import 'package:wallique/utils/wallpaper_search.dart';
import 'package:wallique/widgets/wallpaper_tile.dart';

/// Round glass search button for page headers.
class SearchIconButton extends StatelessWidget {
  final VoidCallback onTap;
  const SearchIconButton({Key? key, required this.onTap}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Bouncy(pressed: 0.88, child: IconButton(
      tooltip: 'Search',
      onPressed: onTap,
      icon: const Icon(Icons.search_rounded, size: 22),
      style: IconButton.styleFrom(
        fixedSize: const Size.square(40),
        minimumSize: const Size.square(40),
        padding: EdgeInsets.zero,
        foregroundColor: scheme.onSurface,
        backgroundColor: scheme.onSurface.withOpacity(0.12),
        side: BorderSide(color: scheme.onSurface.withOpacity(0.24)),
      ),
    ));
  }
}

/// Search box, colour dots, category chips and results for [source].
class SearchView extends StatefulWidget {
  final List<Wallpaper> source;
  final String hint;
  final String tag;
  final VoidCallback onClose;
  final String query;
  final String? colour;
  final double bottom;

  /// Describes the results, such as "5 of 24 saved".
  final String Function(int found, String? colour) countLabel;

  /// Shown until something is typed or picked; without it, everything is.
  final Widget Function(ValueChanged<String> search)? idle;
  final Widget Function(String query, String? colour) empty;
  final ValueChanged<String>? onUsed;

  const SearchView({
    Key? key,
    required this.source,
    required this.hint,
    required this.tag,
    required this.onClose,
    required this.countLabel,
    required this.empty,
    this.query = '',
    this.colour,
    this.bottom = 24,
    this.idle,
    this.onUsed,
  }) : super(key: key);

  @override
  State<SearchView> createState() => _SearchViewState();
}

class _SearchViewState extends State<SearchView> {
  late final _text = TextEditingController(text: widget.query);
  late String? _colour = widget.colour;
  String? _category;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _search(String query) {
    FocusScope.of(context).unfocus();
    setState(() {
      _text.text = query;
      _category = null;
    });
  }

  void _used() {
    final query = _text.text.trim();
    if (query.isNotEmpty) widget.onUsed?.call(query);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colours = context.watch<DataBloc>().colours;
    // needs pages that do not resize for the keyboard, or this reads as 0
    final typing = MediaQuery.viewInsetsOf(context).bottom > 0;
    final query = _text.text.trim();
    final idle =
        widget.idle != null && query.isEmpty && _colour == null;
    final matches = idle
        ? const <Wallpaper>[]
        : searchWallpapers(widget.source,
            query: query, colour: _colour, colours: colours);
    final categories = categoriesIn(matches);
    final category = categories.contains(_category) ? _category : null;
    final results = category == null
        ? matches
        : matches.where((w) => w.collections == category).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(6, 8, 16, 0),
          child: Row(children: [
            IconButton(
                tooltip: 'Back',
                onPressed: widget.onClose,
                icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19)),
            Expanded(child: _field(scheme)),
          ]),
        ),
        if (idle && colours.isNotEmpty) const SearchHeading('Colour'),
        if (colours.isNotEmpty) _dots(scheme, idle ? 0 : 12),
        if (idle)
          Expanded(child: _guard(typing, widget.idle!(_search)))
        else if (results.isEmpty)
          Expanded(child: _guard(typing, widget.empty(query, _colour)))
        else ...[
          if (categories.length > 1) _chips(scheme, categories, category),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 10),
            child: Text(widget.countLabel(results.length, _colour),
                style: TextStyle(
                    color: scheme.onSurfaceVariant, fontSize: 12.5)),
          ),
          Expanded(
            child: _guard(
                typing,
                WallpaperGrid(
                    // new results start at the top
                    key: ValueKey('$query|$_colour|$category'),
                    walls: results,
                    tag: widget.tag,
                    bottom: widget.bottom,
                    onOpen: _used)),
          ),
        ],
      ],
    );
  }

  /// With the keyboard up, touching the results only lowers it, so nothing
  /// opens by accident.
  Widget _guard(bool typing, Widget child) {
    void lower([_]) => FocusManager.instance.primaryFocus?.unfocus();
    return Stack(fit: StackFit.expand, children: [
      child,
      if (typing)
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTap: lower,
          onVerticalDragStart: lower,
          onHorizontalDragStart: lower,
        ),
    ]);
  }

  Widget _field(ColorScheme scheme) {
    OutlineInputBorder edge(double opacity) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(24),
        borderSide: BorderSide(color: scheme.onSurface.withOpacity(opacity)));
    return TextField(
      controller: _text,
      autofocus: widget.query.isEmpty && widget.colour == null,
      textInputAction: TextInputAction.search,
      autocorrect: false,
      onChanged: (_) => setState(() => _category = null),
      onSubmitted: (_) => _used(),
      style: TextStyle(color: scheme.onSurface, fontSize: 14.5),
      decoration: InputDecoration(
        hintText: widget.hint,
        hintStyle: TextStyle(color: scheme.onSurface.withOpacity(0.55)),
        isDense: true,
        filled: true,
        fillColor: scheme.onSurface.withOpacity(0.10),
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        prefixIcon: Icon(Icons.search_rounded,
            size: 21, color: scheme.onSurface),
        suffixIcon: _text.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Clear',
                onPressed: () => setState(() {
                      _text.clear();
                      _category = null;
                    }),
                icon: const Icon(Icons.close_rounded, size: 20)),
        enabledBorder: edge(0.20),
        focusedBorder: edge(0.36),
      ),
    );
  }

  Widget _dots(ColorScheme scheme, double top) {
    return Padding(
      padding: EdgeInsets.fromLTRB(14, top, 14, 0),
      child: Row(children: [
        for (final (name, color) in searchColours)
          Expanded(
            child: Semantics(
              button: true,
              selected: _colour == name,
              label: '$name wallpapers',
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  FocusScope.of(context).unfocus();
                  Buzz.tick();
                  setState(() {
                    _colour = _colour == name ? null : name;
                    _category = null;
                  });
                },
                child: SizedBox(
                  height: 38,
                  child: Center(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      width: 30,
                      height: 30,
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                            width: 2,
                            color: _colour == name
                                ? scheme.onSurface
                                : Colors.transparent),
                      ),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: Border.all(
                              color: scheme.onSurface.withOpacity(0.35)),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ]),
    );
  }

  Widget _chips(ColorScheme scheme, List<String> names, String? selected) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: SizedBox(
        height: 36,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: names.length + 1,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (_, i) {
            final name = i == 0 ? null : names[i - 1];
            return SearchChip(
                label: name ?? 'All',
                selected: name == selected,
                onTap: () {
                  FocusScope.of(context).unfocus();
                  Buzz.tick();
                  setState(() => _category = name);
                });
          },
        ),
      ),
    );
  }
}

class SearchHeading extends StatelessWidget {
  final String text;
  final Widget? action;
  const SearchHeading(this.text, {Key? key, this.action}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 4),
      child: SizedBox(
        height: 28,
        child: Row(children: [
          Expanded(
            child: Text(text,
                style: const TextStyle(
                    fontSize: 14, fontWeight: FontWeight.w600)),
          ),
          if (action != null) action!,
        ]),
      ),
    );
  }
}

class SearchChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;
  const SearchChip(
      {Key? key,
      required this.label,
      required this.onTap,
      this.icon,
      this.selected = false})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final shape = BorderRadius.circular(18);
    return Bouncy(pressed: 0.9, child: Material(
      color: selected
          ? scheme.primary.withOpacity(0.26)
          : scheme.onSurface.withOpacity(0.08),
      shape: RoundedRectangleBorder(
          borderRadius: shape,
          side: BorderSide(
              color: selected
                  ? scheme.primary.withOpacity(0.55)
                  : scheme.onSurface.withOpacity(0.16))),
      child: InkWell(
        borderRadius: shape,
        onTap: onTap,
        child: Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (icon != null) ...[
              Icon(icon, size: 15),
              const SizedBox(width: 6),
            ],
            Text(label,
                style: TextStyle(
                    fontSize: 12.5,
                    fontWeight:
                        selected ? FontWeight.w600 : FontWeight.w500)),
          ]),
        ),
      ),
    ));
  }
}
