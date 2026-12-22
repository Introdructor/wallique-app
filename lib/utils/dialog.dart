import 'package:walpixapp/widgets/glass_dialog.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:walpixapp/models/config_file.dart';
import 'package:walpixapp/pages/sign_in_page.dart';
import 'package:walpixapp/utils/next_screen.dart';

void openDialog(context, title, message) {
  showGlassDialog(context,
      title: '$title',
      message: '$message',
      actions: [GlassAction('OK', () {}, primary: true)]);
}

Widget _avatar(ImageProvider image) =>
    CircleAvatar(radius: 40, backgroundImage: image);

void showUserInfo(context, name, email, imageUrl) {
  showGlassDialog(context,
      header: _avatar(imageUrl == null
          ? AssetImage(Config().guestAvatar) as ImageProvider
          : CachedNetworkImageProvider(imageUrl)),
      title: name ?? 'Signed in',
      message: 'You are already signed in with\n$email',
      actions: [GlassAction('Ok, got it', () {}, primary: true)]);
}

showGuestUserInfo(context) {
  showGlassDialog(context,
      header: _avatar(AssetImage(Config().guestAvatar)),
      title: 'Hi there',
      message:
          'Sign in to ${Config().appName} to unlock likes and saved wallpapers.',
      actions: [
        GlassAction(
            'Sign in now',
            () => nextScreenPopUp(
                context, const SignInPage(closeDialogOption: true)),
            primary: true),
        GlassAction('Maybe later', () {}),
      ]);
}
