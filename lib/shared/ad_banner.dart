import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../services/ads/ad_service.dart';

/// Banner fixo no rodapé. Some sozinho enquanto não há anúncio carregado.
class AdBanner extends StatefulWidget {
  const AdBanner({super.key});

  @override
  State<AdBanner> createState() => _AdBannerState();
}

class _AdBannerState extends State<AdBanner> {
  BannerAd? _ad;
  bool _loaded = false;
  Worker? _worker;
  Timer? _retry;

  @override
  void initState() {
    super.initState();
    final service = Get.find<AdService>();
    if (service.ready.value) {
      _load();
    } else {
      _worker = once(service.ready, (ready) {
        if (ready && mounted) _load();
      });
    }
  }

  void _load() {
    final ad = BannerAd(
      size: AdSize.banner,
      adUnitId: AdIds.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          if (mounted) setState(() => _loaded = true);
        },
        onAdFailedToLoad: (ad, _) {
          ad.dispose();
          if (_ad == ad) _ad = null;
          // Sem rede ou sem anúncio no momento: tenta de novo mais tarde.
          _retry?.cancel();
          _retry = Timer(const Duration(seconds: 60), () {
            if (mounted && !_loaded) _load();
          });
        },
      ),
    );
    _ad = ad;
    ad.load();
  }

  @override
  void dispose() {
    _worker?.dispose();
    _retry?.cancel();
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ad = _ad;
    if (!_loaded || ad == null) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surface,
      child: SafeArea(
        top: false,
        child: SizedBox(
          width: double.infinity,
          height: ad.size.height.toDouble(),
          child: Center(
            child: SizedBox(
              width: ad.size.width.toDouble(),
              child: AdWidget(ad: ad),
            ),
          ),
        ),
      ),
    );
  }
}
