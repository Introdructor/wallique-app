import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

void nextScreen(context, page) {
  Navigator.push(context, MaterialPageRoute(builder: (context) => page));
}

void nextScreenReplace(context, page) {
  Navigator.pushReplacement(
      context, MaterialPageRoute(builder: (context) => page));
}

void nextScreenPopUp(context, page) {
  Navigator.push(context,
      MaterialPageRoute(builder: (context) => page, fullscreenDialog: true));
}

void nextScreeniOSStyle(context, page) {
  Navigator.push(context, CupertinoPageRoute(builder: (context) => page));
}
