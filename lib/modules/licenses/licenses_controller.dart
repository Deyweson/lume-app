import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../../app/routes/app_pages.dart';
import '../../services/licenses/app_licenses.dart';

/// Um nome na lista de licenças, com todos os textos registrados para ele.
class LicensedItem {
  LicensedItem(this.name, this.section, this.type);

  final String name;
  final LicenseSection section;
  final String? type;
  final entries = <LicenseEntry>[];

  String get subtitle => type ?? (entries.length == 1 ? '1 licença' : '${entries.length} licenças');

  List<LicenseParagraph> paragraphs() => [
    for (var i = 0; i < entries.length; i++) ...[
      if (i > 0) const LicenseParagraph('• • •', LicenseParagraph.centeredIndent),
      ...entries[i].paragraphs,
    ],
  ];
}

class LicensesController extends GetxController {
  final loading = true.obs;
  final query = ''.obs;
  final _items = <String, LicensedItem>{};

  @override
  void onInit() {
    super.onInit();
    _load();
  }

  Future<void> _load() async {
    final bundled = {for (final license in bundledLicenses) license.name: license};
    await for (final entry in LicenseRegistry.licenses) {
      for (final name in entry.packages) {
        final known = bundled[name];
        _items
            .putIfAbsent(name, () => LicensedItem(name, known?.section ?? LicenseSection.libraries, known?.type))
            .entries
            .add(entry);
      }
    }
    if (!isClosed) loading.value = false;
  }

  /// Itens de cada seção que casam com a busca, em ordem alfabética; seções vazias ficam de fora.
  Map<LicenseSection, List<LicensedItem>> get sections {
    final search = query.value.trim().toLowerCase();
    final found = _items.values.where((i) => i.name.toLowerCase().contains(search)).toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return {
      for (final section in LicenseSection.values)
        if (found.any((i) => i.section == section)) section: found.where((i) => i.section == section).toList(),
    };
  }

  LicensedItem? item(String name) => _items[name];

  void open(LicensedItem item) => Get.toNamed(Routes.licenseText, arguments: item.name);
}
