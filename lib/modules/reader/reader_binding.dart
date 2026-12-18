import 'package:get/get.dart';

import 'reader_controller.dart';

class ReaderBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => ReaderController(Get.arguments as String, Get.find(), Get.find(), Get.find(), Get.find()));
  }
}
