import 'package:get/get.dart';

import '../../app/routes/app_pages.dart';
import '../../data/repositories/settings_repository.dart';
import 'storage_gateway.dart';

/// Escolhe onde o app busca livros e guarda a decisão nas configurações.
/// Usado pelas Configurações.
class FolderChooser {
  FolderChooser(this._settings, this._storage);

  final SettingsRepository _settings;
  final StorageGateway _storage;

  /// Acrescenta a pasta à lista. Devolve o nome da pasta escolhida, ou nulo se o usuário desistiu.
  Future<String?> choose() async {
    // Pede a permissão de acesso aos arquivos; com ela liberada dá para escolher qualquer pasta, inclusive Download;
    // sem ele resta o seletor do Android.
    final folder = await _storage.requestDeviceAccess()
        ? await Get.toNamed<dynamic>(Routes.folderPicker) as StorageEntry?
        : await _storage.pickFolder();
    if (folder == null) return null;
    await _settings.addFolder(folder.uri, folder.name);
    return folder.name;
  }
}
