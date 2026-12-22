import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pdfrx/pdfrx.dart';

import 'app/app.dart';
import 'app/bindings/initial_binding.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // As fontes vêm nos assets: o app não usa a internet.
  GoogleFonts.config.allowRuntimeFetching = false;
  LicenseRegistry.addLicense(_fontLicenses);
  // Capas pequenas (JPEG de 240 px): cabem centenas na memória, sem decodificar de novo ao rolar.
  PaintingBinding.instance.imageCache
    ..maximumSize = 1000
    ..maximumSizeBytes = 250 << 20;
  // A splash é só a nativa (ícone do Lume sobre o laranja). Ela fica na tela
  // até o primeiro frame do Flutter, então não desenhamos outra splash por
  // cima — era isso que fazia o livro "piscar" grande antes do app abrir.
  await Future.wait([pdfrxFlutterInitialize(), InitialBinding.register()]);
  runApp(const LumeApp());
}

Stream<LicenseEntry> _fontLicenses() async* {
  for (final family in ['CrimsonPro', 'Lato', 'SourceCodePro']) {
    yield LicenseEntryWithLineBreaks([family], await rootBundle.loadString('assets/google_fonts/OFL-$family.txt'));
  }
}
