import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:walpixapp/bloc/sign_in_bloc.dart';
import 'package:walpixapp/models/config_file.dart';
import 'package:walpixapp/pages/sign_in_page.dart';
import 'package:walpixapp/utils/next_screen.dart';

void openDialog(context, title, message) {
  showDialog(
    context: context,
    builder: (BuildContext context) {
      return AlertDialog(
        content: Text(message),
        title: Text(title),
        actions: <Widget>[
          TextButton(
            child: const Text("OK"),
            onPressed: () {
              Navigator.pop(context);
            },
          )
        ],
      );
    },
  );
}

void showUserInfo(context, name, email, imageUrl) {
  showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          contentPadding:
              const EdgeInsets.only(left: 0, right: 0, top: 40, bottom: 0),
          content: Container(
            height: 300,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Container(
                  height: 80,
                  width: 80,
                  decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.grey[300],
                      image: DecorationImage(
                          image: CachedNetworkImageProvider(imageUrl!))),
                ),
                const SizedBox(
                  height: 15,
                ),
                Text("You are already signed in with\n$email",
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: Colors.grey)),
                const Spacer(),
                GestureDetector(
                    child: Container(
                      height: 50,
                      alignment: Alignment.center,
                      width: MediaQuery.of(context).size.width,
                      color: Colors.redAccent,
                      child: const Text("Ok, Got It",
                          style: TextStyle(color: Colors.white)),
                    ),
                    onTap: () {
                      Navigator.pop(context);
                    })
              ],
            ),
          ),
        );
      });
}

showGuestUserInfo(context) {
  showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          contentPadding:
              const EdgeInsets.only(top: 40, left: 0, bottom: 0, right: 0),
          content: Container(
            height: 350,
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Container(
                      height: 80,
                      width: 80,
                      decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.grey[300],
                          image: !context.watch<SignInBloc>().isSignedIn ||
                                  context.watch<SignInBloc>().imageUrl == null
                              ? DecorationImage(
                                  image: AssetImage(Config().guestAvatar))
                              : DecorationImage(
                                  image: CachedNetworkImageProvider(
                                      context.watch<SignInBloc>().imageUrl!)))),
                  const SizedBox(height: 20),
                  const Text("Hi there",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      )),
                  const SizedBox(height: 20),
                  Padding(
                      padding: const EdgeInsets.only(left: 30, right: 30),
                      child: Text(
                          "You didn't sign in with ${Config().appName} yet. Sign in to unlock likes and save features.\nWant to sign in now?",
                          style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: Colors.grey))),
                  const Spacer(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        flex: 1,
                        child: GestureDetector(
                            child: Container(
                              height: 50,
                              alignment: Alignment.center,
                              color: Colors.red,
                              child: const Text("Yes, Now",
                                  style: TextStyle(color: Colors.white)),
                            ),
                            onTap: () {
                              Navigator.pop(context);
                              nextScreenPopUp(
                                  context,
                                  const SignInPage(
                                    closeDialogOption: true,
                                  ));
                            }),
                      ),
                      Flexible(
                          flex: 1,
                          child: GestureDetector(
                              child: Container(
                                  height: 50,
                                  alignment: Alignment.center,
                                  color: Colors.red[400],
                                  child: const Text("Maybe Later",
                                      style: TextStyle(
                                        color: Colors.white,
                                      ))),
                              onTap: () {
                                Navigator.pop(context);
                              }))
                    ],
                  )
                ]),
          ),
        );
      });
}
