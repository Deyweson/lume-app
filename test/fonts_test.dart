import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:livro_app/app/theme/app_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('todas as fontes do tema vêm nos assets, sem baixar nada', () async {
    GoogleFonts.config.allowRuntimeFetching = false;
    AppTheme.light;
    // Mesmo peso de AppTheme.mono, que precisa de um BuildContext.
    GoogleFonts.sourceCodePro(fontWeight: FontWeight.w500);
    await GoogleFonts.pendingFonts();
  });
}
