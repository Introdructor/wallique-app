import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gal/gal.dart';
import 'package:provider/provider.dart';

import 'package:wallique/bloc/data_bloc.dart';
import 'package:wallique/bloc/internet_bloc.dart';
import 'package:wallique/bloc/sign_in_bloc.dart';
import 'package:wallique/bloc/user_bloc.dart';
import 'package:wallique/models/config_file.dart';
import 'package:wallique/models/wallpaper_model.dart' as WALL;
import 'package:wallique/pages/no_internet_page.dart';
import 'package:wallique/theme.dart';
import 'package:wallique/utils/cached_network_image.dart';
import 'package:wallique/utils/grow.dart';
import 'package:wallique/utils/haptics.dart';
import 'package:wallique/utils/motion.dart';
import 'package:wallique/utils/resume.dart';
import 'package:wallique/utils/share_card.dart';
import 'package:wallique/utils/similar.dart';
import 'package:wallique/utils/wall_adjust.dart';
import 'package:wallique/utils/wallpaper_setter.dart';
import 'package:wallique/widgets/dial.dart';
import 'package:wallique/widgets/done_dialog.dart';
import 'package:wallique/widgets/glass.dart';
import 'package:wallique/widgets/glass_button.dart';
import 'package:wallique/widgets/glass_dialog.dart';
import 'package:wallique/widgets/glide.dart';
import 'package:wallique/widgets/screen_preview.dart';
import 'package:wallique/widgets/similar_sheet.dart';
import 'package:wallique/widgets/sliding_segments.dart';

class DetailsPage extends StatefulWidget {
  final WALL.Wallpaper? wallpaper;

  /// Goes straight to the choice of screens.
  final bool apply;

  const DetailsPage({Key? key, this.wallpaper, this.apply = false})
      : super(key: key);

  @override
  _DetailsPageState createState() => _DetailsPageState();
}

class _DetailsPageState extends State<DetailsPage> {
  // initialization
  final FirebaseFirestore firebaseFirestore = FirebaseFirestore.instance;
  final scaffoldKey = GlobalKey<ScaffoldState>();
  String altProgress = ''; // short status line, hidden when empty
  bool _busy = false; // a wallpaper is being applied or saved
  bool _sharing = false; // the card is being drawn
  bool _showControls = true;
  bool _landed = false; // the page has opened, so the controls can come
  Animation<double>? _opening;
  Timer? _arrive;
  final _glide = GlobalKey<GlideState>();
  PreviewMode _mode = PreviewMode.clean;

  List<Color> palette = [];

  WallAdjust _adjust = const WallAdjust();
  WallAdjust _before = const WallAdjust(); // to go back to with the cross
  double? _aspect; // of the full picture
  bool _editing = false;
  int _tool = 0; // position, blur, dim
  bool _touched = false; // the hint can go
  double _zoomStart = 1;

