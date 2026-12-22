import 'package:flutter/widgets.dart';

/// Alternates tall and shorter tiles, as the old staggered grid did.
IndexedWidgetBuilder staggered(IndexedWidgetBuilder builder) =>
    (context, index) => AspectRatio(
        aspectRatio: index.isEven ? 1 / 2 : 2 / 3,
        child: builder(context, index));
