import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:gal/gal.dart';
import 'package:get/get.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../data/database/database.dart';
import '../../data/repositories/book_repository.dart';
import '../../data/repositories/reading_repository.dart';

class ShareBookController extends GetxController {
  ShareBookController(this.bookId, this._books, this._reading);

  final String bookId;
  final BookRepository _books;
  final ReadingRepository _reading;

  final book = Rxn<Book>();
  final secondsRead = 0.obs;

  /// Estilo do card (Claro ou Noturno), independente do tema do app.
  final dark = false.obs;
  final busy = false.obs;
  final feedback = RxnString();

  /// Marca o card que vira imagem.
  final cardKey = GlobalKey();

  @override
  void onInit() {
    super.onInit();
    _load();
  }

  Future<void> _load() async {
    final value = await _books.find(bookId);
    if (value == null) return;
    secondsRead.value = await _reading.secondsOfBook(bookId);
    book.value = value;
  }

  Future<Uint8List?> _render() async {
    final boundary = cardKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) return null;
    final image = await boundary.toImage(pixelRatio: 3);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      return data?.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  }

  String get _fileName => 'lume-${bookId.substring(0, 8)}.png';

  Future<void> share() => _run(() async {
    final bytes = await _render();
    if (bytes == null) throw StateError('sem imagem');
    final dir = await getTemporaryDirectory();
    final file = File(p.join(dir.path, _fileName));
    await file.writeAsBytes(bytes, flush: true);
    await SharePlus.instance.share(ShareParams(files: [XFile(file.path, mimeType: 'image/png')]));
  }, error: 'Não foi possível compartilhar a imagem.');

  Future<void> save() => _run(() async {
    final bytes = await _render();
    if (bytes == null) throw StateError('sem imagem');
    // Até o Android 10 salvar no álbum exige permissão; nos mais novos isto não pergunta nada.
    if (!await Gal.requestPermission(toAlbum: true)) throw StateError('sem permissão');
    await Gal.putImageBytes(bytes, album: 'Lume', name: _fileName.replaceFirst('.png', ''));
    feedback.value = 'Imagem salva na galeria.';
  }, error: 'Não foi possível salvar a imagem. Verifique a permissão de fotos.');

  Future<void> _run(Future<void> Function() action, {required String error}) async {
    if (busy.value) return;
    busy.value = true;
    feedback.value = null;
    try {
      await action();
    } catch (_) {
      feedback.value = error;
    } finally {
      busy.value = false;
    }
  }
}
