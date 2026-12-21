import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_pages.dart';
import '../../data/database/database.dart';
import '../../data/repositories/book_repository.dart';
import '../../data/repositories/reading_repository.dart';
import '../../services/library/book_file_store.dart';
import '../../services/library/book_metadata.dart';

class BookDetailsController extends GetxController {
  BookDetailsController(this.bookId, this._books, this._reading, this._store);

  final String bookId;
  final BookRepository _books;
  final ReadingRepository _reading;
  final BookFileStore _store;

  final book = Rxn<Book>();
  final secondsRead = 0.obs;
  final status = ReadingStatus.none.obs;
  final rating = RxnInt();
  final startedOn = Rxn<DateTime>();
  final finishedOn = Rxn<DateTime>();
  final editingReview = false.obs;
  final review = TextEditingController();
  final savedReview = ''.obs;

  /// Formulário de título e autor (botões Renomear livro / Adicionar autor).
  final editingMeta = false.obs;
  final titleInput = TextEditingController();
  final authorInput = TextEditingController();
  final titleFocus = FocusNode();
  final authorFocus = FocusNode();

  @override
  void onInit() {
    super.onInit();
    _load();
  }

  Future<void> _load() async {
    final value = await _books.find(bookId);
    if (value == null) return;
    status.value = value.status;
    rating.value = value.rating;
    startedOn.value = value.startedOn;
    finishedOn.value = value.finishedOn;
    review.text = value.review ?? '';
    savedReview.value = value.review ?? '';
    secondsRead.value = (await _reading.sessions())
        .where((s) => s.bookId == bookId)
        .fold(0, (total, s) => total + s.seconds);
    book.value = value;
  }

  void openMeta({required bool focusAuthor}) {
    final value = book.value;
    if (value == null) return;
    titleInput.text = value.title;
    authorInput.text = value.author == unknownAuthor ? '' : value.author;
    editingMeta.value = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => (focusAuthor ? authorFocus : titleFocus).requestFocus());
  }

  void cancelMeta() => editingMeta.value = false;

  Future<void> saveMeta() async {
    final value = book.value;
    if (value == null) return;
    final title = titleInput.text.trim();
    final author = authorInput.text.trim();
    if (title.isEmpty) {
      return;
    }
    await _books.rename(bookId, title: title, author: author.isEmpty ? unknownAuthor : author);
    book.value = await _books.find(bookId);
    editingMeta.value = false;
  }

  /// Tira o livro de "Em leitura" e apaga progresso, horas, nota, resenha, marcadores e
  /// destaques, mantendo o livro na biblioteca.
  Future<void> clearReadingData() async {
    await _books.clearReadingData(bookId);
    editingReview.value = false;
    await _load();
  }

  final deleting = false.obs;

  /// Exclui o livro com todos os dados (progresso, notas, resenha, marcadores,
  /// destaques, horas lidas, capa e cache) e volta para a tela anterior.
  Future<void> deleteBook() async {
    if (deleting.value) return;
    deleting.value = true;
    try {
      final deleted = await _books.deleteWithData(bookId);
      if (deleted != null) await _store.discard(deleted);
      Get.back(); // fecha o modal
      Get.back(); // sai dos detalhes
    } catch (_) {
      deleting.value = false;
      Get.back();
      Get.snackbar('Não foi possível excluir', 'Tente novamente.');
    }
  }

  void share() => Get.toNamed(Routes.shareBook, arguments: bookId);

  void continueReading() => Get.offNamed(Routes.reader, arguments: bookId);

  Future<void> rate(int stars) async {
    rating.value = rating.value == stars ? null : stars;
    await _save();
  }

  Future<void> changeStatus(ReadingStatus value) async {
    status.value = value;
    final today = DateUtils.dateOnly(DateTime.now());
    if (value == ReadingStatus.reading) startedOn.value ??= today;
    // A data de fim só faz sentido para livro concluído.
    finishedOn.value = value == ReadingStatus.finished ? finishedOn.value ?? today : null;
    await _save();
  }

  Future<void> changeStartedOn(DateTime? value) async {
    startedOn.value = value;
    await _save();
  }

  Future<void> changeFinishedOn(DateTime? value) async {
    finishedOn.value = value;
    await _save();
  }

  /// Alterna entre ler e editar a resenha; ao concluir a edição, salva.
  Future<void> toggleReviewEdit() async {
    if (editingReview.value && !await _save()) return;
    if (editingReview.value) savedReview.value = review.text.trim();
    editingReview.toggle();
  }

  /// Grava tudo o que está na tela. Devolve falso se os dados são inválidos.
  Future<bool> _save() async {
    try {
      await _books.saveDetails(
        bookId,
        status: status.value,
        rating: rating.value,
        review: editingReview.value ? review.text : savedReview.value,
        startedOn: startedOn.value,
        finishedOn: finishedOn.value,
      );
      return true;
    } on ArgumentError {
      return false;
    }
  }

  @override
  void onClose() {
    review.dispose();
    titleInput.dispose();
    authorInput.dispose();
    titleFocus.dispose();
    authorFocus.dispose();
    super.onClose();
  }
}
