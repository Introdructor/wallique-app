import 'dart:io';
import 'dart:ui' as ui;
import 'package:gal/gal.dart';
import 'package:walpixapp/utils/wallpaper_setter.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:walpixapp/widgets/glass.dart';
import 'package:flutter/services.dart';

import 'package:provider/provider.dart';

import 'package:walpixapp/bloc/ads_bloc.dart';
import 'package:walpixapp/bloc/data_bloc.dart';
import 'package:walpixapp/bloc/internet_bloc.dart';
import 'package:walpixapp/bloc/sign_in_bloc.dart';
import 'package:walpixapp/bloc/user_bloc.dart';
import 'package:walpixapp/models/config_file.dart';
import 'package:walpixapp/models/wallpaper_model.dart' as WALL;
import 'package:walpixapp/pages/no_internet_page.dart';
import 'package:walpixapp/utils/dialog.dart';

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
  String altProgress = "Set as Wallpaper or Download";
  bool downloading = false;
  late Stream<String> progressString;

  bool expanded = true;
  List<Color> palette = [];

  @override
  void initState() {
    super.initState();
    _loadPalette();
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
    double h = MediaQuery.of(context).size.height;
    double w = MediaQuery.of(context).size.width;
    final DataBloc db = Provider.of<DataBloc>(context, listen: false);
    final InternetBloc ib = Provider.of<InternetBloc>(context, listen: false);
    return ib.hasInternet == false
        ? const NoInternetPage()
        : Scaffold(
            backgroundColor: const Color(0xFF1E1E1E),
            key: scaffoldKey,
            body: Stack(
              children: [
                panelBodyUI(h, w),
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: MediaQuery.of(context).padding.bottom + 16,
                  child: panelUI(db),
                ),
              ],
            ),
          );
  }

  // background ui
  Widget panelBodyUI(height, width) {

    final SignInBloc sb = Provider.of<SignInBloc>(context, listen: false);
    return Stack(
      children: <Widget>[
        Container(
          height: height,
          width: width,
          color: Colors.grey[200],
          child: Hero(
            tag: widget.wallpaper!.name,
            child: CachedNetworkImage(
              imageUrl: widget.wallpaper!.thumbnail,
              imageBuilder: (context, imageProvider) {
                return Container(
                  decoration: BoxDecoration(
                      image: DecorationImage(
                          image: imageProvider, fit: BoxFit.cover)),
                );
              },
              placeholder: (context, url) => const Icon(Icons.image),
              errorWidget: (context, url, error) =>
                  const Center(child: Icon(Icons.error)),
            ),
          ),
        ),
        Positioned(
          top: 40,
          right: 20,
          child: GestureDetector(
            child: Container(
                height: 40,
                width: 40,
                decoration: const BoxDecoration(
                    color: Colors.white, shape: BoxShape.circle),
                child: _buildLoveIcons(sb.uid)),
            onTap: () {
              _loveIconPressed();
            },
          ),
        ),
        Positioned(
          top: 40,
          left: 20,
          child: GestureDetector(
            child: Container(
              height: 40,
              width: 40,
              decoration: const BoxDecoration(
                  color: Colors.white, shape: BoxShape.circle),
              child: const Icon(
                Icons.close,
                size: 25,
                color: Color(0xFF1E1E1E),
              ),
            ),
            onTap: () {
              Navigator.pop(context);
            },
          ),
        )
      ],
    );
  }

  // floating glass card
  Widget panelUI(db) {
    final radius = BorderRadius.circular(28);
    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 22, sigmaY: 22),
        child: GestureDetector(
          onTap: () => setState(() => expanded = !expanded),
          child: Container(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 16),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.28),
              borderRadius: radius,
              border: Border.all(color: Colors.white.withOpacity(0.25)),
            ),
            child: AnimatedSize(
              duration: const Duration(milliseconds: 220),
              alignment: Alignment.topCenter,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(
                      expanded
                          ? Icons.keyboard_arrow_down
                          : Icons.keyboard_arrow_up,
                      color: Colors.white70),
                  Text(widget.wallpaper!.name,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w600)),
                  Text(widget.wallpaper!.author,
                      style:
                          const TextStyle(color: Colors.white70, fontSize: 13)),
                  if (expanded) ...[
                    const SizedBox(height: 14),
                    Row(children: [
                      _actionButton(Icons.format_paint, 'Set Wallpaper',
                          () async {
                        final ib = context.read<InternetBloc>();
                        await ib.checkInternet();
                        if (ib.hasInternet == false) {
                          setState(() => altProgress =
                              'Check your internet connection!');
                        } else {
                          openSetDialog();
                        }
                      }),
                      const SizedBox(width: 10),
                      _actionButton(Icons.download, 'Download', handleDownload),
                    ]),
                    const SizedBox(height: 14),
                    _paletteRow(),
                    const SizedBox(height: 10),
                    Text(altProgress,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 12)),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _actionButton(IconData icon, String label, VoidCallback onTap) {
    return Expanded(
      child: Material(
        color: Colors.white.withOpacity(0.18),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, color: Colors.white, size: 20),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(label,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w600)),
                  ),
                ]),
          ),
        ),
      ),
    );
  }

  // tap a colour to copy its hex code
  Widget _paletteRow() {
    return SizedBox(
      height: 30,
      child: Row(
        children: [
          for (final color in palette)
            Expanded(
              child: GestureDetector(
                onTap: () {
                  final hex =
                      '#${(color.value & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
                  Clipboard.setData(ClipboardData(text: hex));
                  setState(() => altProgress = 'Copied $hex');
                },
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.white54),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // setting wallpaper for
  //home lock and both screens
  _setAsLockScreenWallpaper() {
    Platform.isIOS
        ? setState(() {
            altProgress = "iOS is not supported";
          })
        : progressString =
            WallpaperSetter.imageDownloadProgress(widget.wallpaper!.url);
    // progress string
    progressString.listen((event) {
      setState(() {
        downloading = true;
        altProgress = "Setting Your Lock Screen\nProgress: $event";
      });
    }, onDone: () async {
      altProgress = await WallpaperSetter.lockScreen();
      if (altProgress == 'Wallpaper set') openCompleteDialog(altProgress);
      setState(() {
        downloading = false;
        altProgress = altProgress;
      });
    }, onError: (error) {
      setState(() {
        downloading = false;
      });
      if (kDebugMode) {
        print("ERROR OCCURED");
      }
    });
  }

  _setAsHomeScreenWallpaper() {
    Platform.isIOS
        ? setState(() {
            altProgress = "iOS is not supported";
          })
        : progressString =
            WallpaperSetter.imageDownloadProgress(widget.wallpaper!.url);
    // progress string
    progressString.listen((event) {
      setState(() {
        downloading = true;
        altProgress = "Setting Your Home Screen\nProgress: $event";
      });
    }, onDone: () async {
      altProgress = await WallpaperSetter.homeScreen();
      if (altProgress == 'Wallpaper set') openCompleteDialog(altProgress);
      setState(() {
        downloading = false;
        altProgress = altProgress;
      });
    }, onError: (error) {
      setState(() {
        downloading = false;
      });
      if (kDebugMode) {
        print("ERROR OCCURED");
      }
    });
  }

  _setAsBothWallpaper() {
    Platform.isIOS
        ? setState(() {
            altProgress = "iOS is not supported";
          })
        : progressString =
            WallpaperSetter.imageDownloadProgress(widget.wallpaper!.url);
    // progress string
    progressString.listen((event) {
      setState(() {
        downloading = true;
        altProgress = "Setting Your Both Home & Lock Screen\nProgress: $event";
      });
    }, onDone: () async {
      altProgress = await WallpaperSetter.bothScreen();
      if (altProgress == 'Wallpaper set') openCompleteDialog(altProgress);

      setState(() {
        downloading = false;
        altProgress = altProgress;
      });
    }, onError: (error) {
      setState(() {
        downloading = false;
      });
      if (kDebugMode) {
        print("ERROR OCCURED");
      }
    });
  }

  // open the dialog when task is completed
  openCompleteDialog(altProgre) async {
    return showDialog(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
              title: const Text("Booyah!!"),
              content: Text("$altProgre"),
              actions: [
                TextButton(
                    child: const Text("OK"),
                    onPressed: () {
                      context.read<AdsBloc>().showInterstitialAdAdmob();
                      Navigator.pop(dialogContext);
                    }),
              ],
            ));
  }

  // the dialog for setting the wallpaper
  void openSetDialog() async {
    showDialog(
        context: context,
        builder: (BuildContext context) {
          return SimpleDialog(
            shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.all(Radius.circular(20))),
            title: const Text("SET AS"),
            contentPadding:
                const EdgeInsets.only(left: 30, top: 40, bottom: 20, right: 40),
            children: <Widget>[
              ListTile(
                contentPadding: const EdgeInsets.all(0),
                leading: circularButton(Icons.format_paint, Colors.redAccent),
                title: const Text("Set As Lock Screen"),
                onTap: () async {
                  await _setAsLockScreenWallpaper();
                  Navigator.pop(context);
                },
              ),
              const SizedBox(height: 5),
              ListTile(
                contentPadding: const EdgeInsets.all(0),
                leading: circularButton(Icons.donut_large, Colors.blueAccent),
                title: const Text("Set As Home Screen"),
                onTap: () async {
                  await _setAsHomeScreenWallpaper();
                  Navigator.pop(context);
                },
              ),
              const SizedBox(height: 5),
              ListTile(
                contentPadding: const EdgeInsets.all(0),
                leading: circularButton(Icons.compare, Colors.orange),
                title: const Text("Set As Both"),
                onTap: () async {
                  await _setAsBothWallpaper();
                  Navigator.pop(context);
                },
              ),
              const SizedBox(height: 40),
              Center(
                  child: TextButton(
                child: const Text(
                  "Cancel",
                ),
                onPressed: () {
                  Navigator.pop(context);
                },
              ))
            ],
          );
        });
  }

  // building the love logic
  Widget _buildLoveLogic(loves) {
    return Text(
      loves.toString(),
      style: const TextStyle(color: Colors.black54, fontSize: 16),
    );
  }

  // the circular button
  Widget circularButton(icon, color) {
    return Container(
        height: 45,
        width: 45,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          color: Colors.white,
        ));
  }

  // building the love icons
  Widget _buildLoveIcons(userId) {
    final sb = context.watch<SignInBloc>();
    if (sb.guestUser == false) {
      return StreamBuilder(
          stream: FirebaseFirestore.instance
              .collection('users')
              .doc(userId)
              .snapshots(),
          builder: (context, AsyncSnapshot<DocumentSnapshot> snap) {
            if (!snap.hasData) {
              return Icon(Icons.favorite, color: Colors.grey[500]);
            }

            if (!snap.data!.exists) {
              return Icon(Icons.favorite, color: Colors.grey[500]);
            }

            List<dynamic> lovedItems = snap.data!['loved_items'];
            // if (lovedItems.contains(widget.wallpaper!.url)) {
            if (lovedItems
                .any((item) => item['url'] == widget.wallpaper!.url)) {
              return const Icon(Icons.favorite, color: Colors.redAccent);
            } else {
              return Icon(Icons.favorite, color: Colors.grey[500]);
            }
          });
    } else {
      return Icon(Icons.favorite, color: Colors.grey[500]);
    }
  }

  // pressing the loved icon
  _loveIconPressed() async {
    final sb = context.read<SignInBloc>();
    if (sb.guestUser == false) {
      final db = context.read<DataBloc>();
      context
          .read<UserBloc>()
          .handleLoveIconBeingClicked(context, widget.wallpaper!, sb.uid!, db);
    } else {
      await showGuestUserInfo(context);
    }
  }

  // download to the gallery
  handleDownload() async {
    final ib = context.read<InternetBloc>();
    await ib.checkInternet();
    if (!ib.hasInternet) {
      setState(() => altProgress = "Check your Internet Connection!");
      return;
    }
    try {
      // Only Android 9 and older show a permission prompt here.
      if (!await Gal.hasAccess() && !await Gal.requestAccess()) {
        if (mounted) setState(() => altProgress = "Permission Denied");
        return;
      }
      final response = await Dio().get<List<int>>(widget.wallpaper!.url,
          options: Options(responseType: ResponseType.bytes));
      await Gal.putImageBytes(Uint8List.fromList(response.data!),
          name:
              "${Config().appName}-${widget.wallpaper!.collections}-${widget.wallpaper!.author}-${widget.wallpaper!.name}");
      if (!mounted) return;
      setState(() => altProgress = "Download Complete\nCheck Your Gallery!!");
      openCompleteDialog("Wallpaper Saved To Gallery");
    } catch (e) {
      if (mounted) setState(() => altProgress = "Download Failed");
    }
  }
}
