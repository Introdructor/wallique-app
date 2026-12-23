import 'package:wallique/utils/haptics.dart';
import 'package:wallique/widgets/done_dialog.dart';
import 'package:wallique/widgets/glass_dialog.dart';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:gal/gal.dart';
import 'package:wallique/utils/motion.dart';
import 'package:wallique/utils/wallpaper_setter.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:wallique/widgets/glass.dart';
import 'package:wallique/widgets/glass_button.dart';
import 'package:wallique/widgets/screen_preview.dart';
import 'package:wallique/widgets/sliding_segments.dart';
import 'package:flutter/services.dart';

import 'package:provider/provider.dart';

import 'package:wallique/bloc/data_bloc.dart';
import 'package:wallique/bloc/internet_bloc.dart';
import 'package:wallique/bloc/sign_in_bloc.dart';
import 'package:wallique/bloc/user_bloc.dart';
import 'package:wallique/models/config_file.dart';
import 'package:wallique/models/wallpaper_model.dart' as WALL;
import 'package:wallique/pages/no_internet_page.dart';
import 'package:wallique/utils/cached_network_image.dart';
import 'package:wallique/utils/resume.dart';
import 'package:wallique/utils/similar.dart';
import 'package:wallique/widgets/similar_sheet.dart';

class DetailsPage extends StatefulWidget {
  final WALL.Wallpaper? wallpaper;

  const DetailsPage({Key? key, this.wallpaper}) : super(key: key);

  @override
  _DetailsPageState createState() => _DetailsPageState();
}

class _DetailsPageState extends State<DetailsPage> {
  // initialization
  final FirebaseFirestore firebaseFirestore = FirebaseFirestore.instance;
  final scaffoldKey = GlobalKey<ScaffoldState>();
  String altProgress = ''; // short status line, hidden when empty
  bool _busy = false; // a wallpaper is being applied or saved
  bool _showControls = true;
  PreviewMode _mode = PreviewMode.clean;

  List<Color> palette = [];

  @override
  void initState() {
    super.initState();
    Resume.opened(widget.wallpaper!);
    _loadPalette();
  }

  @override
  void dispose() {
    Resume.left(widget.wallpaper!);
    super.dispose();
  }

