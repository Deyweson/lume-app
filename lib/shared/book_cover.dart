import 'dart:io';

import 'package:flutter/material.dart';

import '../data/database/database.dart';

class BookCover extends StatelessWidget {
  const BookCover(this.book, {super.key, this.width, this.height, this.featured = false, this.pathOverride});

  final Book book;
  final double? width;
  final double? height;

  /// Capa em destaque: contorno na cor principal e sombra de lombada.
  final bool featured;

  /// Imagem a usar no lugar da capa guardada (a versão em alta da tela inicial).
  final String? pathOverride;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // Capas pequenas (listas) pedem letra e margem menores para o título ser legível.
    final small = width != null && width! < 80;
    final placeholder = ColoredBox(
      color: scheme.surfaceContainer,
      child: Center(
        child: Padding(
          padding: EdgeInsets.all(small ? 4 : 8),
          child: Text(
            book.title,
            textAlign: TextAlign.center,
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontSize: small ? 9 : 16, height: 1.2),
          ),
        ),
      ),
    );
    final path = pathOverride ?? book.coverPath;
    // Decodifica já no tamanho em que a capa aparece: o arquivo grande não ocupa memória nem trava a rolagem.
    final pixelRatio = MediaQuery.devicePixelRatioOf(context);
    Widget cover(double? displayWidth) => Image.file(
      File(path!),
      fit: BoxFit.cover,
      cacheWidth: displayWidth == null || !displayWidth.isFinite ? null : (displayWidth * pixelRatio).ceil(),
      filterQuality: featured ? FilterQuality.high : FilterQuality.medium,
      // A troca da capa pequena pela versão em alta não pisca.
      gaplessPlayback: pathOverride != null,
      errorBuilder: (_, _, _) => placeholder,
    );
    final image = path == null
        ? placeholder
        : width != null && width!.isFinite
        ? cover(width)
        : LayoutBuilder(builder: (context, box) => cover(box.maxWidth));

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(4),
        border: featured ? Border.all(color: scheme.primary, width: 2) : Border.all(color: scheme.outlineVariant),
        boxShadow: featured ? const [BoxShadow(color: Color(0x33000000), blurRadius: 6, offset: Offset(0, 3))] : null,
      ),
      clipBehavior: Clip.antiAlias,
      child: book.status == ReadingStatus.finished
          ? Stack(
              fit: StackFit.passthrough,
              children: [
                image,
                _FinishedBadge(width: width),
              ],
            )
          : image,
    );
  }
}

/// Selo de visto sobre a capa dos livros concluídos; menor nas capas pequenas.
class _FinishedBadge extends StatelessWidget {
  const _FinishedBadge({this.width});

  final double? width;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final small = width != null && width!.isFinite && width! < 80;
    final size = small ? 16.0 : 26.0;
    return Positioned(
      top: small ? 3 : 6,
      right: small ? 3 : 6,
      child: Semantics(
        label: 'Concluído',
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: scheme.primary,
            shape: BoxShape.circle,
            border: Border.all(color: scheme.surface, width: small ? 1 : 1.5),
          ),
          child: Icon(Icons.check, size: size * 0.65, color: scheme.onPrimary),
        ),
      ),
    );
  }
}

String percentLabel(double progress) => '${(progress * 100).floor()}%';
