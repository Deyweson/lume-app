import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../data/database/database.dart';
import '../../data/repositories/book_repository.dart';
import '../../data/repositories/file_repository.dart';
import '../../data/repositories/reading_repository.dart';
import '../../data/repositories/settings_repository.dart';
import '../../modules/library/library_controller.dart';
import '../../services/library/book_file_store.dart';
import '../../services/library/cover_thumbnail.dart';
import '../../services/library/featured_covers.dart';
import '../../services/library/library_scanner.dart';
import '../../services/library/manual_book.dart';
import '../../services/library/scan_progress.dart';
import '../../services/library/storage_gateway.dart';
import '../../services/reminder/reminder_service.dart';
import '../theme/theme_controller.dart';

/// Dependências que vivem durante todo o app.
class InitialBinding {
  static Future<void> register() async {
    final support = await getApplicationSupportDirectory();
    final cache = await getTemporaryDirectory();

    final featuredDir = Directory(p.join(support.path, 'covers_hd'));

    final db = Get.put(AppDatabase(), permanent: true);
    final books = Get.put(BookRepository(db), permanent: true);
    final files = Get.put(FileRepository(db), permanent: true);
    final reading = Get.put(ReadingRepository(db), permanent: true);
    final settings = Get.put(SettingsRepository(db), permanent: true);
    await Get.put(ThemeController(settings), permanent: true).load();
    final storage = Get.put<StorageGateway>(AndroidStorageGateway(), permanent: true);
    Get.put(LibraryController(books, reading, files, settings), permanent: true);
    Get.put(ScanProgress(), permanent: true);
    Get.put(
      LibraryScanner(
        books: books,
        files: files,
        storage: storage,
        coversDir: Directory(p.join(support.path, 'covers')),
        tempDir: Directory(p.join(cache.path, 'import')),
      ),
      permanent: true,
    );
    final manual = Get.put(
      ManualService(books: books, settings: settings, dir: Directory(p.join(support.path, 'manual'))),
      permanent: true,
    );
    Get.put(
      BookFileStore(
        files: files,
        storage: storage,
        cacheDir: Directory(p.join(cache.path, 'books')),
        featuredDir: featuredDir,
        manual: manual,
      ),
      permanent: true,
    );
    Get.put(FeaturedCovers(Get.find<BookFileStore>(), featuredDir), permanent: true);

    // O manual entra na biblioteca na primeira abertura; excluído, não volta.
    unawaited(manual.seed(coversDir: Directory(p.join(support.path, 'covers'))));

    // Carregar os fusos horários pesa: o lembrete só começa depois do primeiro quadro.
    final reminder = Get.put(ReminderService(settings, reading), permanent: true);
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(reminder.start()));

    // Capas guardadas antes de serem reduzidas: encolhe uma vez, em segundo plano.
    unawaited(() async {
      if (await settings.get('coversJpeg') == '1') return;
      await shrinkSavedCovers(Directory(p.join(support.path, 'covers')));
      await settings.set('coversJpeg', '1');
    }());
  }
}
