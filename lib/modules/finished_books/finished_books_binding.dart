import 'package:get/get.dart';

import 'finished_books_controller.dart';

class FinishedBooksBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => FinishedBooksController(Get.find(), Get.find()));
  }
}
