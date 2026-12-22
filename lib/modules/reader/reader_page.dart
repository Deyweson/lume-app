import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_epub_viewer/flutter_epub_viewer.dart';
import 'package:get/get.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../app/theme/app_theme.dart';
import '../../data/database/database.dart';
import '../../shared/book_cover.dart';
import '../../shared/lume_widgets.dart';
import '../../shared/responsive.dart';
import 'comic_viewer.dart';
import 'reader_controller.dart';
import 'reader_theme.dart';

class ReaderPage extends GetView<ReaderController> {
  const ReaderPage({super.key});

  @override
  Widget build(BuildContext context) => Obx(() => Theme(data: controller.theme.value.material, child: _scaffold()));

  Widget _scaffold() => Builder(
    builder: (context) {
      // Sem AppBar: os ícones da barra de status precisam acompanhar o tema da leitura.
      final brightness = Theme.of(context).brightness;
      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarBrightness: brightness,
          statusBarIconBrightness: brightness == Brightness.dark ? Brightness.light : Brightness.dark,
        ),
        child: Scaffold(
          body: SafeArea(
            child: Column(
              children: [
                _hideable(_header(context)),
                Expanded(child: Obx(_viewer)),
                Obx(
                  () => Padding(
                    padding: const EdgeInsets.fromLTRB(24, 12, 24, 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          controller.page.value == null ? '' : '${controller.page.value}/${controller.pageCount.value}',
                          style: AppTheme.mono(context),
                        ),
                        LumeMono(percentLabel(controller.progress.value)),
                      ],
                    ),
                  ),
                ),
                _hideable(_footer(context)),
              ],
            ),
          ),
        ),
      );
    },
  );

  /// Some de verdade quando a interface é escondida, e a leitura ocupa o espaço.
  Widget _hideable(Widget child) => Obx(() => controller.chromeHidden.value ? const SizedBox.shrink() : child);

  Widget _header(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: scheme.outlineVariant)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: Row(
          children: [
            _toolButton(Icons.arrow_back, 'Voltar', Get.back),
            const SizedBox(width: 4),
            Expanded(
              child: InkWell(
                onTap: controller.standalone ? null : controller.openDetails,
                child: Obx(
                  () => Text(
                    controller.book.value?.title ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.headlineSmall?.copyWith(fontSize: 16, height: 22 / 16, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ),
            _toolButton(Icons.toc, 'Sumário', _showChapters),
          ],
        ),
      ),
    );
  }

  /// Botão redondo de 36px com ícone de 20px, como na barra do design.
  Widget _toolButton(IconData icon, String tooltip, VoidCallback? onPressed) => IconButton(
    tooltip: tooltip,
    onPressed: onPressed,
    icon: Icon(icon, size: 20),
    padding: EdgeInsets.zero,
    constraints: const BoxConstraints.tightFor(width: 36, height: 36),
    style: IconButton.styleFrom(tapTargetSize: MaterialTapTargetSize.shrinkWrap),
  );

  Widget _footer(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
        child: Obx(() {
          final format = controller.book.value?.format;
          final epub = format == BookFormat.epub;
          final comic = format == BookFormat.comic;
          final text = Theme.of(context).textTheme;
          return Column(
            spacing: 16,
            children: [
              // Quebra a linha em telas estreitas ou com a fonte do sistema grande.
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      children: [
                        for (final theme in ReaderTheme.values)
                          _themeChip(context, theme, selected: controller.theme.value == theme),
                      ],
                    ),
                    _formatToggle(context, epub, comic),
                  ],
                ),
              ),
              if (!comic)
                Row(
                  spacing: 8,
                  children: [
                    Expanded(child: Text(epub ? 'Tamanho da fonte' : 'Zoom do PDF', style: text.labelSmall)),
                    Row(
                      spacing: 8,
                      children: [
                        _stepButton(
                          context,
                          epub ? 'A-' : '-',
                          epub ? () => controller.changeFontSize(-1) : () => controller.zoomPdf(zoomIn: false),
                        ),
                        if (epub) LumeMono('${controller.fontSize.value}px', color: scheme.onSurface),
                        _stepButton(
                          context,
                          epub ? 'A+' : '+',
                          epub ? () => controller.changeFontSize(1) : () => controller.zoomPdf(zoomIn: true),
                        ),
                      ],
                    ),
                  ],
                ),
            ],
          );
        }),
      ),
    );
  }

  /// Botão de tema pintado com as cores do próprio tema; o escolhido tem
  /// contorno na cor primária.
  Widget _themeChip(BuildContext context, ReaderTheme theme, {required bool selected}) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: theme.background,
      shape: StadiumBorder(side: BorderSide(color: selected ? scheme.primary : scheme.outlineVariant)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: () => controller.changeTheme(theme),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Text(theme.label, style: Theme.of(context).textTheme.labelSmall?.copyWith(color: theme.foreground)),
        ),
      ),
    );
  }

  /// Formato do livro aberto (só indica, quem decide é o arquivo).
  Widget _formatToggle(BuildContext context, bool epub, bool comic) {
    final scheme = Theme.of(context).colorScheme;
    Widget option(String label, bool active) => DecoratedBox(
      decoration: BoxDecoration(color: active ? scheme.primary : null, borderRadius: BorderRadius.circular(999)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(color: active ? scheme.onPrimary : null),
        ),
      ),
    );
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: scheme.surfaceContainer,
        shape: StadiumBorder(side: BorderSide(color: scheme.outlineVariant)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: comic ? [option('HQ', true)] : [option('EPUB', epub), option('PDF', !epub)],
        ),
      ),
    );
  }

  Widget _stepButton(BuildContext context, String label, VoidCallback onPressed) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surface,
      shape: StadiumBorder(side: BorderSide(color: scheme.outlineVariant)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Text(label, style: Theme.of(context).textTheme.labelSmall?.copyWith(color: scheme.onSurface)),
        ),
      ),
    );
  }

  Widget _viewer() {
    final file = controller.file.value;
    final error = controller.error.value;
    if (error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(error, textAlign: TextAlign.center),
        ),
      );
    }
    if (file == null) return const Center(child: CircularProgressIndicator());
    final book = controller.book.value!;

    if (book.format == BookFormat.comic) return ComicViewer(controller: controller);
    if (book.format == BookFormat.pdf) {
      return PdfViewer.file(
        file.path,
        controller: controller.pdf,
        initialPageNumber: controller.initialPage,
        params: PdfViewerParams(
          backgroundColor: controller.theme.value.background,
          // Espaço enorme entre as páginas: a vizinha nunca aparece em cima ou embaixo.
          layoutStrategy: const SequentialPagesLayout(fitMode: PdfFitMode.fit, spacing: 4000),
          pageAnchor: PdfPageAnchor.center,
          // Folga em cima e embaixo para a primeira e a última página também poderem centralizar.
          boundaryMargin: const EdgeInsets.symmetric(vertical: 2000),
          panEnabled: controller.pdfZoomed.value,
          onGeneralTap: (context, _, details) {
            if (details.type != PdfViewerGeneralTapType.tap) return false;
            final width = (context.findRenderObject() as RenderBox?)?.size.width;
            if (width == null || width == 0) return false;
            return controller.onPdfTap(details.localPosition.dx / width);
          },
          pageImageColorFilter: controller.theme.value.pdfFilter,
          onViewerReady: (_, _) => controller.onPdfReady(),
          onPageChanged: controller.onPdfPageChanged,
          textSelectionParams: PdfTextSelectionParams(onTextSelectionChange: controller.onPdfSelection),
        ),
      );
    }
    return EpubViewer(
      epubController: controller.epub,
      epubSource: EpubSource.fromFile(file),
      initialCfi: book.position,
      initialLocations: book.epubLocations,
      onLocationsGenerated: controller.onEpubLocations,
      onEpubLoaded: controller.onEpubLoaded,
      onLoadError: (_) => controller.onEpubLoadError(),
      onRelocated: controller.onEpubRelocated,
      onChaptersLoaded: controller.onEpubChapters,
      onTouchDown: controller.onEpubTouchDown,
      onTouchUp: controller.onEpubTouchUp,
      displaySettings: EpubDisplaySettings(fontSize: controller.fontSize.value, theme: controller.epubTheme),
      onTextSelected: controller.onEpubSelected,
      onDeselection: controller.clearSelection,
    );
  }

  /// Gaveta com o tema da leitura (o Get a abre fora do tema da página) e fundo próprio.
  void _showSheet(String title, List<Widget> Function() children) {
    final data = controller.theme.value.material;
    Get.bottomSheet(
      Theme(
        data: data,
        child: Align(
          alignment: Alignment.bottomCenter,
          // Um sumário longo não sobe para baixo da barra de status.
          child: SafeArea(
            bottom: false,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: Responsive.contentMaxWidth),
              child: Material(
                color: data.colorScheme.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                  side: BorderSide(color: data.colorScheme.outlineVariant),
                ),
                clipBehavior: Clip.antiAlias,
                // Mantém o fim da lista acima da barra de navegação do Android.
                child: SafeArea(
                  top: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(title, style: data.textTheme.headlineSmall),
                        ),
                      ),
                      Flexible(
                        child: Obx(
                          () => ListView(
                            padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
                            shrinkWrap: true,
                            children: children(),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      isScrollControlled: true,
      ignoreSafeArea: false,
      backgroundColor: Colors.transparent,
    );
  }

  void _showChapters() => _showSheet(
    'Sumário',
    () => [
      if (controller.chapters.isEmpty)
        const Padding(padding: EdgeInsets.all(12), child: Text('Este livro não tem sumário.')),
      for (final chapter in controller.chapters)
        ListTile(
          contentPadding: EdgeInsets.only(left: 12 + 16.0 * chapter.depth, right: 12),
          title: Text(chapter.title),
          onTap: () {
            Get.back();
            chapter.open();
          },
        ),
    ],
  );
}
