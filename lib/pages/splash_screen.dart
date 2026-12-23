import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';
import 'package:wallique/bloc/sign_in_bloc.dart';
import 'package:wallique/models/config_file.dart';
import 'package:wallique/pages/details_page.dart';
import 'package:wallique/pages/home_page.dart';
import 'package:wallique/pages/sign_in_page.dart';
import 'package:wallique/utils/news.dart';
import 'package:wallique/utils/resume.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({Key? key}) : super(key: key);

  @override
  _SplashScreenState createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    final sb = context.read<SignInBloc>();
    super.initState();
    if (Resume.waiting) {
      _goBack(sb);
      return;
    }
    Timer(const Duration(seconds: 1), () {
      final navigator = Navigator.of(context);
      sb.isSignedIn == false && sb.guestUser == false
          ? navigator.pushReplacement(MaterialPageRoute(
              builder: (BuildContext context) => const SignInPage()))
          : navigator.pushReplacement(MaterialPageRoute(
              builder: (BuildContext context) => const HomeScreen()));
      News.askOnce(navigator);
    });
  }

  // Android had closed the app: straight back to where it was left.
  Future<void> _goBack(SignInBloc sb) async {
    await Future.wait<void>([sb.checkSignInUser(), sb.checkGuestUser()]);
    if (!mounted) return;
    final wall = Resume.take();
    Route<void> at(Widget page) => PageRouteBuilder(
        transitionDuration: Duration.zero, pageBuilder: (_, __, ___) => page);
    final navigator = Navigator.of(context);
    if (!sb.isSignedIn && !sb.guestUser) {
      navigator.pushReplacement(at(const SignInPage()));
      return;
    }
    navigator.pushReplacement(at(const HomeScreen()));
    if (wall != null) {
      navigator.push(
          MaterialPageRoute(builder: (_) => DetailsPage(wallpaper: wall)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        body: SafeArea(
      child: Center(
        child: Shimmer.fromColors(
            child: Text(Config().appName,
                style: const TextStyle(
                  fontSize: 25,
                  color: Colors.black,
                  fontWeight: FontWeight.w800,
                )),
            baseColor: const Color(0xffbc4e9c),
            highlightColor: const Color(0xfff80759)),
      ),
    ));
  }
}
