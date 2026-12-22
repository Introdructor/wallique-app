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
            systemOverlayStyle: SystemUiOverlayStyle(
              statusBarIconBrightness: Brightness.light,
              statusBarColor: Colors.transparent,
            ),
            color: Color(0xFF000000), // Dark gray color
            titleTextStyle: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontFamily: "Poppins",
              fontWeight: FontWeight.w600,
            ),
            elevation: 0,
            iconTheme: IconThemeData(
              color: Colors.white,
            ),
          ),
          textTheme: const TextTheme(
            titleLarge: TextStyle(
              color: Colors.white,
              fontFamily: "Poppins",
              fontWeight: FontWeight.w600,
              fontSize: 18,
            ),
          ),
          scaffoldBackgroundColor: Color(0xFF000000), // Dark gray background
          primaryColor: Color(0xFF000000),
          colorScheme: ColorScheme.dark(
            primary: Color(0xFF000000),
            secondary: Colors.white,
          ),
          iconTheme: IconThemeData(color: Colors.white),
          buttonTheme: ButtonThemeData(buttonColor: Colors.white),
        ),
        // ThemeData(
        //     fontFamily: "Poppins",
        //     appBarTheme: const AppBarTheme(
        //       systemOverlayStyle: SystemUiOverlayStyle(
        //         statusBarIconBrightness: Brightness.dark,
        //         statusBarColor: Colors.transparent,
        //       ),
        //       color: Colors.white,
        //       titleTextStyle: TextStyle(
        //         color: Colors.black,
        //         fontSize: 18,
        //         fontFamily: "Poppins",
        //         fontWeight: FontWeight.w600,
        //       ),
        //       elevation: 0,
        //       iconTheme: IconThemeData(
        //         color: Colors.black,
        //       ),
        //     ),
        //     textTheme: const TextTheme(
        //         titleLarge: TextStyle(
        //       color: Colors.black,
        //       fontFamily: "Poppins",
        //       fontWeight: FontWeight.w600,
        //       fontSize: 18,
        //     ))),
        home: const SplashScreen(),
      ),
    );
  }
}
