// AdMob reklamları (deneme-reklam dalı): ekranın altında banner, isteğe bağlı ödüllü reklam.
// Avrupa/İngiltere kullanıcıları için Google'ın onay formu (UMP) önce gösterilir.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../logic/monetization_config.dart';
import '../logic/premium.dart';

class Ads {
  static bool ready = false;
  static final readyNotifier = ValueNotifier<bool>(false);
  static bool get available => ready;

  /// Onay formunu (gerekirse) gösterir ve reklam SDK'sını başlatır. Hata olursa reklamsız devam edilir.
  static Future<void> init() async {
    return; // DENEME A: paket var ama hiç başlatılmıyor (çökme paketin varlığından mı?)
    // ignore: dead_code
    try {
      final done = Completer<void>();
      ConsentInformation.instance.requestConsentInfoUpdate(
        ConsentRequestParameters(),
        () {
          ConsentForm.loadAndShowConsentFormIfRequired((_) {
            if (!done.isCompleted) done.complete();
          });
        },
        (_) {
          if (!done.isCompleted) done.complete();
        },
      );
      await done.future.timeout(const Duration(seconds: 15), onTimeout: () {});
      if (!await ConsentInformation.instance.canRequestAds()) return;
      await MobileAds.instance.initialize();
      ready = true;
      readyNotifier.value = true;
    } catch (_) {
      ready = false;
    }
  }

  /// Ödüllü reklamı yükleyip gösterir. Kullanıcı ödülü kazanırsa true döner.
  static Future<bool> showRewarded() async {
    if (!ready) return false;
    final result = Completer<bool>();
    var earned = false;
    RewardedAd.load(
      adUnitId: MonetConfig.rewardedId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          ad.fullScreenContentCallback = FullScreenContentCallback(
            onAdDismissedFullScreenContent: (ad) {
              ad.dispose();
              if (!result.isCompleted) result.complete(earned);
            },
            onAdFailedToShowFullScreenContent: (ad, _) {
              ad.dispose();
              if (!result.isCompleted) result.complete(false);
            },
          );
          ad.show(onUserEarnedReward: (_, __) => earned = true);
        },
        onAdFailedToLoad: (_) {
          if (!result.isCompleted) result.complete(false);
        },
      ),
    );
    return result.future.timeout(const Duration(minutes: 3), onTimeout: () => earned);
  }
}

/// Ekranın altındaki banner. Premium kullanıcıya ve reklam hazır değilken hiç yer kaplamaz.
class BannerAdSlot extends StatefulWidget {
  const BannerAdSlot({super.key});

  @override
  State<BannerAdSlot> createState() => _BannerAdSlotState();
}

class _BannerAdSlotState extends State<BannerAdSlot> {
  BannerAd? _ad;
  bool _loaded = false;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    Ads.readyNotifier.addListener(_maybeLoad);
    Premium.instance.addListener(_onPremium);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _maybeLoad();
  }

  void _onPremium() {
    if (Premium.instance.isPremium) {
      _ad?.dispose();
      _ad = null;
      _loaded = false;
    }
    if (mounted) setState(() {});
  }

  Future<void> _maybeLoad() async {
    if (!Ads.ready || _loading || _ad != null || Premium.instance.isPremium || !mounted) return;
    _loading = true;
    final width = MediaQuery.of(context).size.width.truncate();
    final size = await AdSize.getCurrentOrientationAnchoredAdaptiveBannerAdSize(width) ?? AdSize.banner;
    if (!mounted) return;
    _ad = BannerAd(
      adUnitId: MonetConfig.bannerId,
      size: size,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          if (mounted) setState(() => _loaded = true);
        },
        onAdFailedToLoad: (ad, _) {
          ad.dispose();
          _ad = null;
          _loading = false;
        },
      ),
    )..load();
  }

  @override
  void dispose() {
    Ads.readyNotifier.removeListener(_maybeLoad);
    Premium.instance.removeListener(_onPremium);
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ad = _ad;
    if (Premium.instance.isPremium || ad == null || !_loaded) return const SizedBox.shrink();
    return SafeArea(
      top: false,
      child: SizedBox(
        width: ad.size.width.toDouble(),
        height: ad.size.height.toDouble(),
        child: AdWidget(ad: ad),
      ),
    );
  }
}
