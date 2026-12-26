import 'dart:io';

import 'package:flutter/material.dart';

import '../models/foto_dokumentasi.dart';
import '../utils/format_ukuran.dart';

class DetailFotoScreen extends StatelessWidget {
  final FotoDokumentasi foto;
  final String pathFoto;
  const DetailFotoScreen({
    super.key,
    required this.foto,
    required this.pathFoto,
  });
  @override
  Widget build(BuildContext context) {
    final berkas = File(pathFoto);
    return Scaffold(
      appBar: AppBar(title: Text(foto.judul)),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: InteractiveViewer(
              child: Image.file(
                berkas,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => const Center(
                  child: Text('Berkas foto tidak ditemukan di penyimpanan.'),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (foto.keterangan.isNotEmpty) Text(foto.keterangan),
                Text('Diambil: ${formatTanggal(foto.waktuAmbil)}'),
                const SizedBox(height: 8),
                Text(
                  'Path: $pathFoto',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}