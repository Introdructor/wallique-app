
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:walpixapp/main.dart';
import 'package:walpixapp/theme.dart';
import 'package:walpixapp/widgets/glass.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';
import 'package:walpixapp/bloc/sign_in_bloc.dart';
import 'package:walpixapp/models/config_file.dart';
import 'package:walpixapp/pages/category/category_page.dart';
import 'package:walpixapp/pages/explore_page.dart';
import 'package:walpixapp/pages/favourite_page.dart';
import 'package:walpixapp/pages/sign_in_page.dart';
import 'package:walpixapp/utils/next_screen.dart';

class DrawerWidget extends StatefulWidget {
  final BuildContext? ctx;
  const DrawerWidget({Key? key, this.ctx}) : super(key: key);

  @override
  _DrawerWidgetState createState() => _DrawerWidgetState();
}

class _DrawerWidgetState extends State<DrawerWidget> {
  final FirebaseAuth auth = FirebaseAuth.instance;
  final GoogleSignIn googleSignIn = GoogleSignIn();
  final TextEditingController textEditingController = TextEditingController();

  final List title = [
    'Categories',
    'Explore',
    'Saved Items',
    'About Us',
    'Rate & Review',
  ];

  final List icon = [
    FontAwesomeIcons.thLarge,
    FontAwesomeIcons.solidCompass,
    FontAwesomeIcons.solidHeart,
    FontAwesomeIcons.info,
    FontAwesomeIcons.star,
  ];

  // rate and review
  void handleRating() {
    launchUrl(
        Uri.parse(
            'https://play.google.com/store/apps/details?id=${Config().packageName}'),
        mode: LaunchMode.externalApplication);
  }

  // aboutApp
  aboutAppDialog() {
    showDialog(
        context: context,
        builder: (BuildContext context) {
          return AboutDialog(
              applicationVersion: Config().appVersion,
              applicationName: Config().appName,
              applicationLegalese: "Designed & Developed By\nIntrodructor",
              applicationIcon: Image(
                  image: AssetImage(Config().appIcon), height: 40, width: 40));
        });
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: Colors.transparent,
      elevation: 0,
      shape: const RoundedRectangleBorder(),
      child: Glass(
        border: false,
        radius: const BorderRadius.horizontal(right: Radius.circular(28)),
        child: SafeArea(
          child: Padding(
          padding: const EdgeInsets.only(left: 15),
          child: Column(
            children: <Widget>[
              Container(
                padding: const EdgeInsets.only(top: 50, left: 15),
                alignment: Alignment.centerLeft,
                height: 150,
                child: Shimmer.fromColors(
                    child: Text(
                      Config().hashTag.toUpperCase(),
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    baseColor: const Color(0xffbc4e9c),
                    highlightColor: const Color(0xfff80759)),
              ),
              Expanded(
                  child: ListView.separated(
                itemCount: title.length,
                itemBuilder: (BuildContext context, int index) {
                  return GestureDetector(
                    child: SizedBox(
                        height: 45,
                        child: Padding(
                            padding: const EdgeInsets.only(left: 15),
                            child: Row(children: <Widget>[
                              Icon(
                                icon[index],
                                color: Colors.grey,
                                size: 22,
                              ),
                              const SizedBox(width: 20),
                              Text(title[index],
                                  style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w500))
                            ]))),
                    onTap: () {
                      Navigator.pop(context);
                      if (index == 0) {
                        nextScreeniOSStyle(context, const CategoryPage());
                      } else if (index == 1) {
                        nextScreeniOSStyle(context, const ExplorePage());
                      } else if (index == 2) {
                        nextScreen(context,
                            FavouritePage(uid: context.read<SignInBloc>().uid));
                      } else if (index == 3) {
                        aboutAppDialog();
                      } else if (index == 4) {
                        handleRating();
                      }
                    },
                  );
                },
                separatorBuilder: (BuildContext context, int index) {
                  return const Divider();
                },
              )),

              ListTile(
                leading: const Icon(Icons.palette_outlined, color: Colors.grey),
                title: const Text('Appearance'),
                onTap: () {
                  final root = Navigator.of(context).context;
                  Navigator.pop(context);
                  showAppearanceSheet(root, themeController);
                },
              ),

              // the logout button
              Column(children: [
                !widget.ctx!.watch<SignInBloc>().isSignedIn
                    ? Container()
                    : Column(
                        children: [
                          const Divider(),
                          GestureDetector(
                              child: const SizedBox(
                                height: 45,
                                child: Padding(
                                    padding: EdgeInsets.only(left: 15),
                                    child: Row(children: <Widget>[
                                      Icon(
                                        FontAwesomeIcons.signOutAlt,
                                        color: Colors.grey,
                                        size: 22,
                                      ),
                                      SizedBox(width: 20),
                                      Text("Logout",
                                          style: TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w500))
                                    ])),
                              ),
                              onTap: () {
                                Navigator.pop(context);
                                openLogoutDialogWidget(widget.ctx);
                              }),
                        ],
                      )
              ])
            ],
          ),
        ),
        ),
      ),
    );
  }

  // logout widget
  Future openLogoutDialogWidget(context1) async {
    showDialog(
        context: context1,
        builder: (BuildContext context) {
          return AlertDialog(
            title: const Text("Logout?",
                style: TextStyle(fontWeight: FontWeight.w600)),
            content: const Text("Do you really want to logout?"),
            actions: <Widget>[
              TextButton(
                child: const Text("YES", style: TextStyle(color: Colors.red)),
                onPressed: () async {
                  Navigator.pop(context);
                  final sb = context.read<SignInBloc>();
                  await sb.userSignOut().then((value) => nextScreenReplace(context1, const SignInPage()));
                },
              )
            ],
          );
        });
  }
}
