import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';
import 'package:walpixapp/bloc/sign_in_bloc.dart';
import 'package:walpixapp/models/config_file.dart';
import 'package:walpixapp/pages/home_page.dart';
import 'package:walpixapp/pages/sign_in_page.dart';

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
    Timer(const Duration(seconds: 1), () {
      sb.isSignedIn == false && sb.guestUser == false
          ? Navigator.of(context).pushReplacement(MaterialPageRoute(
              builder: (BuildContext context) => const SignInPage()))
          : Navigator.of(context).pushReplacement(MaterialPageRoute(
              builder: (BuildContext context) => const HomeScreen()));
    });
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
