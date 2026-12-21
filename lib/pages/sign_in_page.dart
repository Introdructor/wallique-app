import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';
import 'package:rounded_loading_button_plus/rounded_loading_button.dart';
import 'package:walpixapp/bloc/internet_bloc.dart';
import 'package:walpixapp/bloc/sign_in_bloc.dart';
import 'package:walpixapp/models/config_file.dart';
import 'package:walpixapp/pages/home_page.dart';
import 'package:walpixapp/utils/next_screen.dart';
import 'package:walpixapp/utils/snacbar_widget.dart';

class SignInPage extends StatefulWidget {
  final bool? closeDialogOption;

  const SignInPage({Key? key, this.closeDialogOption}) : super(key: key);

  @override
  _SignInPageState createState() => _SignInPageState();
}

class _SignInPageState extends State<SignInPage> {
  // parameters
  final RoundedLoadingButtonController _roundedLoadingButtonController =
      RoundedLoadingButtonController();

