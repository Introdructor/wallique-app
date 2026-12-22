import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:wallique/bloc/internet_bloc.dart';
import 'package:wallique/bloc/sign_in_bloc.dart';
import 'package:wallique/bloc/user_bloc.dart';
import 'package:wallique/models/config_file.dart';
import 'package:wallique/pages/home_page.dart';
import 'package:wallique/utils/next_screen.dart';
import 'package:wallique/utils/snacbar_widget.dart';
import 'package:wallique/widgets/sign_in_buttons.dart';

class SignInPage extends StatefulWidget {
  final bool? closeDialogOption;

  const SignInPage({Key? key, this.closeDialogOption}) : super(key: key);

  @override
  _SignInPageState createState() => _SignInPageState();
}

class _SignInPageState extends State<SignInPage> {
  // parameters
  SignInState _state = SignInState.idle;

  void _setState(SignInState s) {
    if (mounted) setState(() => _state = s);
  }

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
    _setState(SignInState.loading);
    await internetBloc.checkInternet();
    if (internetBloc.hasInternet == false) {
      openSnackBar(context, "Check your internet connection!", Colors.red);
      _setState(SignInState.idle);
    } else {
      await signinBloc.signInWithGoogle().then((_) {
        if (signinBloc.hasError == true) {
          openSnackBar(context, "Sign-in failed: ${signinBloc.errorCode ?? 'cancelled'}",
              Colors.red);
          _setState(SignInState.idle);
        } else {
          signinBloc.checkUserExists().then((isUserExists) async {
            if (isUserExists == true) {
              await signinBloc
                  .getUserDataFromFirestore(signinBloc.uid)
                  .then((value) => signinBloc.guestSignOut())
                  .then((value) => signinBloc
                      .saveDataToSP()
                      .then((value) => signinBloc.setSignIn().then((value) {
                            _setState(SignInState.done);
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
                            _setState(SignInState.done);
                            handleAfterSignUpGoogle();
                          }))));
            }
          });
        }
      });
    }
  }

  handleAfterSignUpGoogle() {
    final uid = mounted ? context.read<SignInBloc>().uid : null;
    if (uid != null) context.read<UserBloc>().mergeLocal(uid);
    Future.delayed(const Duration(milliseconds: 1000)).then((value) {
      if (widget.closeDialogOption == null ||
          widget.closeDialogOption == false) {
        nextScreenReplace(context, const HomeScreen());
      } else {
        Navigator.pop(context);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(automaticallyImplyLeading: true, actions: [
        widget.closeDialogOption == null || widget.closeDialogOption == false
            ? Padding(
                padding: const EdgeInsets.only(right: 16),
                child: GuestButton(onPressed: () => handleGuestUser()),
              )
            : Container()
      ]),
      body: SafeArea(
          child: Padding(
        padding:
            const EdgeInsets.only(top: 60, left: 32, right: 32, bottom: 48),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            Expanded(
                child: SingleChildScrollView(
                    child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Image(
                      image: AssetImage(Config().splashIcon),
                      height: 80,
                      width: 80,
                    ),
                    const SizedBox(height: 40),
                    Text("Welcome to ${Config().appName}!",
                        style: const TextStyle(
                            fontSize: 25, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    Text(
                        "Explore free wallpapers for your phone and set them to your HomeScreen or LockScreen with just one click.",
                        style: const TextStyle(fontSize: 15))
                  ],
                ))),
            // glass Google button, pinned near the bottom
            GoogleButton(
                state: _state, onPressed: () => handleGoogleSignIN()),
          ],
        ),
      )),
    );
  }
}
