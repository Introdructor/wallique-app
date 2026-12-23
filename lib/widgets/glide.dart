import 'package:flutter/material.dart';

/// Where a finger glides over buttons. Null while there is none.
class GlideFinger extends ValueNotifier<Offset?> {
  GlideFinger() : super(null);

  /// The touch that began on a button.
  int? onButton;

  /// The touch that began on a slider, which needs the finger for itself.
  int? onSlider;
}

/// Every [Bouncy] in [child] answers to a finger that glides over it: the one
/// below presses in and wobbles, those near it swell and lean towards the
/// finger. A still finger is just a tap, so that changes nothing, and gliding
/// never sets anything off.
class Glide extends StatefulWidget {
  final bool on;
  final Widget child;
  const Glide({super.key, required this.child, this.on = true});

  static GlideFinger? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_GlideScope>()?.finger;

  @override
  State<Glide> createState() => GlideState();
}

class GlideState extends State<Glide> {
  final _finger = GlideFinger();
  Offset? _start;
  int? _pointer; // only the first finger counts

  /// Whether the last touch began on a button.
  bool get fromButton => _fromButton;
  bool _fromButton = false;

  @override
  void didUpdateWidget(Glide old) {
    super.didUpdateWidget(old);
    if (!widget.on && _pointer != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _end());
    }
  }

  @override
  void dispose() {
    _finger.dispose();
    super.dispose();
  }

  void _end() {
    if (!mounted) return;
    _pointer = null;
    _start = null;
    _finger.value = null;
  }

  @override
  Widget build(BuildContext context) => _GlideScope(
        finger: _finger,
        // a list that scrolls takes the finger over
        child: NotificationListener<ScrollStartNotification>(
          onNotification: (n) {
            if (n.dragDetails != null) _end();
            return false;
          },
          child: Listener(
            behavior: HitTestBehavior.translucent,
            // what lies deeper hears of a touch first, so buttons and sliders
            // have already told that it is theirs
            onPointerDown: (e) {
              if (_pointer != null) return;
              _fromButton = _finger.onButton == e.pointer;
              if (!widget.on || _finger.onSlider == e.pointer) return;
              _pointer = e.pointer;
              _start = e.position;
            },
            onPointerMove: (e) {
              final start = _start;
              if (e.pointer != _pointer || start == null) return;
              if (_finger.value == null && (e.position - start).distance < 9) {
                return;
              }
              _finger.value = e.position;
            },
            onPointerUp: (e) {
              if (e.pointer == _pointer) _end();
            },
            onPointerCancel: (e) {
              if (e.pointer == _pointer) _end();
            },
            child: widget.child,
          ),
        ),
      );
}

class _GlideScope extends InheritedWidget {
  final GlideFinger finger;
  const _GlideScope({required this.finger, required super.child});

  @override
  bool updateShouldNotify(_GlideScope old) => finger != old.finger;
}