  @override
  void initState() {
    super.initState();
    Resume.opened(widget.wallpaper!);
    _loadPalette();
    if (widget.apply) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _setPressed();
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_opening != null) return;
    final opening = ModalRoute.of(context)?.animation;
    if (opening == null) {
      _landed = true;
    } else {
      _opening = opening..addListener(_follow);
      if (opening.isCompleted) _landed = true;
    }
  }

  // The controls come a moment after the picture has landed. When the page is
  // closed they glide out again, or do not come at all.
  void _follow() {
    final opening = _opening!;
    if (opening.status == AnimationStatus.reverse) {
      _arrive?.cancel();
      if (_landed) setState(() => _landed = false);
    } else if (!_landed && _arrive == null && opening.value >= 0.99) {
      _arrive = Timer(const Duration(milliseconds: 80), () {
        if (_opening?.status != AnimationStatus.reverse) {
          setState(() => _landed = true);
        }
      });
    }
  }

  @override
  void dispose() {
    _arrive?.cancel();
    _opening?.removeListener(_follow);
    Resume.left(widget.wallpaper!);
    super.dispose();
  }

  // Picks up to five distinct, common colours from a tiny copy of the image.
  void _loadPalette() {
    final stream = ResizeImage(
            CachedNetworkImageProvider(widget.wallpaper!.thumbnail,
                cacheManager: CustomCacheManager.instance),
            width: 48)
        .resolve(ImageConfiguration.empty);
    late final ImageStreamListener listener;
    listener = ImageStreamListener((info, _) async {
      stream.removeListener(listener);
      final data =
          await info.image.toByteData(format: ui.ImageByteFormat.rawRgba);
      info.dispose();
      if (data == null || !mounted) return;
      final buckets = <int, List<int>>{};
      for (var i = 0; i + 3 < data.lengthInBytes; i += 4) {
        final r = data.getUint8(i);
        final g = data.getUint8(i + 1);
        final b = data.getUint8(i + 2);
        final sum = buckets.putIfAbsent(
            (r >> 5) << 6 | (g >> 5) << 3 | (b >> 5), () => [0, 0, 0, 0]);
        sum[0] += r;
        sum[1] += g;
        sum[2] += b;
        sum[3]++;
      }
      final sorted = buckets.values.toList()
        ..sort((a, b) => b[3].compareTo(a[3]));
      final picked = <List<int>>[];
      for (final v in sorted) {
        final c = [v[0] ~/ v[3], v[1] ~/ v[3], v[2] ~/ v[3]];
        if (picked.every((o) =>
            (o[0] - c[0]).abs() + (o[1] - c[1]).abs() + (o[2] - c[2]).abs() >
            60)) {
          picked.add(c);
        }
        if (picked.length == 5) break;
      }
      setState(() => palette =
          picked.map((c) => Color.fromARGB(255, c[0], c[1], c[2])).toList());
    }, onError: (_, __) => stream.removeListener(listener));
    stream.addListener(listener);
  }

  @override
  Widget build(BuildContext context) {
    final ib = Provider.of<InternetBloc>(context, listen: false);
    if (ib.hasInternet == false) {
      return const AppBackground(child: NoInternetPage());
    }
    return PopScope(
      canPop: !_editing,
      // Back leaves editing first, without keeping the changes.
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _editing) _stopAdjusting(keep: false);
        // a changed picture would jump back to the small one of the card
        final route = didPop ? ModalRoute.of(context) : null;
        if (route is GrowRoute && _adjust.changed) route.plain = true;
      },
      child: _page(),
    );
  }

  Widget _page() {
    final flying = InFlight.of(context);
    return Scaffold(
      backgroundColor: flying ? Colors.transparent : Colors.black,
      key: scaffoldKey,
      // not while the picture itself is moved with the finger
      body: Glide(key: _glide, on: !_editing, child: Stack(
        fit: StackFit.expand,
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _editing || !_landed
                ? null
                : () => setState(() => _showControls = !_showControls),
            onVerticalDragEnd: _editing ? null : _swiped,
            onScaleStart: _editing && _tool == 0
                ? (_) => _zoomStart = _adjust.zoom
                : null,
            onScaleUpdate: _editing && _tool == 0 ? _moved : null,
            child: Opacity(
              opacity: flying ? 0 : 1,
              child: AdjustedPicture(
                  adjust: _adjust, aspect: _aspect, child: _wallpaper()),
            ),
          ),
          IgnorePointer(
            child: AnimatedOpacity(
              opacity: _editing && _tool == 0 ? 1 : 0,
              duration: const Duration(milliseconds: 220),
              child: const CustomPaint(
                  size: Size.infinite, painter: _ThirdsPainter()),
            ),
          ),
          ScreenPreview(flying ? PreviewMode.clean : _mode),
          Positioned(
            top: 40,
            left: 20,
            right: 20,
            child: _hideable(
              const Offset(0, -2.2),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _roundButton(
                      'Close',
                      const Icon(Icons.close, size: 24, color: Colors.white),
                      () => Navigator.pop(context)),
                  Row(children: [
                    _roundButton(
                        'Share',
                        _sharing
                            ? const Padding(
                                padding: EdgeInsets.all(13),
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: Colors.white))
                            : const Icon(Icons.share_outlined,
                                size: 21, color: Colors.white),
                        _share),
                    const SizedBox(width: 10),
                    _roundButton(
                        'Favourite',
                        _buildLoveIcons(context.read<SignInBloc>().uid),
                        () => _loveIconPressed()),
                  ]),
                ],
              ),
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: MediaQuery.of(context).padding.bottom + 16,
            child: _hideable(
                const Offset(0, 1.5),
                GestureDetector(onVerticalDragEnd: _swiped, child: _panel())),
          ),
          if (_editing) ..._editControls(),
        ],
      )),
    );
  }

  // Position, blur and dim need the full picture, so that comes first.
  Future<void> _startAdjusting() async {
    if (_aspect == null) {
      setState(() {
        _busy = true;
        altProgress = 'Loading full quality';
      });
      try {
        _aspect = await aspectOf(
            await fullWallpapers.getSingleFile(widget.wallpaper!.url));
      } catch (e) {
        if (kDebugMode) print('Could not load the full picture: $e');
      }
      if (!mounted) return;
      setState(() {
        _busy = false;
        altProgress = _aspect == null ? 'Could not load the full picture' : '';
      });
      if (_aspect == null) {
        Buzz.fail();
        return;
      }
    }
    Buzz.tick();
    setState(() {
      _before = _adjust;
      _touched = false;
      _tool = 0;
      _editing = true;
    });
  }

  void _stopAdjusting({required bool keep}) {
    Buzz.tap();
    setState(() {
      if (!keep) _adjust = _before;
      _editing = false;
    });
  }

  // one finger moves the picture, two also zoom
  void _moved(ScaleUpdateDetails d) {
    final old = _adjust;
    setState(() {
      _touched = true;
      _adjust = old.moved(MediaQuery.sizeOf(context), _aspect!,
          newZoom: _zoomStart * d.scale,
          finger: d.localFocalPoint,
          delta: d.focalPointDelta);
    });
    Dial.feel(_zoomPart(old), _zoomPart(_adjust));
  }

  static double _zoomPart(WallAdjust a) =>
      (a.zoom - 1) / (WallAdjust.maxZoom - 1);

  void _dialled(double value) {
    setState(() {
      switch (_tool) {
        case 0:
          final screen = MediaQuery.sizeOf(context);
          _adjust = _adjust.moved(screen, _aspect!,
              newZoom: 1 + value * (WallAdjust.maxZoom - 1),
              finger: screen.center(Offset.zero));
          break;
        case 1:
          _adjust = _adjust.copyWith(blur: value);
          break;
        case 2:
          _adjust = _adjust.copyWith(dim: value);
          break;
      }
    });
  }

  List<Widget> _editControls() {
    Widget slideIn(double from, Widget child) => TweenAnimationBuilder<double>(
          tween: Tween(begin: from, end: 0),
          duration: const Duration(milliseconds: 460),
          curve: Springs.over,
          builder: (_, y, child) =>
              FractionalTranslation(translation: Offset(0, y), child: child),
          child: child,
        );
    return [
      Positioned(
        top: 40,
        left: 20,
        right: 20,
        child: slideIn(
          -1.6,
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _roundButton(
                  'Leave without saving',
                  const Icon(Icons.close, size: 24, color: Colors.white),
                  () => _stopAdjusting(keep: false)),
              SizedBox(width: 132, child: _modeSwitch(small: true)),
            ],
          ),
        ),
      ),
      Positioned(
        left: 16,
        right: 16,
        bottom: MediaQuery.of(context).padding.bottom + 16,
        child: slideIn(
          1.2,
          Column(mainAxisSize: MainAxisSize.min, children: [
            IgnorePointer(
              child: AnimatedOpacity(
                opacity: _tool == 0 && !_touched ? 1 : 0,
                duration: const Duration(milliseconds: 250),
                child: _hint(),
              ),
            ),
            const SizedBox(height: 14),
            _editPanel(),
          ]),
        ),
      ),
    ];
  }

  Widget _hint() {
    return Glass(
      onPhoto: true,
      radius: BorderRadius.circular(19),
      child: const Padding(
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.open_with_rounded, size: 17, color: Colors.white),
          SizedBox(width: 8),
          Text('Drag to move, pinch to zoom',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600)),
        ]),
      ),
    );
  }

  static const _tools = [
    (Icons.open_with_rounded, 'Position'),
    (Icons.water_drop_outlined, 'Blur'),
    (Icons.dark_mode_outlined, 'Dim'),
  ];

  Widget _editPanel() {
    final (value, text) = switch (_tool) {
      0 => (_zoomPart(_adjust), '${_adjust.zoom.toStringAsFixed(1)}x'),
      1 => (_adjust.blur, '${(_adjust.blur * 100).round()}%'),
      _ => (_adjust.dim, '${(_adjust.dim * 100).round()}%'),
    };
    return _panelGlass(Column(mainAxisSize: MainAxisSize.min, children: [
      Row(children: [
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              style: TextButton.styleFrom(
                  foregroundColor: Colors.white,
                  disabledForegroundColor: Colors.white38),
              onPressed: _adjust.changed
                  ? () {
                      Buzz.tap();
                      setState(() => _adjust = const WallAdjust());
                    }
                  : null,
              child: const Text('Reset', style: TextStyle(fontSize: 13)),
            ),
          ),
        ),
        const Text('Adjust',
            style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600)),
        Expanded(
          child: Align(
            alignment: Alignment.centerRight,
            child: Bouncy(
              pressed: 0.92,
              child: Semantics(
                button: true,
                child: GestureDetector(
                  onTap: () => _stopAdjusting(keep: true),
                  child: Container(
                    height: 36,
                    padding: const EdgeInsets.fromLTRB(11, 0, 15, 0),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      border:
                          Border.all(color: Colors.white.withOpacity(0.38)),
                      gradient: const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x66FFFFFF), Color(0x33FFFFFF)]),
                    ),
                    child: const Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.check_rounded, size: 17, color: Colors.white),
                      SizedBox(width: 5),
                      Text('Done',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w600)),
                    ]),
                  ),
                ),
              ),
            ),
          ),
        ),
      ]),
      const SizedBox(height: 6),
      Dial(
          key: ValueKey(_tool),
          value: value.clamp(0.0, 1.0).toDouble(),
          text: text,
          label: _tool == 0 ? 'Zoom' : _tools[_tool].$2,
          onChanged: _dialled),
      const SizedBox(height: 8),
      _segments(_tools, _tool, (i) => setState(() => _tool = i)),
    ]));
  }

  // up opens "More like this", but not from a button: there the finger glides
  void _swiped(DragEndDetails d) {
    if (_glide.currentState?.fromButton ?? false) return;
    if ((d.primaryVelocity ?? 0) < -350) _openSimilar();
  }

  void _openSimilar() => showSimilar(context, widget.wallpaper!);

  // Slides the controls away so the whole wallpaper can be seen.
  Widget _hideable(Offset away, Widget child) {
    final here = _landed && _showControls && !_editing;
    return AnimatedSlide(
      offset: here ? Offset.zero : away,
      duration: Duration(milliseconds: here ? 560 : 220),
      // softly away and softly there
      curve: here ? const Cubic(0.3, 0, 0.1, 1) : Curves.easeInOutSine,
      child: child,
    );
  }

  Widget? _picture;
  int _pictureHeight = 0;

  // The thumbnail shows at once, then the full-quality file fades in over it.
  // Kept as it is while the dial or a finger moves it.
  Widget _wallpaper() {
    // Sharp on this screen, without decoding more than it can show.
    final height = (MediaQuery.sizeOf(context).height *
            MediaQuery.devicePixelRatioOf(context))
        .round();
    if (_picture == null || height != _pictureHeight) {
      _pictureHeight = height;
      _picture = RepaintBoundary(child: _load(height));
    }
    return _picture!;
  }

  Widget _load(int height) {
    return Stack(
      fit: StackFit.expand,
      children: [
        CachedNetworkImage(
          imageUrl: widget.wallpaper!.thumbnail,
          cacheManager: CustomCacheManager.instance,
          memCacheWidth: 540,
          fit: BoxFit.cover,
          // the same picture has just grown to here, so it is simply there
          fadeInDuration: Duration.zero,
          placeholder: (_, __) => const SizedBox.shrink(),
          errorWidget: (_, __, ___) =>
              const Center(child: Icon(Icons.error, color: Colors.white70)),
        ),
        CachedNetworkImage(
          imageUrl: widget.wallpaper!.url,
          cacheManager: fullWallpapers,
          memCacheHeight: height,
          fit: BoxFit.cover,
          filterQuality: FilterQuality.medium,
          fadeInDuration: const Duration(milliseconds: 450),
          progressIndicatorBuilder: (_, __, progress) =>
              _qualityPill(progress.progress),
          errorWidget: (_, __, ___) => const SizedBox.shrink(),
        ),
      ],
    );
  }

  Widget _qualityPill(double? progress) {
    return Align(
      alignment: Alignment.topCenter,
      child: Padding(
        padding: const EdgeInsets.only(top: 46),
        child: Glass(
          onPhoto: true,
          radius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              SizedBox(
                width: 12,
                height: 12,
                child: CircularProgressIndicator(
                    value: progress, strokeWidth: 2, color: Colors.white),
              ),
              const SizedBox(width: 8),
              const Text('Loading HD',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w600)),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _roundButton(String label, Widget icon, VoidCallback onTap) {
    return Semantics(
      button: true,
      label: label,
      child: Bouncy(pressed: 0.88, child: GestureDetector(
        onTap: onTap,
        child: Glass(
          onPhoto: true,
          radius: BorderRadius.circular(22),
          child: SizedBox(height: 44, width: 44, child: icon),
        ),
      )),
    );
  }

  // floating glass panel
  Widget _panelGlass(Widget child) {
    final radius = BorderRadius.circular(34);
    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        enabled: !StillGlass.of(context),
        filter: ui.ImageFilter.blur(sigmaX: 26, sigmaY: 26),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(color: Colors.white.withOpacity(0.22)),
            gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0x33101A1E), Color(0x80041015)]),
          ),
          child: child,
        ),
      ),
    );
  }

  Widget _panel() {
    return _panelGlass(Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _modeSwitch(),
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 10, 4, 10),
          child: Row(children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(widget.wallpaper!.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w600)),
                  Text(widget.wallpaper!.author,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: Colors.white70, fontSize: 12.5)),
                ],
              ),
            ),
            for (final color in palette) _colorDot(color),
          ]),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 300),
          curve: Curves.fastOutSlowIn,
          alignment: Alignment.topCenter,
          child: altProgress.isEmpty
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(altProgress,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: Colors.white, fontSize: 12.5)),
                ),
        ),
        Row(children: [
          Expanded(
            child: GlassButton(
                label: 'Set wallpaper',
                icon: Icons.format_paint,
                onTap: _busy ? null : _setPressed),
          ),
          const SizedBox(width: 10),
          GlassButton(
              label: _adjust.changed ? 'Adjust, changed' : 'Adjust',
              icon: Icons.tune_rounded,
              round: true,
              lit: _adjust.changed,
              onTap: _busy ? null : _startAdjusting),
          const SizedBox(width: 10),
          GlassButton(
              label: 'Download',
              icon: Icons.download_rounded,
              round: true,
              onTap: _busy ? null : handleDownload),
        ]),
        _similarRow(),
      ],
    ));
  }

  List<WALL.Wallpaper> _similar = [];
  (int, Map<String, Map<String, int>>)? _similarOf;

  Widget _similarRow() {
    final db = context.watch<DataBloc>();
    // only again when the lists have changed, not for every step of the dial
    final lists = (db.allWallpapers.length, db.colours);
    if (_similarOf != lists) {
      _similarOf = lists;
      _similar = similarTo(widget.wallpaper!, db.allWallpapers, db.colours,
              Likeness.best)
          .take(3)
          .toList();
    }
    final first = _similar;
    if (first.isEmpty) return const SizedBox.shrink();
    return Semantics(
      button: true,
      label: 'More like this',
      excludeSemantics: true,
      onTap: _openSimilar,
      child: Bouncy(
        pressed: 0.97,
        swipes: true, // this is where one swipes up
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _openSimilar,
          child: Container(
            height: 44,
            margin: const EdgeInsets.fromLTRB(2, 10, 2, 0),
            padding: const EdgeInsets.fromLTRB(10, 6, 10, 0),
            decoration: BoxDecoration(
                border: Border(
                    top: BorderSide(color: Colors.white.withOpacity(0.14)))),
            child: Row(children: [
              SizedBox(
                width: 22.0 + 13 * (first.length - 1),
                height: 30,
                child: Stack(children: [
                  for (var i = 0; i < first.length; i++)
                    Positioned(
                      left: 13.0 * i,
                      width: 22,
                      height: 30,
                      child: Container(
                        foregroundDecoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(7),
                          border: Border.all(
                              color: Colors.white.withOpacity(0.65),
                              width: 1.4),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(7),
                          child: CachedNetworkImage(
                              imageUrl: first[i].thumbnail,
                              cacheManager: CustomCacheManager.instance,
                              memCacheWidth: 90,
                              fit: BoxFit.cover,
                              errorWidget: (_, __, ___) =>
                                  const ColoredBox(color: Colors.white24)),
                        ),
                      ),
                    ),
                ]),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text('More like this',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w600)),
              ),
              const Icon(Icons.keyboard_arrow_up_rounded,
                  size: 21, color: Colors.white),
            ]),
          ),
        ),
      ),
    );
  }

  static const _modes = [
    (Icons.image_outlined, 'Clean'),
    (Icons.lock_outline, 'Lock'),
    (Icons.home_outlined, 'Home'),
  ];

  Widget _modeSwitch({bool small = false}) => _segments(_modes, _mode.index,
      (i) => setState(() => _mode = PreviewMode.values[i]),
      small: small, spoken: ' preview');

  /// Glass switch; the small one has icons only.
  Widget _segments(List<(IconData, String)> items, int selected,
      ValueChanged<int> onSelect,
      {bool small = false, String spoken = ''}) {
    final theme = Theme.of(context);
    return Theme(
      // Clear glass highlight, whatever the app's accent colour is.
      data: theme.copyWith(
          colorScheme: const ColorScheme.dark(primary: Colors.white)),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.25),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: Colors.white.withOpacity(0.16)),
        ),
        child: SlidingSegments(
          height: 36,
          count: items.length,
          selected: selected,
          onSelect: onSelect,
          labels: [for (final item in items) '${item.$2}$spoken'],
          itemBuilder: (context, i, amount) {
            final color = Color.lerp(Colors.white70, Colors.white, amount)!;
            return ExcludeSemantics(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(items[i].$1, size: small ? 17 : 16, color: color),
                  if (!small) ...[
                    const SizedBox(width: 6),
                    Text(items[i].$2,
                        style: TextStyle(
                            color: color,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600)),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  // tap a colour to copy its hex code
  Widget _colorDot(Color color) {
    final hex =
        '#${(color.value & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
    return Semantics(
      button: true,
      label: 'Copy colour $hex',
      child: Bouncy(pressed: 0.85, child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () async {
          Clipboard.setData(ClipboardData(text: hex));
          Buzz.tick();
          if (_busy) return; // keep the progress on screen
          final note = 'Copied $hex';
          setState(() => altProgress = note);
          await Future.delayed(const Duration(seconds: 2));
          if (altProgress == note) setState(() => altProgress = '');
        },
        child: SizedBox(
          width: 28,
          height: 40,
          child: Center(
            child: Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(
                    color: Colors.white.withOpacity(0.6), width: 1.5),
              ),
            ),
          ),
        ),
      )),
    );
  }

  Future<void> _setPressed() async {
    final ib = context.read<InternetBloc>();
    await ib.checkInternet();
    if (!mounted) return;
    if (ib.hasInternet == false) {
      Buzz.fail();
      setState(() => altProgress = 'Check your internet connection!');
    } else {
      openSetDialog();
    }
  }

  // The page may be gone by the time a download finishes.
  @override
  void setState(VoidCallback fn) {
    if (mounted) super.setState(fn);
  }

  /// Gets the full picture, puts the user's changes on it and then does [use].
  /// True when all of that worked.
  Future<bool> _withPicture(
      String doing, Future<String> Function() use) async {
    if (Platform.isIOS) {
      setState(() => altProgress = "iOS is not supported");
      return false;
    }
    setState(() {
      _busy = true;
      altProgress = doing;
    });
    final adjust = _adjust;
    final screen = MediaQuery.sizeOf(context);
    final ratio = MediaQuery.devicePixelRatioOf(context);
    try {
      final download =
          WallpaperSetter.imageDownloadProgress(widget.wallpaper!.url);
      await for (final done in download) {
        setState(() => altProgress = '$doing: $done');
      }
    } catch (error) {
      // the setter reports it below
      if (kDebugMode) print("Wallpaper download failed: $error");
    }
    final ready = !adjust.changed ||
        await WallpaperSetter.change(adjust, screen, ratio);
    final result = ready ? await use() : 'Could not adjust this wallpaper';
    final worked = result == WallpaperSetter.done;
    if (!mounted) return false;
    setState(() {
      _busy = false;
      altProgress = worked ? '' : result;
    });
    if (!worked) Buzz.fail();
    return worked;
  }

  // for the home screen, the lock screen or both
  Future<void> _applyWallpaper({bool home = false, bool lock = false}) async {
    final place = home && lock
        ? 'home and lock screen'
        : home
            ? 'home screen'
            : 'lock screen';
    final applied = await _withPicture(
        'Setting your $place',
        home && lock
            ? WallpaperSetter.bothScreen
            : home
                ? WallpaperSetter.homeScreen
                : WallpaperSetter.lockScreen);
    if (!applied || !mounted) return;
    Buzz.success();
    showDoneDialog(context,
        image: widget.wallpaper!.thumbnail,
        title: 'Wallpaper applied',
        message: 'On your $place',
        home: home,
        lock: lock);
  }

  // the dialog for setting the wallpaper
  Future<void> openSetDialog() async {
    final window = await WallpaperSetter.window();
    if (!mounted) return;
    final phone = GlassAction("Use phone's own screen",
        () => _withPicture('Opening', WallpaperSetter.openWindow),
        detail: window.keepsClock
            ? 'Keeps your clock and widgets'
            : 'Crop and preview it first',
        icon: Icons.app_settings_alt_outlined,
        primary: window.keepsClock);
    showGlassDialog(context, title: 'Set wallpaper', actions: [
      // first where setting it directly would reset the lock screen
      if (window.available && window.keepsClock) phone,
      GlassAction('Lock screen', () => _applyWallpaper(lock: true),
          icon: Icons.lock_outline),
      GlassAction('Home screen', () => _applyWallpaper(home: true),
          icon: Icons.home_outlined),
      GlassAction('Both screens', () => _applyWallpaper(home: true, lock: true),
          icon: Icons.smartphone,
          primary: !(window.available && window.keepsClock)),
      if (window.available && !window.keepsClock) phone,
      GlassAction('Cancel', () {}),
    ]);
  }

  Stream<DocumentSnapshot>? _account;
  String? _accountOf;

  // One connection for the whole page, instead of a new one at every redraw.
  Stream<DocumentSnapshot> _accountFor(String uid) {
    if (_account == null || _accountOf != uid) {
      _accountOf = uid;
      _account =
          FirebaseFirestore.instance.collection('users').doc(uid).snapshots();
    }
    return _account!;
  }

  // building the love icons
  Widget _buildLoveIcons(userId) {
    final sb = context.watch<SignInBloc>();
    if (!sb.guestUser && userId != null) {
      return StreamBuilder<DocumentSnapshot>(
          stream: _accountFor(userId),
          builder: (context, AsyncSnapshot<DocumentSnapshot> snap) {
            if (!snap.hasData) {
              return Icon(Icons.favorite, color: Colors.white70);
            }

            if (!snap.data!.exists) {
              return Icon(Icons.favorite, color: Colors.white70);
            }

            final data = snap.data!.data() as Map<String, dynamic>?;
            final lovedItems = data?['loved_items'] as List? ?? [];
            if (lovedItems
                .any((item) => item['url'] == widget.wallpaper!.url)) {
              return const Icon(Icons.favorite, color: Colors.redAccent);
            } else {
              return Icon(Icons.favorite, color: Colors.white70);
            }
          });
    }
    final loved =
        context.watch<UserBloc>().localUrls.contains(widget.wallpaper!.url);
    return Icon(Icons.favorite,
        color: loved ? Colors.redAccent : Colors.white70);
  }

  Future<void> _share() async {
    if (_sharing) return;
    Buzz.tap();
    setState(() => _sharing = true);
    try {
      await ShareCard.share(widget.wallpaper!);
    } catch (e) {
      if (kDebugMode) print('Could not share: $e');
      Buzz.fail();
      setState(() => altProgress = 'Could not share this wallpaper');
    } finally {
      setState(() => _sharing = false);
    }
  }

  // pressing the loved icon
  Future<void> _loveIconPressed() async {
    Buzz.tap();
    final sb = context.read<SignInBloc>();
    final favourites = context.read<UserBloc>();
    if (sb.guestUser || sb.uid == null) {
      await favourites.toggleLocal(widget.wallpaper!);
      return;
    }
    try {
      await favourites.toggleAccount(widget.wallpaper!, sb.uid!);
    } catch (e) {
      Buzz.fail();
      setState(() => altProgress = 'Could not update your saved items');
    }
  }

  // download to the gallery
  handleDownload() async {
    final ib = context.read<InternetBloc>();
    await ib.checkInternet();
    if (!ib.hasInternet) {
      Buzz.fail();
      setState(() => altProgress = "Check your Internet Connection!");
      return;
    }
    setState(() {
      _busy = true;
      altProgress = "Saving to your gallery";
    });
    var note = "Download failed";
    try {
      // Only Android 9 and older show a permission prompt here.
      if (!await Gal.hasAccess() && !await Gal.requestAccess()) {
        note = "Permission denied";
        return;
      }
      // Reuses the full-quality file the page has already loaded.
      final file =
          await fullWallpapers.getSingleFile(widget.wallpaper!.url);
      await Gal.putImageBytes(await file.readAsBytes(),
          name:
              "${Config().appName}-${widget.wallpaper!.collections}-${widget.wallpaper!.author}-${widget.wallpaper!.name}");
      note = '';
      if (!mounted) return;
      Buzz.success();
      showDoneDialog(context,
          image: widget.wallpaper!.thumbnail,
          title: 'Saved to gallery',
          message: '${widget.wallpaper!.name} is in your photos');
    } catch (e) {
      if (kDebugMode) print("Download failed: $e");
    } finally {
      if (note.isNotEmpty) Buzz.fail();
      setState(() {
        _busy = false;
        altProgress = note;
      });
    }
  }
}

/// Thin lines that split the screen in three both ways.
class _ThirdsPainter extends CustomPainter {
  const _ThirdsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.28)
      ..strokeWidth = 0.8;
    for (final part in [1 / 3, 2 / 3]) {
      canvas.drawLine(Offset(size.width * part, 0),
          Offset(size.width * part, size.height), paint);
      canvas.drawLine(Offset(0, size.height * part),
          Offset(size.width, size.height * part), paint);
    }
  }

  @override
  bool shouldRepaint(_ThirdsPainter old) => false;
}
