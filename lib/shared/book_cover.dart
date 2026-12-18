import 'dart:io';

import 'package:flutter/material.dart';

import '../data/database/database.dart';

class BookCover extends StatelessWidget {
  const BookCover(this.book, {super.key, this.width, this.height, this.featured = false});

  final Book book;
  final double? width;
  final double? height;

  /// Capa em destaque: contorno na cor principal e sombra de lombada.
  final bool featured;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final placeholder = ColoredBox(
      color: scheme.surfaceContainer,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Text(
            book.title,
            textAlign: TextAlign.center,
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontSize: 16, height: 1.2),
          ),
        ),
      ),
    );
    final path = book.coverPath;
    final image = path == null
        ? placeholder
        : Image.file(File(path), fit: BoxFit.cover, errorBuilder: (_, _, _) => placeholder);

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(4),
        border: featured ? Border.all(color: scheme.primary, width: 2) : Border.all(color: scheme.outlineVariant),
        boxShadow: featured ? const [BoxShadow(color: Color(0x33000000), blurRadius: 6, offset: Offset(0, 3))] : null,
      ),
      clipBehavior: Clip.antiAlias,
      child: image,
    );
  }
}

String percentLabel(double progress) => '${(progress * 100).floor()}%';
