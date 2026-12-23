import 'package:flutter/material.dart';
import 'package:wallique/utils/haptics.dart';
import 'package:wallique/utils/motion.dart';
import 'package:wallique/widgets/glass.dart';
import 'package:wallique/widgets/glide.dart';

class GlassAction {
  final String label;
  final String? detail; // a small second line
  final VoidCallback onTap;
  final IconData? icon;
  final bool primary;
  final bool danger; // red, for things that are hard to take back
  const GlassAction(this.label, this.onTap,
      {this.detail, this.icon, this.primary = false, this.danger = false});
}

/// The one pop-up style used across the app.
/// Each action closes the pop-up first, then runs.
Future<void> showGlassDialog(
  BuildContext context, {
  required String title,
  String? message,
  Widget? header,
  required List<GlassAction> actions,
  bool dismissible = true,
}) {
  return showDialog(
    context: context,
    barrierDismissible: dismissible,
    barrierColor: Colors.black45,
    builder: (dialog) {
      final scheme = Theme.of(dialog).colorScheme;
      return Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        // The theme's own outline would show behind the glass one.
        shape: const RoundedRectangleBorder(),
        insetPadding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
        child: Arrive(from: 0.92, child: Glass(
          radius: BorderRadius.circular(32),
          child: Material(
            type: MaterialType.transparency,
            child: Glide(child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 28, 22, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (header != null) ...[
                    Center(child: header),
                    const SizedBox(height: 18),
                  ],
                  Text(title,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          color: scheme.onSurface,
                          fontSize: 19,
                          fontWeight: FontWeight.w600)),
                  if (message != null) ...[
                    const SizedBox(height: 8),
                    Text(message,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: scheme.onSurfaceVariant,
                            fontSize: 14,
                            height: 1.5)),
                  ],
                  const SizedBox(height: 22),
                  for (final a in actions)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Bouncy(child: FilledButton(
                        style: FilledButton.styleFrom(
                          minimumSize:
                              Size.fromHeight(a.detail == null ? 52 : 64),
                          shape: const StadiumBorder(),
                          elevation: 0,
                          backgroundColor: a.danger
                              ? const Color(0xF2DE3A4C)
                              : a.primary
                              ? scheme.primary.withOpacity(0.9)
                              : scheme.onSurface.withOpacity(0.08),
                          foregroundColor:
                              a.danger
                                  ? Colors.white
                                  : a.primary
                                      ? scheme.onPrimary
                                      : scheme.onSurface,
                          side: BorderSide(
                              color: scheme.onSurface.withOpacity(0.14)),
                        ),
                        onPressed: () {
                          a.danger ? Buzz.firm() : Buzz.tap();
                          Navigator.pop(dialog);
                          a.onTap();
                        },
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (a.icon != null) ...[
                              Icon(a.icon, size: 20),
                              const SizedBox(width: 10),
                            ],
                            Flexible(child: _words(a)),
                          ],
                        ),
                      )),
                    ),
                ],
              ),
            )),
          ),
        )),
      );
    },
  );
}

Widget _words(GlassAction a) {
  final label = Text(a.label,
      style: const TextStyle(
          fontFamily: 'Poppins', fontSize: 15, fontWeight: FontWeight.w600));
  final detail = a.detail;
  if (detail == null) return label;
  return Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      label,
      Text(detail,
          style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 11.5,
              fontWeight: FontWeight.w400)),
    ],
  );
}
