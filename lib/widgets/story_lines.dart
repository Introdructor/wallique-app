import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Slim lines that show which card is in front. The light moves along with the
/// finger, and lines that were passed keep some of the accent colour.
class StoryLines extends StatelessWidget {
  final int count;
  final ValueListenable<double> page;
  const StoryLines({Key? key, required this.count, required this.page})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: SizedBox(
        height: 14,
        child: ValueListenableBuilder<double>(
          valueListenable: page,
          builder: (context, value, _) => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < count; i++)
                _line(value.clamp(0.0, count - 1.0).toDouble() - i, scheme),
            ],
          ),
        ),
      ),
    );
  }

  /// [passed] is 0 on the current card, above 0 before it and below 0 after.
  Widget _line(double passed, ColorScheme scheme) {
    final light = (1 - passed.abs()).clamp(0.0, 1.0).toDouble();
    final rest = passed > 0
        ? scheme.primary.withOpacity(0.45)
        : scheme.onSurface.withOpacity(0.22);
    return Container(
      width: 19,
      height: 3.5,
      margin: const EdgeInsets.symmetric(horizontal: 2.5),
      decoration: BoxDecoration(
        color: Color.lerp(rest, scheme.primary, light),
        borderRadius: BorderRadius.circular(2),
        boxShadow: [
          BoxShadow(
              color: scheme.primary.withOpacity(0.6 * light), blurRadius: 8),
        ],
      ),
    );
  }
}
