import 'dart:ui';
import 'package:flutter/material.dart';

/// Frosted glass surface shared by the card, menu, buttons and bottom bar.
class Glass extends StatelessWidget {
  final Widget child;
  final BorderRadius radius;

  const Glass({Key? key, required this.child, required this.radius})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.10),
            borderRadius: radius,
            border: Border.all(color: Colors.white.withOpacity(0.22)),
          ),
          child: child,
        ),
      ),
    );
  }
}
