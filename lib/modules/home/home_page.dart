import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../shared/book_cover.dart';
import '../../shared/lume_widgets.dart';
import '../../shared/responsive.dart';
import 'home_controller.dart';

class HomePage extends GetView<HomeController> {
  const HomePage({super.key});

  // Altura ocupada abaixo da capa, fora o título e o autor: progresso, botão e espaçamentos.
  static const _belowTitle = 130.0;
  static const _minCoverHeight = 225.0;
  static const _maxCoverHeight = 620.0;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(automaticallyImplyLeading: false, titleSpacing: 20, title: const Text('Início')),
      body: SafeArea(
        child: Obx(() {
          final loaded = controller.loaded.value;
          final book = controller.lastBook.value;
          // Lido aqui, dentro do Obx: dentro do LayoutBuilder a mudança não reconstruiria a tela.
          final featuredCover = controller.featuredCover.value;
          if (!loaded) return const SizedBox.shrink();
          final wide = Responsive.isWideLandscape(context);
          // Cabem duas linhas de título e o autor também com a fonte do sistema grande.
          final scaler = MediaQuery.textScalerOf(context);
          final titleHeight = scaler.scale(22) * 2.3 + scaler.scale(14) * 20 / 14 + 10;
          final bookSection = LayoutBuilder(
            builder: (context, box) {
              // A capa cresce com o espaço livre (descontando título, progresso e botão),
              // mantém a proporção 2:3 e nunca fica menor que a do celular.
              final byHeight = box.maxHeight - _belowTitle - titleHeight;
              final byWidth = box.maxWidth * 0.85 * 1.5;
              final coverHeight = byHeight
                  .clamp(_minCoverHeight, _maxCoverHeight)
                  .clamp(0.0, byWidth.clamp(_minCoverHeight, _maxCoverHeight));
              final coverWidth = coverHeight * 2 / 3;
              final infoWidth = coverWidth < 220 ? 220.0 : coverWidth;
              return Center(
                child: SingleChildScrollView(
                  child: book == null
                      ? Padding(
                          padding: const EdgeInsets.symmetric(vertical: 32),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            spacing: 8,
                            children: [
                              Icon(Icons.menu_book_outlined, size: 48, color: scheme.outline),
                              Text('Sua próxima leitura', style: text.headlineMedium),
                              Text(
                                'Abra um livro da biblioteca e ele aparece aqui para você continuar de onde parou.',
                                textAlign: TextAlign.center,
                                style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                              ),
                            ],
                          ),
                        )
                      : Column(
                          mainAxisSize: MainAxisSize.min,
                          spacing: 12,
                          children: [
                            // Segurar a capa ou o título abre os detalhes do livro.
                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onLongPress: controller.openDetails,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                spacing: 12,
                                children: [
                                  BookCover(
                                    book,
                                    width: coverWidth,
                                    height: coverHeight,
                                    featured: true,
                                    pathOverride: featuredCover,
                                  ),
                                  SizedBox(
                                    // Altura fixa: dois títulos de tamanhos diferentes não mexem no layout.
                                    height: titleHeight,
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.start,
                                      spacing: 4,
                                      children: [
                                        Flexible(
                                          child: Text(
                                            book.title,
                                            textAlign: TextAlign.center,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: text.headlineMedium?.copyWith(fontSize: 22, height: 1.15),
                                          ),
                                        ),
                                        Text(
                                          book.author,
                                          textAlign: TextAlign.center,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            ConstrainedBox(
                              constraints: BoxConstraints(maxWidth: infoWidth),
                              child: Column(
                                spacing: 4,
                                children: [
                                  LumeProgressBar(value: book.progress),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    spacing: 8,
                                    children: [
                                      LumeMono(percentLabel(book.progress)),
                                      if (book.currentPage != null && book.pageCount != null)
                                        Flexible(
                                          child: Text(
                                            'Pág. ${book.currentPage} de ${book.pageCount}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: text.labelSmall,
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            ConstrainedBox(
                              constraints: BoxConstraints(maxWidth: infoWidth),
                              child: SizedBox(
                                width: double.infinity,
                                child: FilledButton(
                                  onPressed: controller.continueReading,
                                  child: const Text('Continuar'),
                                ),
                              ),
                            ),
                          ],
                        ),
                ),
              );
            },
          );
          return Padding(padding: EdgeInsets.fromLTRB(wide ? 32 : 20, 8, wide ? 32 : 20, 20), child: bookSection);
        }),
      ),
    );
  }
}
