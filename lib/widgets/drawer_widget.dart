
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:launch_review/launch_review.dart';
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

