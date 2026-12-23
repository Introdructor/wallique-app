import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SignInBloc extends ChangeNotifier {
  SignInBloc() {
    checkSignInUser();
    checkGuestUser();
  }

  // calling our firebase auth, google sign in
  // and firestore
  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();
  final FirebaseFirestore _firebaseFirestore = FirebaseFirestore.instance;

  // other
  bool _hasError = false;
  bool get hasError => _hasError;

  bool _isSignedIn = false;
  bool get isSignedIn => _isSignedIn;

  bool _guestUser = false;
  bool get guestUser => _guestUser;

  String? _errorCode;
  String? get errorCode => _errorCode;

  String? _uid;
  String? get uid => _uid;

  String? _name;
  String? get name => _name;

  String? _email;
  String? get email => _email;

  String? _imageUrl;
  String? get imageUrl => _imageUrl;

  String? timeStamp;

  // sign in with google
  Future signInWithGoogle() async {
    GoogleSignInAccount? googleSignInAccount;
    _errorCode = null;
    try {
      googleSignInAccount = await _googleSignIn.signIn();
    } catch (e) {
      _hasError = true;
      _errorCode = e.toString();
      notifyListeners();
      return;
    }
    if (googleSignInAccount != null) {
      try {
        final GoogleSignInAuthentication googleSignInAuthentication =
            await googleSignInAccount.authentication;
        final AuthCredential credential = GoogleAuthProvider.credential(
          accessToken: googleSignInAuthentication.accessToken,
          idToken: googleSignInAuthentication.idToken,
        );
        final User userDetails =
            (await _firebaseAuth.signInWithCredential(credential)).user!;

        // saving user data
        _name = userDetails.displayName;
        _email = userDetails.email;
        _imageUrl = userDetails.photoURL;
        _uid = userDetails.uid;
        _hasError = false;
        notifyListeners();
      } catch (e) {
        _hasError = true;
        _errorCode = e.toString();
        notifyListeners();
      }
    } else {
      _hasError = true;
      notifyListeners();
    }
  }

  // sign our
  Future userSignOut() async {
    await _firebaseAuth.signOut();
    await _googleSignIn.signOut();
    await clearAllData();
    _isSignedIn = false;
    _guestUser = false;
    notifyListeners();
  }

  // Forgets the account. Theme, vibration and what was already asked belong to
  // the phone, so those stay.
  Future clearAllData() async {
    final SharedPreferences sp = await SharedPreferences.getInstance();
    for (final key in const [
      'signed_in',
      'guest_user',
      'name',
      'email',
      'image_url',
      'uid',
      'recent_searches',
      'last_place',
    ]) {
      await sp.remove(key);
    }
  }

  // checking whether user exists
  Future<bool> checkUserExists() async {
    DocumentSnapshot snap =
        await _firebaseFirestore.collection("users").doc(_uid).get();
    if (snap.exists) {
      if (kDebugMode) {
        print("User Exists");
      }
      return true;
    } else {
      if (kDebugMode) {
        print("New User");
      }
      return false;
    }
  }

  // get sign in
  Future setSignIn() async {
    final SharedPreferences ss = await SharedPreferences.getInstance();
    ss.setBool("signed_in", true);
    _isSignedIn = true;
    notifyListeners();
  }

  // saving data to firestore
  Future saveToFirestore() async {
    final DocumentReference ref =
        _firebaseFirestore.collection("users").doc(uid);
    await ref.set({
      "name": _name,
      "email": _email,
      "uid": _uid,
      "image_url": _imageUrl,
      "timestamp": timeStamp,
      "loved_items": [],
    });
  }

  // getting data from firestore
  Future getUserDataFromFirestore(uid) async {
    await _firebaseFirestore
        .collection("users")
        .doc(uid)
        .get()
        .then((DocumentSnapshot snap) {
      _uid = snap['uid'];
      _name = snap['name'];
      _email = snap['email'];
      _imageUrl = snap['image_url'];
    });
    notifyListeners();
  }

  // getting timestamp
  Future getTimeStamp() async {
    DateTime now = DateTime.now();
    String _timeStamp = DateFormat('yyyyMMddHHmmss').format(now);
    timeStamp = _timeStamp;
  }

  // saving data to shared preference
  Future saveDataToSP() async {
    SharedPreferences sharedPreferences = await SharedPreferences.getInstance();
    await sharedPreferences.setString("name", _name!);
    await sharedPreferences.setString("email", _email!);
    await sharedPreferences.setString("image_url", _imageUrl!);
    await sharedPreferences.setString("uid", _uid!);
  }

  // getting data from shared preference
  Future getDataFromSP() async {
    final SharedPreferences sp = await SharedPreferences.getInstance();
    _name = sp.getString("name");
    _email = sp.getString("email");
    _uid = sp.getString("uid");
    _imageUrl = sp.getString("image_url");

    notifyListeners();
  }

  Future<void> checkSignInUser() async {
    final SharedPreferences ss = await SharedPreferences.getInstance();
    _isSignedIn = ss.getBool("signed_in") ?? false;
    notifyListeners();
  }

  // functions realted to guest user
  Future setGuestUser() async {
    final SharedPreferences sp = await SharedPreferences.getInstance();
    await sp.setBool("guest_user", true);
    _guestUser = true;
    notifyListeners();
  }

  Future<void> checkGuestUser() async {
    final SharedPreferences sp = await SharedPreferences.getInstance();
    _guestUser = sp.getBool("guest_user") ?? false;
    notifyListeners();
  }

  Future guestSignOut() async {
    final SharedPreferences sp = await SharedPreferences.getInstance();
    await sp.setBool("guest_user", false);
    _guestUser = false;
    notifyListeners();
  }

  // getting total user count
  Future<int> getTotalUserCount() async {
    const String fieldName = 'count';
    final DocumentReference ref =
        _firebaseFirestore.collection("item_count").doc("users_count");
    DocumentSnapshot snap = await ref.get();
    if (snap.exists == true) {
      int itemCount = snap[fieldName] ?? 0;
      return itemCount;
    } else {
      await ref.set({fieldName: 0});
      return 0;
    }
  }

  // adding current user to count
  Future increaseUserCount() async {
    await getTotalUserCount().then((int docCount) async {
      await _firebaseFirestore
          .collection("item_count")
          .doc("users_count")
          .update({"count": docCount + 1});
    });
  }
}
