import 'dart:ui';
import 'package:flutter/material.dart';

/// Frosted glass surface shared by the card, menu, buttons and bottom bar.
class Glass extends StatelessWidget {
  final Widget child;
  final BorderRadius radius;

  final bool border;

  /// Keep a light-on-dark look, for surfaces that sit on a photo.
  final bool onPhoto;

  const Glass(
      {Key? key,
      required this.child,
      required this.radius,
      this.border = true,
      this.onPhoto = false})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    final tint =
        onPhoto ? Colors.white : Theme.of(context).colorScheme.onSurface;
    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: onPhoto
                ? Colors.black.withOpacity(0.28)
                : Theme.of(context)
                    .colorScheme
                    .surface
                    .withOpacity(border ? 0.66 : 0.80),
            borderRadius: radius,
            border: border
                ? Border.all(color: tint.withOpacity(0.14))
                : null,
          ),
          child: child,
        ),
      ),
    );
  }
}
