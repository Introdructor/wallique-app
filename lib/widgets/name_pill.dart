import 'package:flutter/material.dart';
import 'package:wallique/utils/soft_picture.dart';
import 'package:wallique/widgets/card_pager.dart';

enum PillSize { small, medium, large }

/// Name on frosted glass, in the bottom left corner of a picture. Goes on top
/// of the picture in a [Stack].
///
/// White text in dark mode and black text in light mode. The glass is tinted
/// only as much as the picture behind it needs for that.
class NamePill extends StatefulWidget {
  final String imageUrl;
  final String name;
  final String detail;
  final PillSize size;

  /// The drift of a [ParallaxImage], so that the glass moves with it.
  final double? shift;

  const NamePill(
      {Key? key,
      required this.imageUrl,
      required this.name,
      required this.detail,
      this.size = PillSize.small,
      this.shift})
      : super(key: key);

  @override
  State<NamePill> createState() => _NamePillState();
}

class _NamePillState extends State<NamePill> {
  // gap to the edge, corner, padding, name and detail text, usual label size
  static const _sizes = {
    PillSize.small: (
      8.0,
      14.0,
      EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      12.5,
      10.5,
      Size(150, 44)
    ),
    PillSize.medium: (
      10.0,
      16.0,
      EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      16.0,
      11.0,
      Size(190, 56)
    ),
    PillSize.large: (
      14.0,
      20.0,
      EdgeInsets.symmetric(horizontal: 17, vertical: 10),
      18.0,
      12.0,
      Size(230, 62)
    ),
  };

  SoftPicture? _soft;

  // worked out again only when the card or the theme changes
  (SoftPicture?, Size, bool)? _tintOf;
  double _tint = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(NamePill old) {
    super.didUpdateWidget(old);
    if (old.imageUrl != widget.imageUrl) _load();
  }

  void _load() {
    final url = widget.imageUrl;
    _soft = SoftPicture.ready(url);
    if (_soft != null) return;
    SoftPicture.of(url).then((soft) {
      if (mounted && url == widget.imageUrl) setState(() => _soft = soft);
    });
  }

  double _tintFor(Size card, bool dark) {
    final key = (_soft, card, dark);
    if (_tintOf != key) {
      _tintOf = key;
      final (gap, _, _, _, _, usual) = _sizes[widget.size]!;
      _tint = _soft?.tintFor(
              card,
              Rect.fromLTWH(gap, card.height - gap - usual.height,
                  usual.width, usual.height),
              dark: dark) ??
          0.45;
    }
    return _tint;
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).colorScheme.brightness == Brightness.dark;
    final gap = _sizes[widget.size]!.$1;
    return Positioned.fill(
      child: LayoutBuilder(
        builder: (context, box) => Padding(
          padding: EdgeInsets.all(gap),
          child: Align(
              alignment: Alignment.bottomLeft,
              child: _glass(box.biggest, dark)),
        ),
      ),
    );
  }

  Widget _glass(Size card, bool dark) {
    final (gap, corner, padding, nameSize, detailSize, _) =
        _sizes[widget.size]!;
    final ink = dark ? Colors.white : const Color(0xFF10151C);
    final shadow = [
      dark
          ? const Shadow(color: Color(0x66000000), blurRadius: 3)
          : const Shadow(color: Color(0x80FFFFFF), blurRadius: 6)
    ];
    return CustomPaint(
      painter: _GlassPainter(
          soft: _soft,
          card: card,
          gap: gap,
          corner: corner,
          shift: widget.shift,
          tint: _tintFor(card, dark),
          dark: dark),
      child: Padding(
        padding: padding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    color: ink,
                    fontSize: nameSize,
                    fontWeight: FontWeight.w600,
                    decoration: TextDecoration.none,
                    shadows: shadow)),
            Text(widget.detail,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    color: ink.withOpacity(0.88),
                    fontSize: detailSize,
                    decoration: TextDecoration.none,
                    shadows: shadow)),
          ],
        ),
      ),
    );
  }
}

class _GlassPainter extends CustomPainter {
  final SoftPicture? soft;
  final Size card;
  final double gap;
  final double corner;
  final double? shift;
  final double tint;
  final bool dark;
  const _GlassPainter(
      {required this.soft,
      required this.card,
      required this.gap,
      required this.corner,
      required this.shift,
      required this.tint,
      required this.dark});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final shape = RRect.fromRectAndRadius(rect, Radius.circular(corner));

    // lifts the label off plain pictures
    canvas.drawRRect(
        shape.shift(const Offset(0, 3)),
        Paint()
          ..color = const Color(0x24000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.outer, 7));

    canvas.save();
    canvas.clipRRect(shape);
    final soft = this.soft;
    if (soft != null) {
      // lined up with the picture behind the label
      final at = soft
          .place(card,
              zoom: shift == null ? 1 : ParallaxImage.zoom, shift: shift ?? 0)
          .shift(Offset(-gap, size.height + gap - card.height));
      canvas.drawImageRect(
          soft.image,
          Offset.zero &
              Size(soft.image.width.toDouble(), soft.image.height.toDouble()),
          at,
          Paint()..filterQuality = FilterQuality.medium);
    }
    canvas.drawRect(
        rect,
        Paint()
          ..color = (dark ? const Color(0xFF0C0E12) : Colors.white)
              .withOpacity(tint));
    canvas.drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              stops: const [0, 0.6],
              colors: [
                Colors.white.withOpacity(dark ? 0.12 : 0.20),
                Colors.white.withOpacity(0)
              ]).createShader(rect));
    canvas.restore();

    // thin edge that catches the light at two opposite corners
    canvas.drawRRect(
        shape.deflate(0.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..shader = LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              stops: const [0, 0.4, 0.65, 1],
              colors: [
                Colors.white.withOpacity(0.70),
                Colors.white.withOpacity(0.20),
                Colors.white.withOpacity(0.15),
                Colors.white.withOpacity(0.50),
              ]).createShader(rect));
  }

  @override
  bool shouldRepaint(_GlassPainter old) =>
      old.soft != soft ||
      old.card != card ||
      old.shift != shift ||
      old.tint != tint ||
      old.dark != dark;
}
