import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:wallique/bloc/sign_in_bloc.dart';
import 'package:wallique/pages/details_page.dart';
import 'package:wallique/pages/home_page.dart';
import 'package:wallique/pages/sign_in_page.dart';
import 'package:wallique/utils/resume.dart';
import 'package:wallique/widgets/wallique_name.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({Key? key}) : super(key: key);

  @override
  _SplashScreenState createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _light;
  late final Animation<double> _shine;

  @override
  void initState() {
    final sb = context.read<SignInBloc>();
    super.initState();
    // one soft light over the name while the app opens
    _light = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 950))
      ..forward();
    _shine = CurvedAnimation(
        parent: _light, curve: const Interval(0.12, 1, curve: Curves.easeInOut));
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
    });
  }

  @override
  void dispose() {
    _light.dispose();
    super.dispose();
  }

  // Android had closed the app: straight back to where it was left.
  Future<void> _goBack(SignInBloc sb) async {
    await Future.wait<void>([sb.checkSignInUser(), sb.checkGuestUser()]);
    if (!mounted) return;
    final wall = Resume.take();
    final navigator = Navigator.of(context);
    if (!sb.isSignedIn && !sb.guestUser) {
      navigator.pushReplacement(_AtOnce(const SignInPage()));
      return;
    }
    navigator.pushReplacement(_AtOnce(const HomeScreen()));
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
        child: WalliqueName(fontSize: 39, shine: _shine),
      ),
    ));
  }
}

/// An ordinary page, background included, that is there without sliding in.
class _AtOnce extends MaterialPageRoute<void> {
  _AtOnce(Widget page) : super(builder: (_) => page);

  @override
  Duration get transitionDuration => Duration.zero;
}
