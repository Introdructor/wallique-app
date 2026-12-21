import 'package:flutter/material.dart';

void openSnackBar(BuildContext context, String snacMessage, Color color) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    backgroundColor: color,
    content: Text(
      snacMessage,
      style: const TextStyle(fontSize: 14),
    ),
    action: SnackBarAction(
      label: "OK",
      textColor: Colors.white,
      onPressed: () {},
    ),
  ));
}
