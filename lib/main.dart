import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:walpixapp/bloc/ads_bloc.dart';
import 'package:walpixapp/bloc/data_bloc.dart';
import 'package:walpixapp/bloc/internet_bloc.dart';
import 'package:walpixapp/bloc/sign_in_bloc.dart';
import 'package:walpixapp/bloc/user_bloc.dart';
import 'package:provider/provider.dart';
import 'package:walpixapp/pages/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  await MobileAds.instance.initialize();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp])
      .then((value) => runApp(const MyApp()));
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<DataBloc>(create: (context) => DataBloc()),
        ChangeNotifierProvider<UserBloc>(create: (context) => UserBloc()),
        ChangeNotifierProvider<SignInBloc>(create: (context) => SignInBloc()),
        ChangeNotifierProvider<AdsBloc>(create: (context) => AdsBloc()),
        ChangeNotifierProvider<InternetBloc>(
            create: (context) => InternetBloc()),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme:  ThemeData(
          brightness: Brightness.dark,
          fontFamily: "Poppins",
          appBarTheme: const AppBarTheme(
