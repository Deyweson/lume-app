import 'package:get/get.dart';

import 'metrics_controller.dart';

class MetricsBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => MetricsController(Get.find(), Get.find(), Get.find()));
  }
}
