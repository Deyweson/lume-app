import 'package:get/get.dart';

import '../../services/library/storage_gateway.dart';

/// Seletor de pastas próprio: o seletor do Android não deixa escolher a pasta
/// Download nem a raiz do aparelho.
class FolderPickerController extends GetxController {
  FolderPickerController(this._storage);

  final StorageGateway _storage;

  static const root = StorageGateway.deviceRoot;

  final path = root.obs;
  final folders = <StorageEntry>[].obs;
  final bookCount = 0.obs;
  final loading = false.obs;
  final failed = false.obs;

  bool get atRoot => path.value == root;
  String get name => atRoot ? 'Armazenamento interno' : path.value.split('/').last;

  @override
  void onInit() {
    super.onInit();
    open(root);
  }

  Future<void> open(String folder) async {
    path.value = folder;
    loading.value = true;
    failed.value = false;
    folders.clear();
    bookCount.value = 0;
    try {
      final entries = await _storage.list(folder);
      // O usuário pode ter trocado de pasta enquanto esta era lida.
      if (path.value != folder) return;
      folders.assignAll(
        entries.where((e) => e.isDir && !e.name.startsWith('.')).toList()
          ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase())),
      );
      bookCount.value = entries.where((e) {
        final file = e.name.toLowerCase();
        return !e.isDir &&
            (file.endsWith('.epub') || file.endsWith('.pdf') || file.endsWith('.cbz') || file.endsWith('.cbr'));
      }).length;
    } catch (_) {
      if (path.value == folder) failed.value = true;
    }
    if (path.value == folder) loading.value = false;
  }

  Future<void> up() => open(path.value.substring(0, path.value.lastIndexOf('/')));

  void choose() => Get.back(
    result: StorageEntry(uri: path.value, name: name, isDir: true),
  );
}
