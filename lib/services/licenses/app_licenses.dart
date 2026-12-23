import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Grupo de um item na tela de licenças. Os pacotes que o Flutter registra sozinho ficam em [libraries].
enum LicenseSection {
  fonts('Fontes'),
  components('Leitura de livros e Android'),
  libraries('Bibliotecas');

  const LicenseSection(this.label);
  final String label;
}

/// Licença de algo que vai no app e o Flutter não lista sozinho: fontes, código nativo,
/// JavaScript do leitor de EPUB e bibliotecas Android.
class BundledLicense {
  const BundledLicense(this.name, this.type, this.asset, {this.section = LicenseSection.components, this.note});

  final String name;

  /// Nome curto da licença, mostrado na lista.
  final String type;
  final String asset;
  final LicenseSection section;

  /// Texto do Lume que vai antes da licença.
  final String? note;
}

const _fonts = LicenseSection.fonts;
const _dir = 'assets/licenses';

const bundledLicenses = [
  BundledLicense('Crimson Pro', 'SIL OFL 1.1', 'assets/google_fonts/OFL-CrimsonPro.txt', section: _fonts),
  BundledLicense('Lato', 'SIL OFL 1.1', 'assets/google_fonts/OFL-Lato.txt', section: _fonts),
  BundledLicense('Source Code Pro', 'SIL OFL 1.1', 'assets/google_fonts/OFL-SourceCodePro.txt', section: _fonts),
  BundledLicense('PDFium', 'BSD, Apache 2.0 e outras', '$_dir/pdfium.txt'),
  BundledLicense('epub.js', 'BSD 2-Clause', '$_dir/epubjs.txt'),
  BundledLicense('JSZip', 'MIT', '$_dir/jszip.txt', note: 'JSZip tem licença dupla; o Lume o usa sob a licença MIT.'),
  BundledLicense('pako', 'MIT', '$_dir/pako.txt'),
  BundledLicense('xmldom', 'MIT', '$_dir/xmldom.txt'),
  BundledLicense('localforage', 'Apache 2.0', '$_dir/localforage.txt'),
  BundledLicense('lie', 'MIT', '$_dir/lie.txt'),
  BundledLicense('immediate', 'MIT', '$_dir/immediate.txt'),
  BundledLicense('lodash', 'MIT', '$_dir/lodash.txt'),
  BundledLicense('event-emitter', 'ISC', '$_dir/event-emitter.txt'),
  BundledLicense('d', 'ISC', '$_dir/d.txt'),
  BundledLicense('es5-ext', 'ISC', '$_dir/es5-ext.txt'),
  BundledLicense('marks-pane', 'MIT', '$_dir/marks-pane.txt'),
  BundledLicense('path-webpack', 'MIT', '$_dir/path-webpack.txt'),
  BundledLicense('base64-arraybuffer', 'MIT', '$_dir/base64-arraybuffer.txt'),
  BundledLicense('jquery.rtl-scroll-type', 'MIT', '$_dir/jquery-rtl-scroll-type.txt'),
  BundledLicense(
    'AndroidX, Kotlin e Google',
    'Apache 2.0',
    '$_dir/apache-2.0.txt',
    note:
        'Bibliotecas Android sob a Apache License 2.0: AndroidX (The Android Open Source Project), '
        'Kotlin e kotlinx.coroutines (JetBrains), Gson, Guava, Error Prone e JSpecify (Google e autores) '
        'e ReLinker (KeepSafe).',
  ),
  BundledLicense('desugar_jdk_libs', 'GPL 2 com Classpath Exception', '$_dir/desugar_jdk_libs.txt'),
];

/// Põe as licenças acima na lista do Flutter. Os textos só são lidos quando a tela é aberta.
void registerBundledLicenses() => LicenseRegistry.addLicense(() async* {
  for (final license in bundledLicenses) {
    final text = await rootBundle.loadString(license.asset);
    final note = license.note;
    yield LicenseEntryWithLineBreaks([license.name], note == null ? text : '$note\n\n$text');
  }
});
