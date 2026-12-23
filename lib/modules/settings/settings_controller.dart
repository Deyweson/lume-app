import 'dart:async';

import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../app/routes/app_pages.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/theme_controller.dart';
import '../../data/repositories/settings_repository.dart';
import '../../services/library/folder_chooser.dart';
import '../../services/library/library_scanner.dart';
import '../../services/library/manual_book.dart';
import '../../services/library/scan_progress.dart';
import '../../services/library/storage_gateway.dart';

class SettingsController extends GetxController {
  SettingsController(this._settings, this._storage, this._theme, this._scanner, this._progress)
    : _chooser = FolderChooser(_settings, _storage);

  final SettingsRepository _settings;
  final StorageGateway _storage;
  final ThemeController _theme;
  final LibraryScanner _scanner;
  final ScanProgress _progress;
  final FolderChooser _chooser;

  final folders = <LibraryFolder>[].obs;
  final reminder = const ReminderSettings().obs;
  final dailyMinutes = SettingsRepository.defaultDailyMinutes.obs;
  final annualBooks = SettingsRepository.defaultAnnualBooks.obs;
  RxBool get scanning => _progress.running;
  RxInt get done => _progress.done;
  RxInt get total => _progress.total;
  StreamSubscription<Map<String, String>>? _subscription;

  /// Cobre o intervalo entre o toque e o início da varredura, quando [scanning] ainda é falso.
  bool _busy = false;

  AppThemeMode get themeMode => _theme.mode.value;

  @override
  void onInit() {
    super.onInit();
    _subscription = _settings.watch().listen((values) {
      folders.assignAll(SettingsRepository.foldersFrom(values));
      reminder.value = ReminderSettings.from(values);
      dailyMinutes.value = int.tryParse(values['dailyMinutes'] ?? '') ?? SettingsRepository.defaultDailyMinutes;
      annualBooks.value = int.tryParse(values['annualBooks'] ?? '') ?? SettingsRepository.defaultAnnualBooks;
    });
  }

  /// Abre o Manual Lume. Se a pessoa o excluiu da biblioteca, abre mesmo assim, sem recolocá-lo lá.
  Future<void> openManual() async => Get.toNamed(Routes.reader, arguments: await Get.find<ManualService>().idToOpen());

  void openLicenses() => Get.toNamed(Routes.licenses);

  // O valor muda na hora: toques seguidos não partem do número antigo enquanto o banco grava.
  void changeDaily(int delta) {
    dailyMinutes.value = (dailyMinutes.value + delta).clamp(5, 600);
    _settings.setDailyMinutes(dailyMinutes.value);
  }

  void changeAnnual(int delta) {
    annualBooks.value = (annualBooks.value + delta).clamp(1, 500);
    _settings.setAnnualBooks(annualBooks.value);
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

  Future<void> chooseFolder() => _exclusive(() async {
    if (await _chooser.choose() != null) await _scan();
  });

  /// Tira a pasta da lista e varre de novo com as que sobraram: livros que não estão
  /// em nenhuma delas saem da estante e ficam no Histórico, com notas e horas guardadas.
  Future<void> removeFolder(LibraryFolder folder) => _exclusive(() async {
    await _settings.removeFolder(folder.uri);
    await _scan(removal: true);
  });

  /// Varre todas as pastas da lista e mostra o andamento.
  Future<void> scan() => _exclusive(_scan);

  /// Uma ação de pastas por vez: toque duplo não abre dois seletores nem duas varreduras.
  Future<void> _exclusive(Future<void> Function() action) async {
    if (_busy || scanning.value) return;
    _busy = true;
    try {
      await action();
    } finally {
      _busy = false;
    }
  }

  Future<void> _scan({bool removal = false}) async {
    final current = await _settings.folders();
    if (current.isEmpty && !removal) return;
    final uris = [for (final f in current) f.uri];
    if (uris.any((uri) => uri.startsWith('/')) && !removal && !await _storage.hasDeviceAccess()) {
      if (!await _storage.requestDeviceAccess()) return;
    }
    _progress.start();
    try {
      await _scanner.scan(uris, onProgress: _progress.update);
    } catch (_) {
      // A lista de pastas continua a mesma; o usuário pode varrer de novo.
    } finally {
      _progress.finish();
    }
  }

  @override
  void onClose() {
    _subscription?.cancel();
    super.onClose();
  }
}
