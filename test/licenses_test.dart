import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:livro_app/app/routes/app_pages.dart';
import 'package:livro_app/services/licenses/app_licenses.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('todo item do catálogo tem o texto da licença nos assets', () async {
    for (final license in bundledLicenses) {
      expect((await rootBundle.loadString(license.asset)).length, greaterThan(300), reason: license.name);
    }
    expect(bundledLicenses.map((l) => l.name).toSet().length, bundledLicenses.length);
  });

  testWidgets('lista, busca e abre uma licença em tela estreita com fonte grande', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    registerBundledLicenses();

    await tester.pumpWidget(GetMaterialApp(initialRoute: Routes.licenses, getPages: AppPages.pages));
    // Os textos vêm dos assets: a leitura precisa de tempo real.
    for (var i = 0; i < 50 && find.byType(TextField).evaluate().isEmpty; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump();
    }

    await tester.enterText(find.byType(TextField), 'pako');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    // Com a fonte dobrada a linha fica abaixo da dobra, e a lista só monta o que aparece.
    await tester.scrollUntilVisible(find.text('MIT'), 200, scrollable: find.byType(Scrollable).first);

    await tester.tap(find.text('MIT'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Vitaly Puzrin'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
