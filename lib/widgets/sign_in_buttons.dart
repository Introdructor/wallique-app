import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:walpixapp/widgets/glass.dart';

/// Glass pill with a light, even tint of the theme colour.
class GuestButton extends StatelessWidget {
  final VoidCallback onPressed;
  const GuestButton({Key? key, required this.onPressed}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Glass(
      radius: BorderRadius.circular(24),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(radius: 2.2, colors: [
            scheme.primary.withOpacity(0.24),
            scheme.primary.withOpacity(0.10),
          ]),
        ),
        child: TextButton.icon(
          style: TextButton.styleFrom(
              foregroundColor: scheme.onSurface,
              padding: const EdgeInsets.symmetric(horizontal: 18)),
          onPressed: onPressed,
          icon: const Icon(Icons.person_outline, size: 18),
          label: const Text('Guest'),
        ),
      ),
    );
  }
}

enum SignInState { idle, loading, done }

/// Full-width pill; the spinner and tick stay in its centre.
class GoogleButton extends StatelessWidget {
  final SignInState state;
  final VoidCallback onPressed;
  const GoogleButton({Key? key, required this.state, required this.onPressed})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurface;
    final Widget content;
    switch (state) {
      case SignInState.idle:
        content = Row(
          key: const ValueKey('idle'),
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(FontAwesomeIcons.google, size: 20, color: color),
            const SizedBox(width: 14),
            Text('Sign In with Google',
                style: TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w600, color: color)),
          ],
        );
        break;
      case SignInState.loading:
        content = const SizedBox(
            key: ValueKey('loading'),
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2.5));
        break;
      case SignInState.done:
        content = const CircleAvatar(
            key: ValueKey('done'),
            radius: 18,
            backgroundColor: Colors.green,
            child: Icon(Icons.check_rounded, size: 24, color: Colors.white));
        break;
    }
    return Glass(
      radius: BorderRadius.circular(28),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: state == SignInState.idle ? onPressed : null,
          child: SizedBox(
            height: 56,
            width: double.infinity,
            child: Center(
              child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220), child: content),
            ),
          ),
        ),
      ),
    );
  }
}
