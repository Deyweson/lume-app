import 'package:get/get.dart';

import 'book_list_controller.dart';
import 'library_controller.dart';

class LibraryBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => LibraryController(Get.find(), Get.find(), Get.find(), Get.find()));
  }
}

/// Todos os livros, ou os de uma pasta quando há `uri` nos argumentos.
class BookListBinding extends Bindings {
  @override
  void dependencies() {
    final args = (Get.arguments as Map?) ?? const {};
    Get.lazyPut(
      () => BookListController(Get.find(), folderUri: args['uri'] as String?, title: args['name'] as String?),
    );
  }
}

class HistoryBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => HistoryController(Get.find()));
  }
}
