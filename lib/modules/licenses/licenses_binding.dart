import 'package:get/get.dart';

import 'licenses_controller.dart';

class LicensesBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(LicensesController.new);
  }
}
