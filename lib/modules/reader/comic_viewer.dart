import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'reader_controller.dart';

/// Páginas da HQ, uma por vez, com zoom por pinça. Com a página ampliada o arrasto move a imagem;
/// no tamanho normal ele vira a página.
class ComicViewer extends StatelessWidget {
  const ComicViewer({super.key, required this.controller});

  final ReaderController controller;

  @override
  Widget build(BuildContext context) => Obx(
    () => ColoredBox(
      color: controller.theme.value.background,
      child: PageView.builder(
        controller: controller.comicController,
        itemCount: controller.comicPages.length,
        physics: controller.comicZoomed.value ? const NeverScrollableScrollPhysics() : const PageScrollPhysics(),
        onPageChanged: controller.onComicPageChanged,
        itemBuilder: (context, index) => _ComicPage(controller: controller, index: index),
      ),
    ),
  );
}

class _ComicPage extends StatefulWidget {
  const _ComicPage({required this.controller, required this.index});

  final ReaderController controller;
  final int index;

  @override
  State<_ComicPage> createState() => _ComicPageState();
}

class _ComicPageState extends State<_ComicPage> {
  final _transform = TransformationController();
  late final Future<Uint8List> _bytes = widget.controller.comicPage(widget.index);

  @override
  void initState() {
    super.initState();
    _transform.addListener(() => widget.controller.comicZoomed.value = _transform.value.getMaxScaleOnAxis() > 1.02);
  }

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List>(
    future: _bytes,
    builder: (context, snapshot) {
      if (snapshot.hasError) return const Center(child: Text('Não foi possível carregar esta página.'));
      if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
      final maxSide = (MediaQuery.sizeOf(context).longestSide * MediaQuery.devicePixelRatioOf(context) * 1.5).round();
      return LayoutBuilder(
        builder: (context, box) => GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (details) => widget.controller.onComicTap(details.localPosition.dx / box.maxWidth),
          child: Obx(
            () => InteractiveViewer(
              transformationController: _transform,
              maxScale: 5,
              panEnabled: widget.controller.comicZoomed.value,
              child: SizedBox.expand(
                child: Image(
                  // Só reduz digitalizações enormes, que ocupariam centenas de MB; sobra folga para o zoom.
                  image: ResizeImage(
                    MemoryImage(snapshot.data!),
                    width: maxSide,
                    height: maxSide,
                    policy: ResizeImagePolicy.fit,
                  ),
                  fit: BoxFit.contain,
                  gaplessPlayback: true,
                  errorBuilder: (_, _, _) => const Center(child: Text('Imagem não suportada.')),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}
