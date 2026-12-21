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

  // functions for handling guest, google and after login
  handleGuestUser() async {
    final signinBloc = context.read<SignInBloc>();
    await signinBloc.setGuestUser().then((_) {
      if (widget.closeDialogOption == null ||
          widget.closeDialogOption == false) {
        Future.delayed(const Duration(milliseconds: 500))
            .then((value) => nextScreenReplace(context, const HomeScreen()));
      } else {
        Navigator.pop(context);
      }
    });
  }

  Future handleGoogleSignIN() async {
    final signinBloc = context.read<SignInBloc>();
    final internetBloc = context.read<InternetBloc>();
    await internetBloc.checkInternet();
    if (internetBloc.hasInternet == false) {
      openSnackBar(context, "Check your internet connection!", Colors.red);
      _roundedLoadingButtonController.reset();
    } else {
      await signinBloc.signInWithGoogle().then((_) {
        if (signinBloc.hasError == true) {
          openSnackBar(context, "Something is wrong. Please try again later!",
              Colors.red);
          _roundedLoadingButtonController.reset();
        } else {
          signinBloc.checkUserExists().then((isUserExists) async {
            if (isUserExists == true) {
              await signinBloc
                  .getUserDataFromFirestore(signinBloc.uid)
                  .then((value) => signinBloc.guestSignOut())
                  .then((value) => signinBloc
                      .saveDataToSP()
                      .then((value) => signinBloc.setSignIn().then((value) {
                            _roundedLoadingButtonController.success();
                            handleAfterSignUpGoogle();
                          })));
            } else {
              signinBloc.getTimeStamp().then((value) => signinBloc
                  .saveToFirestore()
                  .then((value) => signinBloc.increaseUserCount())
                  .then((value) => signinBloc.guestSignOut())
                  .then((value) => signinBloc
                      .saveDataToSP()
                      .then((value) => signinBloc.setSignIn().then((value) {
                            _roundedLoadingButtonController.success();
                            handleAfterSignUpGoogle();
                          }))));
            }
          });
        }
      });
    }
  }

  handleAfterSignUpGoogle() {
    Future.delayed(const Duration(milliseconds: 1000)).then((value) {
      if (widget.closeDialogOption == null ||
          widget.closeDialogOption == false) {
        nextScreenReplace(context, const HomeScreen());
      } else {
        Navigator.pop(context);
      }
    });
  }

