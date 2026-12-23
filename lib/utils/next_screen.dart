import 'package:flutter/material.dart';

void nextScreenReplace(BuildContext context, Widget page) {
  Navigator.pushReplacement(
      context, MaterialPageRoute(builder: (context) => page));
}

void nextScreenPopUp(BuildContext context, Widget page) {
  Navigator.push(context,
      MaterialPageRoute(builder: (context) => page, fullscreenDialog: true));
}
