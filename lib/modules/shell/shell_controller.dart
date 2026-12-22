import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

/// Aba ativa do menu inferior: 0 Início, 1 Biblioteca, 2 Métricas, 3 Ajustes.
class ShellController extends GetxController {
  static const home = 0;
  static const library = 1;
  static const metrics = 2;
  static const settings = 3;

  final index = home.obs;

  /// Abas já abertas: cada uma só é montada na primeira visita e depois fica viva.
  final visited = <int>{home};

  void select(int value) {
    // Trocar de aba não deixa o teclado preso à busca que ficou escondida.
    FocusManager.instance.primaryFocus?.unfocus();
    visited.add(value);
    index.value = value;
  }
}
