import 'package:flutter/material.dart';
import 'package:walpixapp/widgets/glass.dart';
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
          openSnackBar(context, "Sign-in failed: ${signinBloc.errorCode ?? 'cancelled'}",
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(automaticallyImplyLeading: true, actions: [
        widget.closeDialogOption == null || widget.closeDialogOption == false
            ? Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Glass(
                  radius: BorderRadius.circular(24),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      // soft red glow from the centre
                      gradient: RadialGradient(radius: 1.1, colors: [
                        Colors.red.withOpacity(0.38),
                        Colors.red.withOpacity(0),
                      ]),
                    ),
                    child: TextButton.icon(
                    style: TextButton.styleFrom(
                        foregroundColor:
                            Theme.of(context).colorScheme.onSurface,
                        padding: const EdgeInsets.symmetric(horizontal: 18)),
                    onPressed: () {
                      handleGuestUser();
                    },
                    icon: const Icon(Icons.person_outline, size: 18),
                    label: const Text("Guest"),
                  ),
                  ),
                ),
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
            Glass(
              radius: BorderRadius.circular(28),
              child: LayoutBuilder(
                builder: (context, box) => RoundedLoadingButton(
                  controller: _roundedLoadingButtonController,
                  onPressed: () => handleGoogleSignIN(),
                  width: box.maxWidth,
                  height: 56,
                  color: Colors.transparent,
                  successColor: Colors.green,
                  elevation: 0,
                  borderRadius: 28,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(FontAwesomeIcons.google,
                          size: 20, color: Theme.of(context).colorScheme.onSurface),
                      SizedBox(width: 14),
                      Text('Sign In with Google',
                          style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Theme.of(context).colorScheme.onSurface)),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      )),
    );
  }
}
