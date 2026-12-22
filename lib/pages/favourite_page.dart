import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';
import 'package:wallique/bloc/data_bloc.dart';
import 'package:wallique/bloc/sign_in_bloc.dart';
import 'package:wallique/bloc/user_bloc.dart';
import 'package:wallique/models/config_file.dart';
import 'package:wallique/models/wallpaper_model.dart';
import 'package:wallique/pages/no_data_page.dart';
import 'package:wallique/pages/search_page.dart';
import 'package:wallique/pages/sign_in_page.dart';
import 'package:wallique/utils/wallpaper_search.dart';
import 'package:wallique/widgets/search_view.dart';
import 'package:wallique/widgets/wallpaper_tile.dart';

/// Whether the Saved tab is showing its search; Back closes that first.
final savedSearchOpen = ValueNotifier(false);

class FavouritePage extends StatefulWidget {
  final String? uid;

  const FavouritePage({Key? key, required this.uid}) : super(key: key);

  @override
  State<FavouritePage> createState() => _FavouritePageState();
}

class _FavouritePageState extends State<FavouritePage> {
  static const _bottom = 110.0; // room for the floating tab bar
  Stream<DocumentSnapshot<Map<String, dynamic>>>? _account;

  @override
  void initState() {
    super.initState();
    final uid = widget.uid;
    if (uid == null) return;
    _account =
        FirebaseFirestore.instance.collection('users').doc(uid).snapshots();
    // picks up favourites saved as a guest if that failed at sign-in
    context.read<UserBloc>().mergeLocal(uid);
  }

  @override
  Widget build(BuildContext context) {
    final sb = context.watch<SignInBloc>();
    if (sb.guestUser || _account == null) {
      return _page(context.watch<UserBloc>().localUrls);
    }
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _account,
      builder: (context, snapshot) {
        // without this an error leaves the spinner turning for ever
        if (snapshot.hasError) {
          // the app can remember a user whom Firebase has signed out,
          // for example after a reinstall restores its settings
          if (FirebaseAuth.instance.currentUser?.uid != widget.uid) {
            return _plain(_signInAgain(sb));
          }
          final error = snapshot.error;
          final code =
              error is FirebaseException ? error.code : error.toString();
          return _plain(NoDataPage(
              title: "Could not load saved wallpapers\n($code)",
              icon: FontAwesomeIcons.triangleExclamation));
        }
        if (!snapshot.hasData) {
          return _plain(const Center(child: CircularProgressIndicator()));
        }
        // a new account may have no document or no list yet
        final items = snapshot.data!.data()?['loved_items'] as List? ?? [];
        return _page({for (final item in items) '${item['url']}'});
      },
    );
  }

  Widget _plain(Widget body, {Widget? action}) => Scaffold(
        appBar: AppBar(
          title: const Text("Saved Items"),
          centerTitle: true,
          actions: [
            if (action != null)
              Padding(
                  padding: const EdgeInsets.only(right: 16), child: action),
          ],
        ),
        body: body,
      );

  Widget _page(Set<String> urls) {
    final all = context.watch<DataBloc>().allWallpapers;
    if (all.isEmpty) {
      return _plain(const Center(child: CircularProgressIndicator()));
    }
    final saved = all.where((w) => urls.contains(w.url)).toList();
    if (saved.isEmpty) {
      return _plain(const NoDataPage(
          title: "Nothing saved yet.\nTap the heart on a wallpaper to keep it here.",
          icon: FontAwesomeIcons.heart));
    }
    return ValueListenableBuilder<bool>(
      valueListenable: savedSearchOpen,
      builder: (context, searching, _) => searching
          ? _search(all, saved)
          : _plain(
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 4, 18, 10),
                  child: Text('${saved.length} saved',
                      style: TextStyle(
                          color:
                              Theme.of(context).colorScheme.onSurfaceVariant,
                          fontSize: 12.5)),
                ),
                Expanded(
                    child: WallpaperGrid(
                        walls: saved, tag: 'saved', bottom: _bottom)),
              ]),
              action:
                  SearchIconButton(onTap: () => savedSearchOpen.value = true)),
    );
  }

  Widget _search(List<Wallpaper> all, List<Wallpaper> saved) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        bottom: false,
        child: SearchView(
          source: saved,
          hint: 'Search ${saved.length} saved',
          tag: 'saved',
          bottom: _bottom,
          onClose: () => savedSearchOpen.value = false,
          countLabel: (found, _) => found == saved.length
              ? '$found saved'
              : '$found of ${saved.length} saved',
          empty: (query, colour) => _notSaved(all, query, colour),
        ),
      ),
    );
  }

  // Nothing saved matches, so offer the same search in the whole app.
  Widget _notSaved(List<Wallpaper> all, String query, String? colour) {
    final scheme = Theme.of(context).colorScheme;
    final found = searchWallpapers(all,
            query: query,
            colour: colour,
            colours: context.read<DataBloc>().colours)
        .length;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(32, 72, 32, _bottom),
      child: Column(children: [
        Container(
          width: 84,
          height: 84,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: scheme.onSurface.withOpacity(0.10),
            border: Border.all(color: scheme.onSurface.withOpacity(0.20)),
          ),
          child: Icon(Icons.favorite_border_rounded,
              size: 36, color: scheme.primary),
        ),
        const SizedBox(height: 20),
        const Text('Not in your saved items',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        Text(
            found == 0
                ? 'There are no matches in ${Config().appName} either'
                : found == 1
                    ? "There's 1 match in all of ${Config().appName}"
                    : 'There are $found matches in all of ${Config().appName}',
            textAlign: TextAlign.center,
            style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13.5)),
        if (found > 0) ...[
          const SizedBox(height: 24),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 50),
              padding: const EdgeInsets.symmetric(horizontal: 24),
              backgroundColor: scheme.onSurface.withOpacity(0.14),
              foregroundColor: scheme.onSurface,
              side: BorderSide(color: scheme.onSurface.withOpacity(0.28)),
            ),
            onPressed: () {
              FocusScope.of(context).unfocus();
              Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) =>
                          SearchPage(query: query, colour: colour)));
            },
            icon: const Icon(Icons.search_rounded, size: 20),
            label: const Text('Search all wallpapers',
                style: TextStyle(
                    fontFamily: 'Poppins', fontWeight: FontWeight.w600)),
          ),
        ],
      ]),
    );
  }

  Widget _signInAgain(SignInBloc sb) {
    return Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      const Text('Your sign-in has expired.', textAlign: TextAlign.center),
      const SizedBox(height: 16),
      Center(
        child: FilledButton(
          onPressed: () async {
            final navigator = Navigator.of(context, rootNavigator: true);
            await sb.userSignOut();
            navigator.pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const SignInPage()),
                (route) => false);
          },
          child: const Text('Sign in again'),
        ),
      ),
      const SizedBox(height: 90),
    ]);
  }
}
