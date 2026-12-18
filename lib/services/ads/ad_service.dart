import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// IDs do AdMob. No app publicado (release) usa o bloco de banner do Lume; em
/// debug usa o anúncio de teste do Google, para que cliques durante o
/// desenvolvimento não coloquem a conta em risco.
abstract class AdIds {
  static const _testBanner = 'ca-app-pub-3940256099942544/6300978111';
  static const _lumeBanner = 'ca-app-pub-7680151890349632/7274274065';

  static const banner = kReleaseMode ? _lumeBanner : _testBanner;
}

/// Inicia o AdMob depois de pedir o consentimento (LGPD/GDPR) quando necessário.
class AdService extends GetxService {
  /// Verdadeiro quando já é permitido pedir anúncios.
  final ready = false.obs;

  Future<void> start() async {
    try {
      await _gatherConsent();
      if (!await ConsentInformation.instance.canRequestAds()) return;
      await MobileAds.instance.initialize();
      ready.value = true;
    } catch (error) {
      // Anúncio nunca pode impedir o uso do app.
      debugPrint('AdMob indisponível: $error');
    }
  }

  Future<void> _gatherConsent() {
    final completer = Completer<void>();
    void finish() {
      if (!completer.isCompleted) completer.complete();
    }

    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () => ConsentForm.loadAndShowConsentFormIfRequired((_) => finish()),
      (_) => finish(),
    );
    return completer.future;
  }
}
