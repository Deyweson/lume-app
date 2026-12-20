import 'package:get/get.dart';

/// Andamento da varredura. Vive o app inteiro, para a barra continuar certa ao sair e voltar das configurações.
class ScanProgress {
  final running = false.obs;
  final done = 0.obs;
  final total = 0.obs;

  void start() {
    done.value = 0;
    total.value = 0;
    running.value = true;
  }

  void update(int done, int total) {
    this.done.value = done;
    this.total.value = total;
  }

  void finish() => running.value = false;
}
