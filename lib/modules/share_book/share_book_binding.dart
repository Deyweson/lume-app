import 'package:get/get.dart';

import 'share_book_controller.dart';

class ShareBookBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => ShareBookController(Get.arguments as String, Get.find(), Get.find()));
  }
}
