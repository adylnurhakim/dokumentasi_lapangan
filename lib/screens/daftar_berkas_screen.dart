import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/dokumentasi_provider.dart';
import '../utils/format_ukuran.dart';
import 'detail_foto_screen.dart';

class DaftarBerkasScreen extends StatefulWidget {
  const DaftarBerkasScreen({super.key});
  @override
  State<DaftarBerkasScreen> createState() => _DaftarBerkasScreenState();
}

class _DaftarBerkasScreenState extends State<DaftarBerkasScreen> {
  late Future<List<(File, int, DateTime)>> _berkasFuture;
  @override
  void initState() {
    super.initState();
    _berkasFuture = _muatBerkas();
  }

  Future<List<(File, int, DateTime)>> _muatBerkas() async {
    final provider = context.read<DokumentasiProvider>();
    final berkas = await provider.daftarBerkas();
    final hasil = <(File, int, DateTime)>[];
    for (final b in berkas) {
      final stat = await b.stat();
      hasil.add((b, stat.size, stat.modified));
    }
    return hasil;
  }

  void _segarkan() {
    setState(() {
      _berkasFuture = _muatBerkas();
    });
  }

  bool _berkasGambar(String path) {
    final p = path.toLowerCase();
    return p.endsWith('.jpg') || p.endsWith('.jpeg') || p.endsWith('.png');
  }

  Future<void> _konfirmasiHapus(File berkas) async {
    final setuju = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Berkas'),
        content: Text('Hapus ${namaBerkas(berkas.path)} dari penyimpanan?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (setuju != true || !mounted) return;
    await context.read<DokumentasiProvider>().hapusBerkasDariPath(berkas.path);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Berkas dihapus dari penyimpanan.')),
    );
    _segarkan();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Daftar Berkas'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Segarkan',
            onPressed: _segarkan,
          ),
        ],
      ),
      body: FutureBuilder<List<(File, int, DateTime)>>(
        future: _berkasFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Text('Gagal membaca berkas: ${snapshot.error}'),
            );
          }
          final daftar = snapshot.data ?? [];
          if (daftar.isEmpty) {
            return const Center(
              child: Text('Belum ada berkas di penyimpanan permanen.'),
            );
          }
          return ListView.builder(
            itemCount: daftar.length,
            itemBuilder: (context, indeks) {
              final (berkas, ukuran, diubah) = daftar[indeks];
              final gambar = _berkasGambar(berkas.path);
              return ListTile(
                leading: gambar
                    ? Image.file(
                        berkas,
                        width: 56,
                        height: 56,
                        fit: BoxFit.cover,
                      )
                    : const Icon(Icons.description, size: 40),
                title: Text(namaBerkas(berkas.path)),
                subtitle: Text(
                  '${formatUkuran(ukuran)} • ${formatTanggal(diubah)}',
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.delete),
                  tooltip: 'Hapus berkas',
                  onPressed: () => _konfirmasiHapus(berkas),
                ),
                onTap: gambar
                    ? () {
                        final provider = context.read<DokumentasiProvider>();
                        final cocok = provider.daftarFoto.where(
                          (item) => item.pathTampil == berkas.path,
                        );
                        if (cocok.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Metadata foto tidak ditemukan.'),
                            ),
                          );
                          return;
                        }
                        final foto = cocok.first;
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => DetailFotoScreen(
                              foto: foto,
                              pathFoto: foto.pathTampil,
                            ),
                          ),
                        );
                      }
                    : null,
              );
            },
          );
        },
      ),
    );
  }
}