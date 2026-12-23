import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../shared/responsive.dart';
import 'licenses_controller.dart';

/// Texto das licenças de um item, aberto sobre a lista.
class LicenseTextPage extends GetView<LicensesController> {
  const LicenseTextPage({super.key});

  @override
  Widget build(BuildContext context) {
    final item = controller.item(Get.arguments as String)!;
    final paragraphs = item.paragraphs();
    final style = Theme.of(context).textTheme.bodyMedium;

    return Scaffold(
      appBar: AppBar(leading: const BackButton(), leadingWidth: 56, title: Text(item.name)),
      body: SafeArea(
        child: SelectionArea(
          child: ListView.builder(
            padding: Responsive.listPadding(context),
            itemCount: paragraphs.length,
            itemBuilder: (context, i) {
              final paragraph = paragraphs[i];
              final centered = paragraph.indent == LicenseParagraph.centeredIndent;
              return Padding(
                padding: EdgeInsets.only(bottom: 12, left: centered ? 0 : 12.0 * paragraph.indent.clamp(0, 4)),
                child: Text(paragraph.text, textAlign: centered ? TextAlign.center : TextAlign.start, style: style),
              );
            },
          ),
        ),
      ),
    );
  }
}
