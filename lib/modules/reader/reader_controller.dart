import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_epub_viewer/flutter_epub_viewer.dart';
import 'package:get/get.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:uuid/uuid.dart';

import '../../data/database/database.dart';
import '../../data/repositories/book_repository.dart';
import '../../data/repositories/reading_repository.dart';
import '../../data/repositories/settings_repository.dart';
import '../../services/library/book_file_store.dart';
import '../../services/library/comic_archive.dart';
import '../../services/library/manual_book.dart';
import '../../services/reading/reading_timer.dart';
import 'reader_theme.dart';

class ReaderController extends GetxController {
  ReaderController(this.bookId, this._books, this._reading, this._fileStore, this._settings);

  final String bookId;
  final BookRepository _books;
  final ReadingRepository _reading;
  final BookFileStore _fileStore;
  final SettingsRepository _settings;

  static const minFontSize = 12;
  static const maxFontSize = 30;

  final theme = ReaderTheme.light.obs;
  final fontSize = 17.obs;
  final chapters = <Chapter>[].obs;

  Offset? _touchStart;
  DateTime? _touchStartedAt;

  final book = Rxn<Book>();
  final file = Rxn<File>();
  final error = RxnString();
  final progress = 0.0.obs;
  final page = RxnInt();
  final pageCount = RxnInt();
  final position = RxnString();
  final hasSelection = false.obs;

  /// Interface (barra de cima e controles) escondida; fica só a página e a porcentagem.
  final chromeHidden = false.obs;

  /// PDF ampliado além da página inteira; só então o arrasto move a página.
  final pdfZoomed = false.obs;

  void toggleChrome() => chromeHidden.toggle();

  /// HQ (CBZ/CBR): nomes das páginas em ordem e zoom atual (com zoom o arrasto move a imagem).
  final comicPages = <String>[].obs;
  final comicZoomed = false.obs;
  PageController? comicController;
  final _comicCache = <int, Future<Uint8List>>{};

  final epub = EpubController();
  final pdf = PdfViewerController();

  final timer = ReadingTimer();
  final _sessionIds = <String, String>{};
  Timer? _ticker;
  AppLifecycleListener? _lifecycle;

  bool _epubReady = false;

  /// Manual aberto pelos Ajustes sem estar na biblioteca: nada dele é guardado no banco.
  bool get _standalone => bookId == ManualBook.virtualId;

  @override
  void onInit() {
    super.onInit();
    _open();
  }

  Future<void> _open() async {
    final value = await _books.find(bookId) ?? (_standalone ? ManualBook.virtual() : null);
    if (value == null) return;
    book.value = value;
    position.value = value.position;
    progress.value = value.progress;
    page.value = value.currentPage;
    pageCount.value = value.pageCount;
    theme.value = ReaderTheme.values.asNameMap()[await _settings.get('readerTheme')] ?? ReaderTheme.light;
    fontSize.value = int.tryParse(await _settings.get('fontSize') ?? '') ?? fontSize.value;

    final local = await _fileStore.open(value);
    if (isClosed) return;
    if (local == null) {
      error.value =
          'Não foi possível abrir o arquivo deste livro. Ele pode ter sido apagado ou o app perdeu a permissão. '
          'Seus dados de leitura foram mantidos.';
      return;
    }
    if (!_standalone) await _books.markOpened(bookId);
    if (isClosed) return;
    if (value.format == BookFormat.comic) {
      try {
        final pages = await listComicPages(local.path);
        if (isClosed) return;
        if (pages.isEmpty) throw StateError('sem páginas');
        final start = ((int.tryParse(value.position ?? '') ?? 1) - 1).clamp(0, pages.length - 1);
        comicController = PageController(initialPage: start);
        comicPages.assignAll(pages);
        pageCount.value = pages.length;
        page.value = start + 1;
        progress.value = (start + 1) / pages.length;
      } catch (_) {
        error.value = 'Não foi possível ler as páginas desta HQ. O arquivo pode estar corrompido ou protegido.';
        return;
      }
    }
    file.value = local;
    _startTimer();
  }

  // ----- posição salva -----

  // Cada página virada mexeria no banco e refaria as listas da biblioteca; guarda só a última, depois de uma pausa.
  Timer? _saveTimer;
  Future<void> Function()? _pendingSave;

