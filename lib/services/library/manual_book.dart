import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

import '../../data/database/database.dart';
import '../../data/repositories/book_repository.dart';
import '../../data/repositories/settings_repository.dart';
import 'book_metadata.dart';
import 'cover_thumbnail.dart';

/// Dados do Manual Lume, o PDF que já vem dentro do app.
abstract class ManualBook {
  /// Identifica o manual na biblioteca (não depende do conteúdo do arquivo).
  static const fingerprint = 'lume-manual';

  /// Id usado quando o manual é aberto pelos Ajustes sem estar na biblioteca.
  static const virtualId = 'lume-manual-fora-da-biblioteca';

  static const assetPath = 'assets/manual/manual-lume.pdf';
  static const title = 'Manual Lume';
  static const author = 'Lume';

  /// Livro só na memória: não existe no banco, então não tem progresso, tempo nem nota salvos.
  static Book virtual() {
    final now = DateTime.now();
    return Book(
      id: virtualId,
      fingerprint: fingerprint,
      title: title,
      author: author,
      format: BookFormat.pdf,
      coverPath: null,
      status: ReadingStatus.none,
      rating: null,
      review: null,
      startedOn: null,
      finishedOn: null,
      progress: 0,
      position: null,
      currentPage: null,
      pageCount: null,
      epubLocations: null,
      fileMissing: false,
      createdAt: now,
      updatedAt: now,
      lastOpenedAt: null,
    );
  }
}

/// Guarda o manual no aparelho e o coloca na biblioteca na primeira vez que o app abre.
/// Se a pessoa excluir o livro, ele não volta, mas segue disponível pelos Ajustes.
class ManualService {
  ManualService({required this.books, required this.settings, required this.dir, AssetBundle? bundle})
    : _bundle = bundle ?? rootBundle;

  static const _seededKey = 'manualSeeded';

  final BookRepository books;
  final SettingsRepository settings;

  /// Pasta própria do manual (fora do cache, que pode ser limpo, e da pasta dos livros do usuário).
  final Directory dir;
  final AssetBundle _bundle;

  Future<File>? _copying;

  /// O PDF do manual como arquivo local, copiado do app (sem download).
  /// Pedidos simultâneos esperam a mesma cópia.
  Future<File> file() => _copying ??= _copy().whenComplete(() {
    _copying = null;
  });

  Future<File> _copy() async {
    final data = await _bundle.load(ManualBook.assetPath);
    final target = File(p.join(dir.path, 'manual-lume.pdf'));
    if (!await target.exists() || await target.length() != data.lengthInBytes) {
      await dir.create(recursive: true);
      final partial = File('${target.path}.part');
      await partial.writeAsBytes(data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes), flush: true);
      await partial.rename(target.path);
    }
    return target;
  }

  /// Adiciona o manual à biblioteca uma única vez; depois disso a decisão de mantê-lo ou excluí-lo é da pessoa.
  Future<void> seed({required Directory coversDir}) async {
    if (await settings.get(_seededKey) == '1') return;
    final ignored = (await books.ignored()).fingerprints.contains(ManualBook.fingerprint);
    if (!ignored && await books.findByFingerprint(ManualBook.fingerprint) == null) {
      final book = await books.create(
        fingerprint: ManualBook.fingerprint,
        title: ManualBook.title,
        author: ManualBook.author,
        format: BookFormat.pdf,
      );
      try {
        final cover = await renderPdfCover((await file()).path);
        if (cover != null) {
          await coversDir.create(recursive: true);
          final small = await shrinkCover(cover);
          final saved = File(p.join(coversDir.path, '${book.id}.jpg'));
          await saved.writeAsBytes(small);
          await books.setCover(book.id, saved.path);
        }
      } catch (_) {
        // Sem capa, a estante mostra o título.
      }
    }
    await settings.set(_seededKey, '1');
  }

  /// Id para abrir o manual: o livro da biblioteca, se ainda existir, ou o manual avulso.
  Future<String> idToOpen() async =>
      (await books.findByFingerprint(ManualBook.fingerprint))?.id ?? ManualBook.virtualId;
}
