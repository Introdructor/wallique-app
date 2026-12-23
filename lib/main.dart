import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:dynamic_color/dynamic_color.dart';
import 'package:wallique/theme.dart';
import 'package:flutter/services.dart';
import 'package:wallique/bloc/auto_bloc.dart';
import 'package:wallique/bloc/data_bloc.dart';
import 'package:wallique/bloc/internet_bloc.dart';
import 'package:wallique/bloc/sign_in_bloc.dart';
import 'package:wallique/bloc/user_bloc.dart';
import 'package:provider/provider.dart';
import 'package:wallique/pages/splash_screen.dart';
import 'package:wallique/utils/haptics.dart';
import 'package:wallique/utils/news.dart';
import 'package:wallique/utils/resume.dart';
import 'package:wallique/widgets/theme_reveal.dart';

final themeController = ThemeController();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  await themeController.load();
  await Buzz.load();
  await Resume.load();
  await News.load();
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
        ChangeNotifierProvider<AutoBloc>(create: (context) => AutoBloc()),
        ChangeNotifierProvider<UserBloc>(create: (context) => UserBloc()),
        ChangeNotifierProvider<SignInBloc>(create: (context) => SignInBloc()),
        ChangeNotifierProvider<InternetBloc>(
            create: (context) => InternetBloc()),
      ],
      child: ListenableBuilder(
        listenable: themeController,
        builder: (context, _) => DynamicColorBuilder(
          builder: (light, dark) {
            const brand = Color(0xfff80759);
            final you = themeController.materialYou;
            themeController.hasWallpaperColours = light != null;
            return MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: buildTheme(
                  Brightness.light, you ? light?.primary ?? brand : brand),
              darkTheme: buildTheme(
                  Brightness.dark, you ? dark?.primary ?? brand : brand),
              themeMode: themeController.mode,
              themeAnimationDuration: Duration.zero, // ThemeReveal does it
              builder: (context, child) => ThemeReveal.wrap(child!),
              home: const AppBackground(child: SplashScreen()),
            );
          },
        ),
      ),
    );
  }
}
