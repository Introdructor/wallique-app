import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';
import 'package:wallique/bloc/sign_in_bloc.dart';
import 'package:wallique/bloc/user_bloc.dart';
import 'package:wallique/pages/sign_in_page.dart';
import 'package:wallique/utils/greeting.dart';
import 'package:wallique/utils/grow.dart';
import 'package:wallique/utils/motion.dart';
import 'package:wallique/utils/next_screen.dart';
import 'package:wallique/widgets/glass_dialog.dart';
import 'package:wallique/widgets/glide.dart';
import 'package:wallique/widgets/rich_glass.dart';

/// Who is signed in, with Log out; guests get Sign in instead.
/// [page] must stay on screen while the card is open.
Future<void> showProfileCard(BuildContext page) {
  return showDialog(
    context: page,
    barrierColor: Colors.black.withOpacity(0.4),
    builder: (_) => Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      // The theme's own outline would show behind the glass one.
      shape: const RoundedRectangleBorder(),
      insetPadding: const EdgeInsets.symmetric(horizontal: 30, vertical: 24),
      child: Arrive(
          from: 0.92,
          child: RichGlass(child: Glide(child: _ProfileCard(page)))),
    ),
  );
}

class _ProfileCard extends StatefulWidget {
  final BuildContext page;
  const _ProfileCard(this.page);

  @override
  State<_ProfileCard> createState() => _ProfileCardState();
}

class _ProfileCardState extends State<_ProfileCard> {
  late final Future<Set<String>> _saved;

  @override
  void initState() {
    super.initState();
    final sb = context.read<SignInBloc>();
    _saved =
        context.read<UserBloc>().savedUrls(sb.isSignedIn ? sb.uid : null);
  }

  void _logOut() {
    final sb = context.read<SignInBloc>();
    final navigator = Navigator.of(widget.page);
    Navigator.pop(context);
    showGlassDialog(widget.page,
        title: 'Log out?',
        message: 'Do you really want to log out?',
        actions: [
          GlassAction('Log out', () async {
            await sb.userSignOut();
            navigator.pushAndRemoveUntil(
                GrowRoute<void>(const SignInPage()),
                (route) => false);
          }, icon: Icons.logout_rounded, danger: true),
          GlassAction('Stay', () {}),
        ]);
  }

  void _signIn() {
    Navigator.pop(context);
    nextScreenPopUp(widget.page, const SignInPage(closeDialogOption: true));
  }

  @override
  Widget build(BuildContext context) {
    final sb = context.watch<SignInBloc>();
    final scheme = Theme.of(context).colorScheme;
    final signedIn = sb.isSignedIn;
    final (hello, icon, color) = greeting();
    return Stack(children: [
      SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 30, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: [
                BoxShadow(
                    color: scheme.primary.withOpacity(0.30), blurRadius: 34),
              ]),
              child: const UserAvatar(size: 92),
            ),
            const SizedBox(height: 14),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(icon, size: 15, color: color),
              const SizedBox(width: 6),
              Text(hello,
                  style: TextStyle(
                      color: scheme.onSurfaceVariant, fontSize: 13)),
            ]),
            const SizedBox(height: 2),
            Text(signedIn ? sb.name ?? 'Signed in' : 'Guest',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 20, fontWeight: FontWeight.w600)),
            Text(
                signedIn
                    ? sb.email ?? ''
                    : 'Sign in to keep your saved wallpapers',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: scheme.onSurfaceVariant, fontSize: 13.5)),
            const SizedBox(height: 18),
            FutureBuilder<Set<String>>(
              future: _saved,
              builder: (context, saved) => Row(children: [
                Expanded(
                  child: _box(Icons.favorite_rounded, const Color(0xFFFF6B8F),
                      saved.hasData ? '${saved.data!.length}' : '–', 'saved'),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: !signedIn
                      ? _box(Icons.smartphone_rounded, scheme.primary,
                          'On this phone', 'not synced')
                      : saved.hasError
                          ? _box(Icons.cloud_off_rounded, scheme.error,
                              'Offline', 'could not check')
                          : _box(Icons.check_rounded, const Color(0xFF3FBF9F),
                              'Synced', 'to your account'),
                ),
              ]),
            ),
            const SizedBox(height: 14),
            signedIn
                ? _button('Log out', Icons.logout_rounded, _logOut,
                    danger: true)
                : _button(
                    'Sign in with Google', FontAwesomeIcons.google, _signIn),
          ],
        ),
      ),
      Positioned(
        top: 12,
        right: 12,
        child: RoundClose(onTap: () => Navigator.pop(context)),
      ),
    ]);
  }

  Widget _box(IconData icon, Color color, String title, String note) {
    return GlassGroup(
      radius: 20,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
      child: Column(children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 6),
            Text(title,
                style: const TextStyle(
                    fontSize: 14, fontWeight: FontWeight.w600)),
          ]),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(note,
              style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontSize: 11)),
        ),
      ]),
    );
  }

  Widget _button(String label, IconData icon, VoidCallback onTap,
      {bool danger = false}) {
    final ink =
        danger ? Colors.white : Theme.of(context).colorScheme.onSurface;
    final corners = BorderRadius.circular(26);
    return Bouncy(
      child: Ink(
        height: 52,
        decoration: BoxDecoration(
          borderRadius: corners,
          border: Border.all(color: ink.withOpacity(0.3)),
          gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: danger
                  ? const [Color(0xF2FF5A68), Color(0xF2D92F43)]
                  : [ink.withOpacity(0.18), ink.withOpacity(0.09)]),
        ),
        child: InkWell(
          borderRadius: corners,
          onTap: onTap,
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, size: 19, color: ink),
            const SizedBox(width: 10),
            Text(label,
                style: TextStyle(
                    color: ink, fontSize: 15, fontWeight: FontWeight.w600)),
          ]),
        ),
      ),
    );
  }
}
