import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:wallique/utils/cached_network_image.dart';
import 'package:wallique/utils/haptics.dart';
import 'package:wallique/utils/motion.dart';
import 'package:wallique/widgets/shimmer_loading_widget.dart';

/// Swipeable cards. [itemBuilder] gets the sideways shift for the picture
/// inside the card, so that it drifts while the card is swiped.
class CardPager extends StatefulWidget {
  final int count;
  final double viewportFraction;
  final ValueChanged<int>? onPageChanged;

  /// Follows the position while the cards slide.
  final ValueNotifier<double>? position;

  /// Slides back to the first card whenever this changes.
  final Listenable? toFirst;
  final Widget Function(BuildContext context, int index, double shift)
      itemBuilder;

  /// Around every card.
  final EdgeInsets margin;

  /// A card was tapped; the context is that of the card itself.
  final void Function(BuildContext card, int index) onOpen;

  const CardPager(
      {Key? key,
      required this.count,
      required this.itemBuilder,
      required this.onOpen,
      this.margin = EdgeInsets.zero,
      this.viewportFraction = 0.82,
      this.onPageChanged,
      this.position,
      this.toFirst})
      : super(key: key);

  @override
  State<CardPager> createState() => _CardPagerState();
}

class _CardPagerState extends State<CardPager> {
  late final PageController _pages =
      PageController(viewportFraction: widget.viewportFraction);

  @override
  void initState() {
    super.initState();
    _pages.addListener(_follow);
    widget.toFirst?.addListener(_toFirst);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _follow();
    });
  }

  void _follow() {
    if (_pages.hasClients && _pages.position.haveDimensions) {
      widget.position?.value = _pages.page!;
    }
  }

  final _cards = <int, GlobalKey>{};

  void _open(int i) {
    final card = _cards[i]?.currentContext;
    if (card != null) widget.onOpen(card, i);
  }

  /// Nothing on a page can be touched while it still slides, not even in the
  /// last moments when that can hardly be seen. A tap then ends up here.
  void _tapped(TapUpDetails d) {
    if (!_pages.hasClients || !_pages.position.haveDimensions) return;
    final step =
        _pages.position.viewportDimension * widget.viewportFraction;
    final middle = _pages.position.viewportDimension / 2;
    final i = ((_pages.page ?? 0) + (d.localPosition.dx - middle) / step)
        .round();
    if (i < 0 || i >= widget.count) return;
    _open(i);
  }

  bool _returning = false; // the cards on the way stay quiet

  Future<void> _toFirst() async {
    if (!_pages.hasClients || (_pages.page ?? 0) < 0.5) return;
    Buzz.tick();
    _returning = true;
    await _pages.animateToPage(0,
        duration: const Duration(milliseconds: 520), curve: Springs.over);
    _returning = false;
  }

  @override
  void didUpdateWidget(CardPager old) {
    super.didUpdateWidget(old);
    if (old.toFirst == widget.toFirst) return;
    old.toFirst?.removeListener(_toFirst);
    widget.toFirst?.addListener(_toFirst);
  }

  @override
  void dispose() {
    widget.toFirst?.removeListener(_toFirst);
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      excludeFromSemantics: true,
      onTapUp: _tapped,
      child: PageView.builder(
      controller: _pages,
      physics: const BouncyPagePhysics(parent: BouncingScrollPhysics()),
      itemCount: widget.count,
      onPageChanged: (i) {
        if (!_returning) Buzz.tick(); // a card snapped into place
        widget.onPageChanged?.call(i);
      },
      itemBuilder: (context, i) => AnimatedBuilder(
        animation: _pages,
        builder: (context, _) {
          final page = _pages.hasClients && _pages.position.haveDimensions
              ? _pages.page!
              : _pages.initialPage.toDouble();
          final delta = (i - page).clamp(-1.0, 1.0).toDouble();
          return Transform.scale(
            scale: 1 - 0.08 * delta.abs(),
            child: Bouncy(
                pressed: 0.97,
                child: Padding(
                  padding: widget.margin,
                  child: GestureDetector(
                    key: _cards.putIfAbsent(i, GlobalKey.new),
                    onTap: () => _open(i),
                    child: widget.itemBuilder(context, i, -0.1 * delta),
                  ),
                )),
          );
        },
      ),
    ));
  }
}

/// Rounded picture, slightly larger than its frame so it has room to move.
class ParallaxImage extends StatefulWidget {
  static const zoom = 1.22;

  final String url;
  final double shift;
  final double radius;

  const ParallaxImage(
      {Key? key, required this.url, required this.shift, this.radius = 22})
      : super(key: key);

  @override
  State<ParallaxImage> createState() => _ParallaxImageState();
}

class _ParallaxImageState extends State<ParallaxImage> {
  // made once, so that only its place changes while a card slides
  late Widget _picture = _load();

  @override
  void didUpdateWidget(ParallaxImage old) {
    super.didUpdateWidget(old);
    if (old.url != widget.url) _picture = _load();
  }

  Widget _load() => CachedNetworkImage(
        imageUrl: widget.url,
        memCacheWidth: 540,
        cacheManager: CustomCacheManager.instance,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        placeholder: (context, url) => const LoadingWidget1(),
        errorWidget: (context, url, error) =>
            const Center(child: Icon(Icons.error)),
      );

  @override
  Widget build(BuildContext context) {
    final corners = BorderRadius.circular(widget.radius);
    return Container(
      foregroundDecoration: BoxDecoration(
          borderRadius: corners,
          border: Border.all(color: Colors.white.withOpacity(0.14))),
      child: ClipRRect(
        borderRadius: corners,
        child: FractionalTranslation(
          translation: Offset(widget.shift, 0),
          child: Transform.scale(
            scale: ParallaxImage.zoom,
            child: _picture,
          ),
        ),
      ),
    );
  }
}
