import 'package:flutter/material.dart';
import 'package:wallique/utils/soft_picture.dart';
import 'package:wallique/widgets/card_pager.dart';

enum PillSize { small, medium, large }

/// Name on frosted glass along the bottom of a picture. Goes on top of the
/// picture in a [Stack].
///
/// The glass has the strongest colour of the picture: deep with white text in
/// dark mode, pastel with black text in light mode. On big cards it is a slim
/// piece of clear glass instead, always with white text.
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
  // gap to the edge, corner, padding, name and detail text, usual height
  static const _sizes = {
    PillSize.small: (
      7.0,
      18.0,
      EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      13.0,
      11.0,
      48.0
    ),
    PillSize.medium: (
      9.0,
      20.0,
      EdgeInsets.symmetric(horizontal: 15, vertical: 8),
      16.0,
      11.5,
      56.0
    ),
    PillSize.large: (
      14.0,
      19.0,
      EdgeInsets.symmetric(horizontal: 16),
      13.5,
      12.0,
      38.0
    ),
  };

  bool get _clear => widget.size == PillSize.large;

  SoftPicture? _soft;

  // worked out again only when the card or the theme changes
  (SoftPicture?, Size, bool)? _tintOf;
  Color _tint = Colors.transparent;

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

  Color _tintFor(Size card, bool dark) {
    final key = (_soft, card, dark);
    if (_tintOf != key) {
      _tintOf = key;
      final (gap, _, _, _, _, usual) = _sizes[widget.size]!;
      if (_clear) {
        _tint = _soft?.shadeFor(card,
                Rect.fromLTWH(gap, card.height - gap - usual, 230, usual)) ??
            const Color(0x660C0E12);
        return _tint;
      }
      _tint = _soft?.glassFor(
              card,
              Rect.fromLTWH(gap, card.height - gap - usual,
                  card.width - 2 * gap, usual),
              dark: dark) ??
          SoftPicture.colorOf(null, dark: dark).withOpacity(0.8);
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
              child: _clear
                  ? _clearGlass(box.biggest)
                  : SizedBox(
                      width: double.infinity,
                      child: _glass(box.biggest, dark))),
        ),
      ),
    );
  }

  Widget _clearGlass(Size card) {
    final (gap, corner, padding, nameSize, detailSize, height) =
        _sizes[widget.size]!;
    const shadow = [Shadow(color: Color(0x73000000), blurRadius: 4)];
    return CustomPaint(
      painter: _GlassPainter(
          soft: _soft,
          card: card,
          gap: gap,
          corner: corner,
          shift: widget.shift,
          tint: _tintFor(card, true),
          dark: true,
          clear: true),
      child: SizedBox(
        height: height,
        child: Padding(
          padding: padding,
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Flexible(
              child: Text(widget.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: nameSize,
                      fontWeight: FontWeight.w600,
                      decoration: TextDecoration.none,
                      shadows: shadow)),
            ),
            Container(
              width: 4,
              height: 4,
              margin: const EdgeInsets.symmetric(horizontal: 9),
              decoration: const BoxDecoration(
                  color: Colors.white70, shape: BoxShape.circle),
            ),
            Text(widget.detail,
                maxLines: 1,
                style: TextStyle(
                    color: Colors.white.withOpacity(0.9),
                    fontSize: detailSize,
                    decoration: TextDecoration.none,
                    shadows: shadow)),
          ]),
        ),
      ),
    );
  }

  Widget _glass(Size card, bool dark) {
    final (gap, corner, padding, nameSize, detailSize, _) =
        _sizes[widget.size]!;
    final ink = dark ? Colors.white : const Color(0xFF10151C);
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
                    decoration: TextDecoration.none)),
            Text(widget.detail,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    color: ink.withOpacity(0.82),
                    fontSize: detailSize,
                    decoration: TextDecoration.none)),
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
  final Color tint;
  final bool dark;
  final bool clear;
  const _GlassPainter(
      {required this.soft,
      required this.card,
      required this.gap,
      required this.corner,
      required this.shift,
      required this.tint,
      required this.dark,
      this.clear = false});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final shape = RRect.fromRectAndRadius(rect, Radius.circular(corner));

    if (!dark) {
      // lifts the label off white pictures
      canvas.drawRRect(
          shape.shift(const Offset(0, 2)),
          Paint()
            ..color = const Color(0x24000000)
            ..maskFilter = const MaskFilter.blur(BlurStyle.outer, 5));
    }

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
    if (clear) {
      canvas.drawRect(rect,
          Paint()..color = Colors.white.withOpacity(SoftPicture.frost));
    }
    canvas.drawRect(rect, Paint()..color = tint);
    canvas.restore();

    canvas.drawRRect(
        shape.deflate(0.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = Colors.white.withOpacity(dark ? 0.35 : 0.72));
  }

  @override
  bool shouldRepaint(_GlassPainter old) =>
      old.soft != soft ||
      old.card != card ||
      old.shift != shift ||
      old.tint != tint ||
      old.dark != dark;
}
