import 'dart:math';

import 'package:flutter/material.dart';
import 'package:wallique/utils/cached_network_image.dart';
import 'package:wallique/utils/soft_picture.dart';
import 'package:wallique/widgets/card_pager.dart';

enum PillSize { small, large }

/// Name on a slim piece of clear frosted glass at the bottom of a picture,
/// always with white text. Goes on top of the picture in a [Stack].
class NamePill extends StatefulWidget {
  final String imageUrl;
  final String name;
  final String? detail; // after a dot; left out where there is no room
  final PillSize size;

  /// The drift of a [ParallaxImage], so that the glass moves with it.
  final double? shift;

  const NamePill(
      {Key? key,
      required this.imageUrl,
      required this.name,
      this.detail,
      this.size = PillSize.large,
      this.shift})
      : super(key: key);

  @override
  State<NamePill> createState() => _NamePillState();
}

class _NamePillState extends State<NamePill> {
  // gap to the edge, corner, space at the sides, name and detail text, height
  static const _sizes = {
    PillSize.small: (8.0, 16.0, 11.0, 12.5, 11.0, 32.0),
    PillSize.large: (14.0, 19.0, 16.0, 13.5, 12.0, 38.0),
  };

  SoftPicture? _soft;

  // worked out again only when the card changes
  (SoftPicture?, Size)? _shadeOf;
  Color _shade = Colors.transparent;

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
    if (testPicture != null) return;
    final url = widget.imageUrl;
    _soft = SoftPicture.ready(url);
    if (_soft != null) return;
    SoftPicture.of(url).then((soft) {
      if (mounted && url == widget.imageUrl) setState(() => _soft = soft);
    });
  }

  Color _shadeFor(Size card) {
    final key = (_soft, card);
    if (_shadeOf != key) {
      _shadeOf = key;
      final (gap, _, _, _, _, height) = _sizes[widget.size]!;
      _shade = _soft?.shadeFor(
              card,
              Rect.fromLTWH(gap, card.height - gap - height,
                  min(230.0, card.width - 2 * gap), height)) ??
          const Color(0x660C0E12);
    }
    return _shade;
  }

  @override
  Widget build(BuildContext context) {
    final gap = _sizes[widget.size]!.$1;
    return Positioned.fill(
      child: LayoutBuilder(
        builder: (context, box) => Padding(
          padding: EdgeInsets.all(gap),
          child: Align(
              alignment: Alignment.bottomLeft, child: _glass(box.biggest)),
        ),
      ),
    );
  }

  Widget _glass(Size card) {
    final (gap, corner, side, nameSize, detailSize, height) =
        _sizes[widget.size]!;
    const shadow = [Shadow(color: Color(0x73000000), blurRadius: 4)];
    final detail = widget.detail;
    return CustomPaint(
      painter: _GlassPainter(
          soft: _soft,
          card: card,
          gap: gap,
          corner: corner,
          shift: widget.shift,
          shade: _shadeFor(card)),
      child: SizedBox(
        height: height,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: side),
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
            if (detail != null) ...[
              Container(
                width: 4,
                height: 4,
                margin: const EdgeInsets.symmetric(horizontal: 9),
                decoration: const BoxDecoration(
                    color: Colors.white70, shape: BoxShape.circle),
              ),
              Text(detail,
                  maxLines: 1,
                  style: TextStyle(
                      color: Colors.white.withOpacity(0.9),
                      fontSize: detailSize,
                      decoration: TextDecoration.none,
                      shadows: shadow)),
            ],
          ]),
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
  final Color shade;
  const _GlassPainter(
      {required this.soft,
      required this.card,
      required this.gap,
      required this.corner,
      required this.shift,
      required this.shade});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final shape = RRect.fromRectAndRadius(rect, Radius.circular(corner));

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
        rect, Paint()..color = Colors.white.withOpacity(SoftPicture.frost));
    canvas.drawRect(rect, Paint()..color = shade);
    canvas.restore();

    canvas.drawRRect(
        shape.deflate(0.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = Colors.white.withOpacity(0.35));
  }

  @override
  bool shouldRepaint(_GlassPainter old) =>
      old.soft != soft ||
      old.card != card ||
      old.shift != shift ||
      old.shade != shade;
}
