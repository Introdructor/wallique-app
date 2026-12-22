import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

enum PreviewMode { clean, lock, home }

/// Draws a lock screen clock or home screen icons over a wallpaper.
class ScreenPreview extends StatelessWidget {
  final PreviewMode mode;
  const ScreenPreview(this.mode, {Key? key}) : super(key: key);

  static const _shadow = [
    Shadow(color: Color(0x66000000), blurRadius: 12, offset: Offset(0, 2))
  ];

  static const _icons = [
    Color(0xD9FFFFFF),
    Color(0xE6FFDC92),
    Color(0xE67FC4B1),
    Color(0xE6E58B5B),
    Color(0xD9FFFFFF),
    Color(0xE65AA0B8),
    Color(0xD9FFFFFF),
    Color(0xE6FFDC92),
  ];

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ExcludeSemantics(
        child: MediaQuery.withNoTextScaling(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 260),
            child: SizedBox.expand(key: ValueKey(mode), child: _content()),
          ),
        ),
      ),
    );
  }

  Widget? _content() {
    switch (mode) {
      case PreviewMode.clean:
        return null;
      case PreviewMode.lock:
        return _lock();
      case PreviewMode.home:
        return _home();
    }
  }

  static TextStyle _style(double size, FontWeight weight) => TextStyle(
      color: Colors.white,
      fontSize: size,
      fontWeight: weight,
      height: 1.2,
      shadows: _shadow);

  Widget _lock() {
    final now = DateTime.now();
    return Padding(
      padding: const EdgeInsets.only(top: 104),
      child: Column(children: [
        Text(DateFormat('EEE, d MMMM').format(now),
            style: _style(15, FontWeight.w600)),
        Text(DateFormat('h:mm').format(now),
            style: _style(82, FontWeight.w500)
                .copyWith(height: 1.1, letterSpacing: -3)),
      ]),
    );
  }

  Widget _home() {
    final now = DateTime.now();
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 112, 24, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(DateFormat('EEE d').format(now),
              style: _style(30, FontWeight.w600)),
          Text(DateFormat('MMMM').format(now),
              style: _style(15, FontWeight.w500)),
          const SizedBox(height: 28),
          for (var row = 0; row < 2; row++)
            Padding(
              padding: const EdgeInsets.only(bottom: 22),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (final color in _icons.skip(row * 4).take(4))
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(16)),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
