import 'dart:async';

import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/theme_controller.dart';
import '../../data/repositories/settings_repository.dart';
import '../../services/library/folder_chooser.dart';
import '../../services/library/library_scanner.dart';
import '../../services/library/storage_gateway.dart';

class SettingsController extends GetxController {
  SettingsController(this._settings, this._storage, this._theme, this._scanner)
    : _chooser = FolderChooser(_settings, _storage);

  final SettingsRepository _settings;
  final StorageGateway _storage;
  final ThemeController _theme;
  final LibraryScanner _scanner;
  final FolderChooser _chooser;

  final folders = <LibraryFolder>[].obs;
  final reminder = const ReminderSettings().obs;
  final scanning = false.obs;
  final done = 0.obs;
  final total = 0.obs;
  StreamSubscription<Map<String, String>>? _subscription;

  AppThemeMode get themeMode => _theme.mode.value;

  @override
  void onInit() {
    super.onInit();
    _subscription = _settings.watch().listen((values) {
      folders.assignAll(SettingsRepository.foldersFrom(values));
      reminder.value = ReminderSettings.from(values);
    });
  }

  Future<void> changeTheme(AppThemeMode value) => _theme.change(value);

  /// Permissão para notificar. Na primeira vez abre o pedido do Android; se ele foi
  /// negado, das próximas leva aos ajustes do app no celular para o usuário liberar.
  Future<bool> allowNotifications() async {
    if (await Permission.notification.isGranted) return true;
    final asked = await _settings.get('notificationAsked') == '1';
    if (!asked) {
      await _settings.set('notificationAsked', '1');
      if (await Permission.notification.request().isGranted) return true;
      return false;
    }
    await openAppSettings();
    return false;
  }

  Future<void> saveReminder(ReminderSettings value) => _settings.setReminder(value);

  Future<void> chooseFolder() async {
    if (scanning.value) return;
    if (await _chooser.choose() != null) await scan();
  }

  /// Tira a pasta da lista e varre de novo com as que sobraram: livros que não estão
  /// em nenhuma delas saem da estante e ficam no Histórico, com notas e horas guardadas.
  Future<void> removeFolder(LibraryFolder folder) async {
    if (scanning.value) return;
    await _settings.removeFolder(folder.uri);
    await scan(removal: true);
  }

  /// Varre todas as pastas da lista e mostra o andamento.
  Future<void> scan({bool removal = false}) async {
    if (scanning.value) return;
    final current = await _settings.folders();
    if (current.isEmpty && !removal) return;
    final uris = [for (final f in current) f.uri];
    if (uris.any((uri) => uri.startsWith('/')) && !removal && !await _storage.hasDeviceAccess()) {
      if (!await _storage.requestDeviceAccess()) return;
    }
    scanning.value = true;
    done.value = 0;
    total.value = 0;
    try {
      await _scanner.scan(
        uris,
        onProgress: (d, t) {
          done.value = d;
          total.value = t;
        },
      );
    } catch (_) {
      // A lista de pastas continua a mesma; o usuário pode varrer de novo.
    } finally {
      scanning.value = false;
    }
  }

  @override
  void onClose() {
    _subscription?.cancel();
    super.onClose();
  }
}