  void _saveLater(Future<void> Function() save) {
    if (_standalone) return;
    _pendingSave = save;
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(seconds: 1), flushPosition);
  }

  Future<void> flushPosition() async {
    if (_standalone) return;
    _saveTimer?.cancel();
    final save = _pendingSave;
    _pendingSave = null;
    await save?.call();
  }

  // ----- tempo de leitura -----

  void _startTimer() {
    timer.start();
    // Todo toque na tela, inclusive sobre o WebView, conta como interação.
    GestureBinding.instance.pointerRouter.addGlobalRoute(_onPointer);
    _ticker = Timer.periodic(const Duration(seconds: 15), (_) => saveTime());
    _lifecycle = AppLifecycleListener(
      onResume: timer.start,
      onHide: () {
        timer.pause();
        flushPosition();
        saveTime();
      },
    );
  }

  void _onPointer(PointerEvent event) {
    if (event is PointerDownEvent || event is PointerUpEvent) timer.interaction();
  }

  Future<void> saveTime() async {
    if (_standalone) return;
    for (final MapEntry(key: day, value: seconds) in timer.take().entries) {
      await _reading.addTime(
        id: _sessionIds.putIfAbsent(day, const Uuid().v4),
        bookId: bookId,
        day: day,
        startedAt: DateTime.now(),
        seconds: seconds,
      );
    }
  }

  void clearSelection() => hasSelection.value = false;

  void goTo(String target) {
    timer.interaction();
    if (book.value!.format == BookFormat.epub) {
      epub.display(cfi: target);
    } else {
      pdf.goToPage(pageNumber: int.parse(target.split(':').first), duration: Duration.zero);
    }
  }

  // ----- aparência e navegação -----

  Future<void> changeTheme(ReaderTheme value) async {
    theme.value = value;
    if (book.value?.format == BookFormat.epub && _epubReady) {
      await epub.updateTheme(theme: epubTheme);
    } else if (pdf.isReady) {
      pdf.invalidate();
    }
    await _settings.set('readerTheme', value.name);
  }

  Future<void> changeFontSize(int delta) async {
    fontSize.value = (fontSize.value + delta).clamp(minFontSize, maxFontSize);
    if (_epubReady) await epub.setFontSize(fontSize: fontSize.value.toDouble());
    await _settings.set('fontSize', '${fontSize.value}');
  }

  EpubTheme get epubTheme => EpubTheme.custom(
    backgroundDecoration: BoxDecoration(color: theme.value.background),
    foregroundColor: theme.value.foreground,
  );

  void onEpubChapters(List<EpubChapter> value) {
    final result = <Chapter>[];
    void add(List<EpubChapter> items, int depth) {
      for (final item in items) {
        result.add(Chapter(item.title.trim(), depth, () => goTo(item.href)));
        add(item.subitems, depth + 1);
      }
    }

    add(value, 0);
    chapters.assignAll(result);
  }

  Future<void> _loadPdfOutline() async {
    final result = <Chapter>[];
    void add(List<PdfOutlineNode> items, int depth) {
      for (final item in items) {
        result.add(Chapter(item.title.trim(), depth, () => pdf.goToDest(item.dest, duration: Duration.zero)));
        add(item.children, depth + 1);
      }
    }

    add(await pdf.document.loadOutline(), 0);
    chapters.assignAll(result);
  }

  // Toque curto nas bordas do EPUB vira a página; coordenadas vão de 0 a 1.
  void onEpubTouchDown(double x, double y) {
    _touchStart = Offset(x, y);
    _touchStartedAt = DateTime.now();
  }

  void onEpubTouchUp(double x, double y) {
    final start = _touchStart;
    _touchStart = null;
    if (start == null || hasSelection.value) return;
    final held = DateTime.now().difference(_touchStartedAt!);
    if (held > const Duration(milliseconds: 350) || (Offset(x, y) - start).distance > 0.03) return;
    if (x < 0.25) {
      epub.prev();
    } else if (x > 0.75) {
      epub.next();
    } else {
      toggleChrome();
    }
  }

  /// Toque nas bordas do PDF: direita avança, esquerda volta; [x] vai de 0 a 1.
  bool onPdfTap(double x) {
    if (hasSelection.value) return false;
    if (x >= 0.25 && x <= 0.75) {
      toggleChrome();
      return true;
    }
    final current = pdf.pageNumber;
    if (hasSelection.value || current == null || !pdf.isReady) return false;
    if (x < 0.25 && current > 1) {
      pdf.goToPage(pageNumber: current - 1, duration: Duration.zero);
      return true;
    }
    if (x > 0.75 && current < pdf.pageCount) {
      pdf.goToPage(pageNumber: current + 1, duration: Duration.zero);
      return true;
    }
    return false;
  }

  // ----- HQ -----

  /// Bytes da página [index]; guarda as vizinhas para a virada ser instantânea.
  Future<Uint8List> comicPage(int index) {
    _comicCache.removeWhere((key, _) => (key - index).abs() > 2);
    for (final i in [index, index + 1, index - 1]) {
      if (i >= 0 && i < comicPages.length) {
        _comicCache.putIfAbsent(i, () => readComicPage(file.value!.path, comicPages[i]));
      }
    }
    return _comicCache[index]!;
  }

  Future<void> onComicPageChanged(int index) async {
    final number = index + 1;
    page.value = number;
    position.value = '$number';
    progress.value = number / comicPages.length;
    _saveLater(
      () => _books.savePosition(
        bookId,
        position: '$number',
        progress: progress.value,
        currentPage: number,
        pageCount: comicPages.length,
      ),
    );
  }

  /// Toque nas bordas vira a página; [x] vai de 0 a 1.
  void onComicTap(double x) {
    final controller = comicController;
    if (controller == null) return;
    const duration = Duration(milliseconds: 150);
    if (x < 0.25) {
      controller.previousPage(duration: duration, curve: Curves.easeOut);
    } else if (x > 0.75) {
      controller.nextPage(duration: duration, curve: Curves.easeOut);
    } else {
      toggleChrome();
    }
  }

  // ----- EPUB -----

  void onEpubLoaded() {
    _epubReady = true;
  }

  Future<void> onEpubRelocated(EpubLocation location) async {
    // Antes de carregar, o leitor ainda não está na posição salva.
    if (!_epubReady) return;
    position.value = location.startCfi;
    // Sem o índice de localizações o progresso vem zerado.
    final value = location.progress > 0 ? location.progress : null;
    if (value != null) progress.value = value;
    _saveLater(() => _books.savePosition(bookId, position: location.startCfi, progress: value));
  }

  Future<void> onEpubLocations(String locations) => _books.saveEpubLocations(bookId, locations);

  void onEpubSelected(EpubTextSelection selection) {
    hasSelection.value = true;
  }

  // ----- PDF -----

  int get initialPage => int.tryParse(book.value?.position ?? '') ?? 1;

  void _onPdfMatrix() => pdfZoomed.value = pdf.currentZoom > pdf.minScale * 1.02;

  Future<void> onPdfReady() async {
    pdf.removeListener(_onPdfMatrix);
    pdf.addListener(_onPdfMatrix);
    pageCount.value = pdf.pageCount;
    await onPdfPageChanged(pdf.pageNumber ?? initialPage);
    await _loadPdfOutline();
  }

  Future<void> onPdfPageChanged(int? number) async {
    if (number == null || !pdf.isReady) return;
    page.value = number;
    pageCount.value = pdf.pageCount;
    position.value = '$number';
    progress.value = number / pdf.pageCount;
    final pages = pdf.pageCount;
    final value = progress.value;
    _saveLater(
      () => _books.savePosition(bookId, position: '$number', progress: value, currentPage: number, pageCount: pages),
    );
  }

  void onPdfSelection(PdfTextSelection selection) {
    hasSelection.value = selection.hasSelectedText;
  }

  @override
  void onClose() {
    flushPosition();
    comicController?.dispose();
    pdf.removeListener(_onPdfMatrix);
    if (_ticker != null) {
      GestureBinding.instance.pointerRouter.removeGlobalRoute(_onPointer);
      _ticker!.cancel();
      _lifecycle?.dispose();
      timer.pause();
      saveTime();
    }
    super.onClose();
  }
}

/// Item do sumário.
class Chapter {
  const Chapter(this.title, this.depth, this.open);

  final String title;
  final int depth;
  final VoidCallback open;
}
