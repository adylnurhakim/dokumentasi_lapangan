import 'dart:io';

import 'package:flutter/material.dart';

import '../models/foto_dokumentasi.dart';

class FotoCard extends StatelessWidget {
  final FotoDokumentasi foto;
  final VoidCallback? onTap;
  const FotoCard({super.key, required this.foto, this.onTap});
  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Image.file(
                File(foto.pathTampil),
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                    const Center(child: Icon(Icons.broken_image, size: 40)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(
                foto.judul,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}