  // Picks up to five distinct, common colours from a tiny copy of the image.
  void _loadPalette() {
    final stream = ResizeImage(
            CachedNetworkImageProvider(widget.wallpaper!.thumbnail),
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
    if (ib.hasInternet == false) return const NoInternetPage();
    return Scaffold(
      backgroundColor: Colors.black,
      key: scaffoldKey,
      body: Stack(
        fit: StackFit.expand,
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => _showControls = !_showControls),
            onVerticalDragEnd: _swiped,
            child: _wallpaper(),
          ),
          ScreenPreview(_mode),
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
                  _roundButton(
                      'Favourite',
                      _buildLoveIcons(context.read<SignInBloc>().uid),
                      () => _loveIconPressed()),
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
        ],
      ),
    );
  }

  // up opens "More like this"
  void _swiped(DragEndDetails d) {
    if ((d.primaryVelocity ?? 0) < -350) _openSimilar();
  }

  void _openSimilar() => showSimilar(context, widget.wallpaper!);

  // Slides the controls away so the whole wallpaper can be seen.
  Widget _hideable(Offset away, Widget child) => AnimatedSlide(
        offset: _showControls ? Offset.zero : away,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
        child: child,
      );

  // The thumbnail shows at once, then the full-quality file fades in over it.
  Widget _wallpaper() {
    final media = MediaQuery.of(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        Hero(
          tag: widget.wallpaper!.name,
          child: CachedNetworkImage(
            imageUrl: widget.wallpaper!.thumbnail,
            memCacheWidth: 540,
            fit: BoxFit.cover,
            placeholder: (_, __) => const SizedBox.shrink(),
            errorWidget: (_, __, ___) =>
                const Center(child: Icon(Icons.error, color: Colors.white70)),
          ),
        ),
        CachedNetworkImage(
          imageUrl: widget.wallpaper!.url,
          cacheManager: fullWallpapers,
          // Sharp on this screen, without decoding more than it can show.
          memCacheHeight: (media.size.height * media.devicePixelRatio).round(),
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
  Widget _panel() {
    final radius = BorderRadius.circular(34);
    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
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
          child: Column(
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
                duration: const Duration(milliseconds: 200),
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
                    label: 'Download',
                    icon: Icons.download_rounded,
                    round: true,
                    onTap: _busy ? null : handleDownload),
              ]),
              _similarRow(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _similarRow() {
    final db = context.watch<DataBloc>();
    final first = similarTo(widget.wallpaper!, db.allWallpapers, db.colours,
            Likeness.best)
        .take(3)
        .toList();
    if (first.isEmpty) return const SizedBox.shrink();
    return Semantics(
      button: true,
      label: 'More like this',
      excludeSemantics: true,
      onTap: _openSimilar,
      child: Bouncy(
        pressed: 0.97,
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

  Widget _modeSwitch() {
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
          count: _modes.length,
          selected: _mode.index,
          onSelect: (i) => setState(() => _mode = PreviewMode.values[i]),
          labels: [for (final m in _modes) '${m.$2} preview'],
          itemBuilder: (context, i, amount) {
            final color = Color.lerp(Colors.white70, Colors.white, amount)!;
            return ExcludeSemantics(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(_modes[i].$1, size: 16, color: color),
                  const SizedBox(width: 6),
                  Text(_modes[i].$2,
                      style: TextStyle(
                          color: color,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600)),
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
      child: GestureDetector(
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
      ),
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

  // setting wallpaper for
  //home lock and both screens
  // The page may be gone by the time a download finishes.
  @override
  void setState(VoidCallback fn) {
    if (mounted) super.setState(fn);
  }

  void _applyWallpaper({bool home = false, bool lock = false}) {
    if (Platform.isIOS) {
      setState(() => altProgress = "iOS is not supported");
      return;
    }
    final place = home && lock
        ? 'home and lock screen'
        : home
            ? 'home screen'
            : 'lock screen';
    setState(() {
      _busy = true;
      altProgress = 'Setting your $place';
    });
    WallpaperSetter.imageDownloadProgress(widget.wallpaper!.url).listen(
        (event) => setState(
            () => altProgress = 'Setting your $place: $event'),
        // A failed download also ends here; the setter then reports it.
        onDone: () async {
      final result = await (home && lock
          ? WallpaperSetter.bothScreen()
          : home
              ? WallpaperSetter.homeScreen()
              : WallpaperSetter.lockScreen());
      if (!mounted) return;
      final applied = result == 'Wallpaper set';
      setState(() {
        _busy = false;
        altProgress = applied ? '' : result;
      });
      if (applied) {
        Buzz.success();
        showDoneDialog(context,
            image: widget.wallpaper!.thumbnail,
            title: 'Wallpaper applied',
            message: 'On your $place',
            home: home,
            lock: lock);
      } else {
        Buzz.fail();
      }
    }, onError: (error) {
      if (kDebugMode) print("Wallpaper download failed: $error");
    });
  }

  // the dialog for setting the wallpaper
  void openSetDialog() {
    showGlassDialog(context, title: 'Set wallpaper', actions: [
      GlassAction('Lock screen', () => _applyWallpaper(lock: true),
          icon: Icons.lock_outline),
      GlassAction('Home screen', () => _applyWallpaper(home: true),
          icon: Icons.home_outlined),
      GlassAction('Both screens', () => _applyWallpaper(home: true, lock: true),
          icon: Icons.smartphone, primary: true),
      GlassAction('Cancel', () {}),
    ]);
  }

  // building the love icons
  Widget _buildLoveIcons(userId) {
    final sb = context.watch<SignInBloc>();
    if (!sb.guestUser && userId != null) {
      return StreamBuilder(
          stream: FirebaseFirestore.instance
              .collection('users')
              .doc(userId)
              .snapshots(),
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
