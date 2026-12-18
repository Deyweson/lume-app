import 'package:get/get.dart';

import 'folder_picker_controller.dart';

class FolderPickerBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => FolderPickerController(Get.find()));
  }
}
