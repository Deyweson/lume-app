import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:get/get.dart';

import 'routes/app_pages.dart';
import 'theme/app_theme.dart';
import 'theme/theme_controller.dart';

class LumeApp extends StatelessWidget {
  const LumeApp({super.key});

  @override
  Widget build(BuildContext context) => Obx(
    () => GetMaterialApp(
      title: 'Lume: Leitor de EPUB e PDF',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.forMode(Get.find<ThemeController>().mode.value),
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      // Transição curta: telas com muitas capas ficam prontas antes de a animação acabar.
      defaultTransition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 180),
      initialRoute: Routes.home,
      getPages: AppPages.pages,
    ),
  );
}
