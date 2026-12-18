import 'dart:io';
import 'dart:typed_data';

import 'package:livro_app/services/library/storage_gateway.dart';

/// Pasta em memória. As chaves são caminhos relativos ("sub/livro.epub").
class FakeStorage implements StorageGateway {
  final files = <String, ({Uint8List bytes, int modifiedAt})>{};
  final brokenFolders = <String>{};

  void put(String path, Uint8List bytes, {int modifiedAt = 1}) => files[path] = (bytes: bytes, modifiedAt: modifiedAt);

  bool access = true;

  @override
  Future<bool> hasDeviceAccess() async => access;

  @override
  Future<bool> requestDeviceAccess() async => access;

  @override
  Future<StorageEntry?> pickFolder() async => const StorageEntry(uri: '', name: 'Livros', isDir: true);

  @override
  Future<List<StorageEntry>> list(String uri) async {
    if (brokenFolders.contains(uri)) throw const FileSystemException('sem acesso');
    final prefix = uri.isEmpty ? '' : '$uri/';
    final entries = <String, StorageEntry>{};
    for (final MapEntry(key: path, value: file) in files.entries) {
      if (!path.startsWith(prefix)) continue;
      final parts = path.substring(prefix.length).split('/');
      final child = '$prefix${parts.first}';
      entries[child] = StorageEntry(
        uri: child,
        name: parts.first,
        isDir: parts.length > 1,
        size: parts.length > 1 ? 0 : file.bytes.length,
        modifiedAt: file.modifiedAt,
      );
    }
    return entries.values.toList();
  }

  @override
  Future<bool> exists(String uri) async {
    if (!access) throw NoStorageAccess();
    return files.containsKey(uri);
  }

  @override
  Future<void> copyToFile(String uri, String path) async => File(path).writeAsBytes(files[uri]!.bytes);
}
