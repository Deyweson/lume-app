import 'package:get/get.dart';

import 'book_details_controller.dart';

class BookDetailsBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => BookDetailsController(Get.arguments as String, Get.find(), Get.find(), Get.find()));
  }
}
