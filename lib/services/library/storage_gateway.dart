import 'dart:io';

import 'package:permission_handler/permission_handler.dart';
import 'package:saf_stream/saf_stream.dart';
import 'package:saf_util/saf_util.dart';

class StorageEntry {
  const StorageEntry({required this.uri, required this.name, required this.isDir, this.size = 0, this.modifiedAt = 0});

  final String uri;
  final String name;
  final bool isDir;
  final int size;
  final int modifiedAt;
}

/// Acesso aos arquivos: uma pasta escolhida (URI "content://") ou o aparelho
/// inteiro (caminhos que começam com "/").
abstract class StorageGateway {
  static const deviceRoot = '/storage/emulated/0';

  /// Se o app tem a permissão de acesso a todos os arquivos.
  Future<bool> hasDeviceAccess();

  /// Pede a permissão; no Android 11+ abre a tela de ajustes do sistema.
  Future<bool> requestDeviceAccess();

  Future<StorageEntry?> pickFolder();
  Future<List<StorageEntry>> list(String uri);
  Future<bool> exists(String uri);
  Future<void> copyToFile(String uri, String path);
}

class NoStorageAccess implements Exception {}

/// Listagem direta pelo caminho, quando há acesso ao aparelho inteiro.
class PathStorage {
  PathStorage({this.root = StorageGateway.deviceRoot});

  final String root;

  Future<List<StorageEntry>> list(String path) async {
    final entries = <StorageEntry>[];
    await for (final entity in Directory(path).list(followLinks: false)) {
      final name = entity.uri.pathSegments.lastWhere((s) => s.isNotEmpty);
      // "Android" guarda dados de outros apps e não pode ser lida.
      if (path == root && name == 'Android') continue;
      if (entity is Directory) {
        entries.add(StorageEntry(uri: entity.path, name: name, isDir: true));
      } else if (entity is File) {
        final stat = await entity.stat();
        entries.add(
          StorageEntry(
            uri: entity.path,
            name: name,
            isDir: false,
            size: stat.size,
            modifiedAt: stat.modified.millisecondsSinceEpoch,
          ),
        );
      }
    }
    return entries;
  }
}

/// Uma pasta usa o Storage Access Framework do Android, sem permissão extra;
/// a busca no aparelho inteiro usa a permissão de acesso a todos os arquivos.
class AndroidStorageGateway implements StorageGateway {
  final _util = SafUtil();
  final _stream = SafStream();
  final _paths = PathStorage();

  static bool _isPath(String uri) => uri.startsWith('/');

  @override
  Future<bool> hasDeviceAccess() async =>
      await Permission.manageExternalStorage.isGranted || await Permission.storage.isGranted;

  @override
  Future<bool> requestDeviceAccess() async {
    final status = await Permission.manageExternalStorage.request();
    if (status.isGranted) return true;
    // Até o Android 10 não existe o acesso a todos os arquivos.
    return status.isRestricted && (await Permission.storage.request()).isGranted;
  }

  @override
  Future<StorageEntry?> pickFolder() async {
    final folder = await _util.pickDirectory(persistablePermission: true, writePermission: false);
    return folder == null ? null : StorageEntry(uri: folder.uri, name: folder.name, isDir: true);
  }

  @override
  Future<List<StorageEntry>> list(String uri) async {
    if (_isPath(uri)) {
      // Sem a permissão a lista viria incompleta e os livros pareceriam apagados.
      if (!await hasDeviceAccess()) throw NoStorageAccess();
      return _paths.list(uri);
    }
    return [
      for (final file in await _util.list(uri))
        StorageEntry(
          uri: file.uri,
          name: file.name,
          isDir: file.isDir,
          size: file.length,
          modifiedAt: file.lastModified,
        ),
    ];
  }

  @override
  Future<bool> exists(String uri) async {
    if (!_isPath(uri)) return _util.exists(uri, false);
    if (!await hasDeviceAccess()) throw NoStorageAccess();
    return File(uri).exists();
  }

  @override
  Future<void> copyToFile(String uri, String path) async {
    if (_isPath(uri)) {
      await File(uri).copy(path);
    } else {
      await _stream.copyToLocalFile(uri, path);
    }
  }
}
