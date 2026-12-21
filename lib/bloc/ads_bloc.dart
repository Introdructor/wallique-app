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

  void showInterstitialAdAdmob() {
    if (interstitialAdAdmob != null) {
      interstitialAdAdmob!.fullScreenContentCallback =
          FullScreenContentCallback(
        onAdDismissedFullScreenContent: (InterstitialAd ad) {
          ad.dispose();
          interstitialAdAdmob = null;
          _admobAdLoaded = false;
          notifyListeners();
          loadAdmobInterstitialAd();
        },
        onAdFailedToShowFullScreenContent: (InterstitialAd ad, AdError error) {
          ad.dispose();
          interstitialAdAdmob = null;
          _admobAdLoaded = false;
          notifyListeners();
          loadAdmobInterstitialAd();
        },
      );
      interstitialAdAdmob!.show();
      interstitialAdAdmob = null;
      notifyListeners();
    }
  }

  Future loadAdmobInterstitialAd() async {
    if (_admobAdLoaded == false) {
      createAdmobInterstitialAd();
    }
  }

  Future disposeAdMobAds() async {
    interstitialAdAdmob?.dispose();
    notifyListeners();
  }
}
