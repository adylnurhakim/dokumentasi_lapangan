import 'dart:io';

import 'package:flutter/material.dart';
import 'package:gal/gal.dart';

import '../models/foto_dokumentasi.dart';
import '../utils/format_ukuran.dart';
import '../utils/izin_perangkat.dart';

class DetailFotoScreen extends StatefulWidget {
  final FotoDokumentasi foto;
  final String pathFoto;
  const DetailFotoScreen({
    super.key,
    required this.foto,
    required this.pathFoto,
  });

  @override
  State<DetailFotoScreen> createState() => _DetailFotoScreenState();
}

class _DetailFotoScreenState extends State<DetailFotoScreen> {
  bool _mengekspor = false;

  void _tampilkanPesan(String pesan) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(pesan)));
  }

  Future<void> _eksporKeGaleri() async {
    final pathPermanen = widget.foto.pathPermanen;
    if (pathPermanen == null || !await File(pathPermanen).exists()) {
      if (!mounted) return;
      _tampilkanPesan('Berkas foto permanen tidak ditemukan.');
      return;
    }

    setState(() => _mengekspor = true);
    try {
      final diizinkan =
          await Gal.hasPermission() || await Gal.requestPermission();
      if (!diizinkan) {
        if (!mounted) return;
        await _tampilkanDialogIzinDitolak();
        return;
      }

      await Gal.putImage(pathPermanen);
      if (!mounted) return;
      _tampilkanPesan('Foto diekspor ke galeri publik.');
    } on GalException catch (e) {
      if (!mounted) return;
      if (e.type == GalExceptionType.permissionDenied) {
        await _tampilkanDialogIzinDitolak();
      } else {
        _tampilkanPesan(_pesanGalException(e.type));
      }
    } catch (e) {
      if (!mounted) return;
      _tampilkanPesan('Gagal mengekspor foto: $e');
    } finally {
      if (mounted) setState(() => _mengekspor = false);
    }
  }

  String _pesanGalException(GalExceptionType tipe) {
    return switch (tipe) {
      GalExceptionType.permissionDenied =>
        'Gagal mengekspor foto: izin galeri ditolak.',
      GalExceptionType.notEnoughSpace =>
        'Gagal mengekspor foto: ruang penyimpanan tidak cukup.',
      GalExceptionType.notSupportedFormat =>
        'Gagal mengekspor foto: format berkas tidak didukung.',
      GalExceptionType.unexpected =>
        'Gagal mengekspor foto: terjadi kesalahan tak terduga.',
    };
  }

  Future<void> _tampilkanDialogIzinDitolak() async {
    final buka = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Izin Diperlukan'),
        content: const Text(
          'Izin menyimpan ke galeri ditolak. '
          'Aktifkan izin penyimpanan/foto melalui Pengaturan aplikasi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Nanti'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Buka Pengaturan'),
          ),
        ],
      ),
    );
    if (buka ?? false) await bukaPengaturanAplikasi();
  }

  @override
  Widget build(BuildContext context) {
    final foto = widget.foto;
    final berkas = File(widget.pathFoto);
    return Scaffold(
      appBar: AppBar(
        title: Text(foto.judul),
        actions: [
          IconButton(
            icon: _mengekspor
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.save_alt),
            tooltip: 'Ekspor ke Galeri Publik',
            onPressed: _mengekspor ? null : _eksporKeGaleri,
          ),
        ],
      ),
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
                  'Path: ${widget.pathFoto}',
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
