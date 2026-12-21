import 'dart:io';
import 'dart:typed_data';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cool_alert/cool_alert.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_gallery_saver/image_gallery_saver.dart';
import 'package:permission_handler/permission_handler.dart';

import 'package:provider/provider.dart';

import 'package:sliding_up_panel/sliding_up_panel.dart';
import 'package:walpixapp/bloc/ads_bloc.dart';
import 'package:walpixapp/bloc/data_bloc.dart';
import 'package:wallpaper/wallpaper.dart';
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
  PanelController pannelController = PanelController();
  late Stream<String> progressString;

  // icons
  Icon dropIcon = const Icon(Icons.arrow_upward, color: Colors.white);
  Icon upIcon = const Icon(Icons.arrow_upward, color: Colors.white);
  Icon downIcon = const Icon(Icons.arrow_downward, color: Colors.white);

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
            body: SlidingUpPanel(
                controller: pannelController,
                color: Colors.white.withOpacity(0.9),
                minHeight: 120,
                maxHeight: 450,
                backdropEnabled: false,
                borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(20),
                    topRight: Radius.circular(20)),
                body: panelBodyUI(h, w),
                panel: panelUI(db),
                onPanelClosed: () {
                  setState(() {
                    dropIcon = upIcon;
                  });
                },
                onPanelOpened: () {
                  setState(() {
                    dropIcon = downIcon;
                  });
                }),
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

  // floating ui
  Widget panelUI(db) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        GestureDetector(
          child: Container(
            padding: const EdgeInsets.only(top: 10),
            width: double.infinity,
            child: CircleAvatar(
              backgroundColor: Colors.black,
              child: dropIcon,
            ),
          ),
          onTap: () {
            pannelController.isPanelClosed
                ? pannelController.open()
                : pannelController.close();
          },
        ),
        const SizedBox(height: 5),
        Padding(
          padding: const EdgeInsets.only(left: 20),
          child: Row(children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  widget.wallpaper!.author,
                  style: TextStyle(color: Colors.grey[600], fontSize: 14),
                ),
                Text(widget.wallpaper!.name,
                    style: const TextStyle(
                        color: Colors.black,
                        fontSize: 18,
                        fontWeight: FontWeight.w600)),
              ],
            ),
            const Spacer(),
            // Row(
            //   children: <Widget>[
            //     const Icon(
            //       Icons.favorite,
            //       color: Colors.redAccent,
            //       size: 22,
            //     ),
            //     const SizedBox(
            //       width: 5,
            //     ),
            //     StreamBuilder(
            //       stream: firebaseFirestore
            //           .collection('contents')
            //           .doc(widget.author)
            //           .snapshots(),
            //       builder: (context, AsyncSnapshot snap) {
            //         if (!snap.hasData) return _buildLoveLogic(0);
            //         return _buildLoveLogic(snap.data['loves']);
            //       },
            //     ),
            //     const SizedBox(
            //       width: 20,
            //     ),
            //   ],
            // )
          ]),
        ),
        const SizedBox(
          height: 30,
        ),
        Padding(
            padding: const EdgeInsets.only(left: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.start,
              children: <Widget>[
                Column(
                  children: [
                    GestureDetector(
                      child: Container(
                        height: 50,
                        width: 50,
                        decoration: BoxDecoration(
                            color: Colors.redAccent,
                            shape: BoxShape.circle,
                            boxShadow: <BoxShadow>[
                              BoxShadow(
                                  color: Colors.grey[400]!,
                                  blurRadius: 10,
                                  offset: const Offset(2, 2)),
                            ]),
                        child: const Icon(
                          Icons.format_paint,
                          color: Colors.white,
                        ),
                      ),
                      onTap: () async {
                        final ib = context.read<InternetBloc>();
                        await ib.checkInternet();
                        if (ib.hasInternet == false) {
                          setState(() {
                            altProgress = "Check your internet connection!";
                          });
                        } else {
                          openSetDialog();
                        }
                      },
                    ),
                    const SizedBox(height: 10),
                    Text("Set Wallpaper",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey[800],
                            fontWeight: FontWeight.w600)),
                  ],
                ),
                const SizedBox(width: 20),
                Column(
                  children: <Widget>[
                    GestureDetector(
                      child: Container(
                        height: 50,
                        width: 50,
                        decoration: BoxDecoration(
                            color: Colors.pinkAccent,
                            shape: BoxShape.circle,
                            boxShadow: <BoxShadow>[
                              BoxShadow(
                                  color: Colors.grey[400]!,
                                  blurRadius: 10,
                                  offset: const Offset(2, 2)),
                            ]),
                        child: const Icon(
                          Icons.download,
                          color: Colors.white,
                        ),
                      ),
                      onTap: () {
                        handleStoragePermission();
                      },
                    ),
                    const SizedBox(height: 10),
                    Text("Download",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey[800],
                            fontWeight: FontWeight.w600)),
                    const SizedBox(width: 20),
                  ],
                )
              ],
            )),
        const Spacer(),
        Padding(
          padding: const EdgeInsets.only(left: 20, right: 10),
          child: Row(children: <Widget>[
            Container(
              width: 5,
              height: 30,
              color: Colors.blueAccent,
            ),
            const SizedBox(width: 10),
            Expanded(
                child: Text(altProgress,
                    style: const TextStyle(
                        fontSize: 15,
                        color: Colors.black87,
                        fontWeight: FontWeight.w600)))
          ]),
        ),
        const SizedBox(height: 40),
      ],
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
            Wallpaper.imageDownloadProgress(widget.wallpaper!.url);
    // progress string
    progressString.listen((event) {
      setState(() {
        downloading = true;
        altProgress = "Setting Your Lock Screen\nProgress: $event";
      });
    }, onDone: () async {
      openCompleteDialog("Lock Screen Set Successfully");
      altProgress = await Wallpaper.lockScreen(
        width: MediaQuery.of(context).size.width,
        height: MediaQuery.of(context).size.height,
      );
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
            Wallpaper.imageDownloadProgress(widget.wallpaper!.url);
    // progress string
    progressString.listen((event) {
      setState(() {
        downloading = true;
        altProgress = "Setting Your Home Screen\nProgress: $event";
      });
    }, onDone: () async {
      altProgress = await Wallpaper.homeScreen(
        width: MediaQuery.of(context).size.width,
        height: MediaQuery.of(context).size.height * 0.80,
      );
      setState(() {
        downloading = false;
        altProgress = altProgress;
      });

      openCompleteDialog("Home Screen Set Successfully");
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
            Wallpaper.imageDownloadProgress(widget.wallpaper!.url);
    // progress string
    progressString.listen((event) {
      setState(() {
        downloading = true;
        altProgress = "Setting Your Both Home & Lock Screen\nProgress: $event";
      });
    }, onDone: () async {
      altProgress = await Wallpaper.bothScreen(
        width: MediaQuery.of(context).size.width,
        height: MediaQuery.of(context).size.height * 0.80,
      );

      setState(() {
        downloading = false;
        altProgress = altProgress;
      });
      openCompleteDialog("Home & Lock Screen Set Successfully");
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
    return CoolAlert.show(
        context: context,
        type: CoolAlertType.success,
        text: altProgre,
        confirmBtnColor: const Color(0xff0ac372),
        confirmBtnText: "OK",
        title: "Booyah!!",
        barrierDismissible: false,
        borderRadius: 20,
        animType: CoolAlertAnimType.slideInUp,
        backgroundColor: Colors.white,
        onConfirmBtnTap: () {
          context.read<AdsBloc>().showInterstitialAdAdmob();
          Navigator.pop(context);
        });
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

  //handling the storage permission
  handleStoragePermission() async {
    await Permission.manageExternalStorage.request().then((value) async {
      if (await Permission.manageExternalStorage.status == PermissionStatus.granted) {
        await handleDownload();
      } else if (await Permission.manageExternalStorage.status == PermissionStatus.denied) {
        CoolAlert.show(
          context: context,
          type: CoolAlertType.error,
          text: "Permission Denied",
          confirmBtnColor: Colors.red,
          confirmBtnText: "OK",
          title: "Error",
          borderRadius: 20,
          backgroundColor: Colors.white,
        );
      } else if (await Permission.manageExternalStorage.status ==
          PermissionStatus.permanentlyDenied) {
        askOpenSettingDialog();
      }
    });
  }

  // handling the download
  askOpenSettingDialog() {
    showDialog(
        context: context,
        builder: (BuildContext context) {
          return AlertDialog(
              title: const Text("Grant Storage Permission to Download"),
              content: const Text(
                  "You need to allow storage permission to download any wallpaper to this device."),
              contentTextStyle:
                  const TextStyle(fontSize: 13, fontWeight: FontWeight.w400),
              actions: [
                TextButton(
                    child: const Text("Open Settings"),
                    onPressed: () async {
                      Navigator.pop(context);
                      await openAppSettings();
                    }),
                TextButton(
                    child: const Text("Close"),
                    onPressed: () {
                      Navigator.pop(context);
                    }),
              ]);
        });
  }

  // handling the settings open dialog
  handleDownload() async {
    final ib = context.read<InternetBloc>();
    await ib.checkInternet();
    if (ib.hasInternet == true) {
      var response = await Dio()
          .get(widget.wallpaper!.url,
              options: Options(responseType: ResponseType.bytes))
          .whenComplete(() {
        Future.delayed(const Duration(milliseconds: 200));
        openCompleteDialog("Wallpaper Saved To Gallery");
      });
      final result = await ImageGallerySaver.saveImage(
          Uint8List.fromList(response.data),
          quality: 100,
          name:
              "${Config().appName}-${widget.wallpaper!.collections}-${widget.wallpaper!.author}-${widget.wallpaper!.name}}");
      setState(() {
        altProgress = "Download Complete\nCheck Your Gallery!!";
      });
    } else {
      setState(() {
        altProgress = "Check your Internet Connection!";
      });
    }
  }
}
