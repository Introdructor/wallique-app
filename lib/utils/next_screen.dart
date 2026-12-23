import 'package:flutter/material.dart';
import 'package:wallique/utils/grow.dart';

void nextScreenReplace(BuildContext context, Widget page) {
  Navigator.pushReplacement(context, GrowRoute<void>(page));
}

void nextScreenPopUp(BuildContext context, Widget page) {
  Navigator.push(context, GrowRoute<void>(page, fullscreenDialog: true));
}
