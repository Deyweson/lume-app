import 'package:get/get.dart';

/// Aba ativa do menu inferior: 0 Início, 1 Biblioteca, 2 Métricas, 3 Ajustes.
class ShellController extends GetxController {
  static const home = 0;
  static const library = 1;
  static const metrics = 2;
  static const settings = 3;

  final index = home.obs;

  void select(int value) => index.value = value;
}
