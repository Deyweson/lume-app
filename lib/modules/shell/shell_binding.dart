import 'package:get/get.dart';

import '../home/home_binding.dart';
import '../library/library_binding.dart';
import '../metrics/metrics_binding.dart';
import '../settings/settings_binding.dart';
import 'shell_controller.dart';

class ShellBinding extends Bindings {
  @override
  void dependencies() {
    Get.put(ShellController());
    HomeBinding().dependencies();
    LibraryBinding().dependencies();
    MetricsBinding().dependencies();
    SettingsBinding().dependencies();
  }
}
