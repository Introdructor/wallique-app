import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:walpixapp/models/config_file.dart';

class AdsBloc extends ChangeNotifier {
  @override
  void dispose() {
    disposeAdMobAds();

    super.dispose();
  }

  bool _admobAdLoaded = false;
  bool get admobAdLoaded => _admobAdLoaded;

  InterstitialAd? interstitialAdAdmob;

  void createAdmobInterstitialAd() {
    InterstitialAd.load(
        adUnitId: Config().admobInterstitialADID,
        request: const AdRequest(),
        adLoadCallback: InterstitialAdLoadCallback(
          onAdLoaded: (InterstitialAd ad) {
            interstitialAdAdmob = ad;
            _admobAdLoaded = true;
            notifyListeners();
          },
          onAdFailedToLoad: (LoadAdError error) {
            interstitialAdAdmob = null;
            _admobAdLoaded = false;
            notifyListeners();
            loadAdmobInterstitialAd();
          },
        ));
  }

