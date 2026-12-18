import 'package:get/get.dart';

import '../../data/repositories/settings_repository.dart';
import 'app_theme.dart';

/// Tema escolhido nas Configurações; vale para o app todo.
class ThemeController extends GetxController {
  ThemeController(this._settings);

  final SettingsRepository _settings;
  final mode = AppThemeMode.light.obs;

  Future<void> load() async => mode.value = AppThemeMode.fromName(await _settings.get('appTheme'));

  Future<void> change(AppThemeMode value) async {
    mode.value = value;
    await _settings.set('appTheme', value.name);
  }
}
