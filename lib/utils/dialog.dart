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

