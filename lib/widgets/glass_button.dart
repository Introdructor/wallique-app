import 'package:flutter/material.dart';
import 'package:wallique/utils/motion.dart';

/// Clear glass pill, or a round button when only [icon] is given.
class GlassButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool round;
  final bool lit; // white, to show that it is in use
  final VoidCallback? onTap;
  const GlassButton(
      {Key? key,
      required this.label,
      required this.onTap,
      this.icon,
      this.round = false,
      this.lit = false})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(26);
    final color = (lit ? const Color(0xFF14202A) : Colors.white)
        .withOpacity(onTap == null ? 0.5 : 1);
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: Bouncy(pressed: onTap == null ? 1 : 0.95, child: Material(
        type: MaterialType.transparency,
        child: Ink(
          height: 52,
          width: round ? 52 : null,
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(color: Colors.white.withOpacity(0.35)),
            gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: lit
                    ? const [Color(0xF2FFFFFF), Color(0xD9FFFFFF)]
                    : round
                    ? const [Color(0x2EFFFFFF), Color(0x1AFFFFFF)]
                    : const [Color(0x54FFFFFF), Color(0x29FFFFFF)]),
          ),
          child: InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) Icon(icon, size: 21, color: color),
                if (icon != null && !round) const SizedBox(width: 8),
                if (!round)
                  Flexible(
                    child: Text(label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: color,
                            fontSize: 15,
                            fontWeight: FontWeight.w600)),
                  ),
              ],
            ),
          ),
        ),
      )),
    );
  }
}
