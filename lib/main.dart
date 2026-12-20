import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:pdfrx/pdfrx.dart';

import 'app/app.dart';
import 'app/bindings/initial_binding.dart';
import 'services/ads/ad_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Capas pequenas (JPEG de 240 px): cabem centenas na memória, sem decodificar de novo ao rolar.
  PaintingBinding.instance.imageCache
    ..maximumSize = 1000
    ..maximumSizeBytes = 250 << 20;
  // A splash é só a nativa (ícone do Lume sobre o laranja). Ela fica na tela
  // até o primeiro frame do Flutter, então não desenhamos outra splash por
  // cima — era isso que fazia o livro "piscar" grande antes do app abrir.
  await Future.wait([
    pdfrxFlutterInitialize(),
    InitialBinding.register(),
  ]);
  runApp(const LumeApp());
  // O consentimento e os anúncios carregam depois, sem atrasar o app.
  unawaited(Get.find<AdService>().start());
}
