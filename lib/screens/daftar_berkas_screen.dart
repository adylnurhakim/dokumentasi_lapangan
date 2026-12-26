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

enum _UrutanBerkas {
  tanggalTerbaru('Tanggal terbaru'),
  tanggalTerlama('Tanggal terlama'),
  ukuranTerbesar('Ukuran terbesar'),
  ukuranTerkecil('Ukuran terkecil');

  const _UrutanBerkas(this.label);
  final String label;
}

class _DaftarBerkasScreenState extends State<DaftarBerkasScreen> {
  late Future<List<(File, int, DateTime, int?)>> _berkasFuture;
  final TextEditingController _cariController = TextEditingController();
  String _kataKunci = '';
  _UrutanBerkas _urutan = _UrutanBerkas.tanggalTerbaru;
  @override
  void initState() {
    super.initState();
    _berkasFuture = _muatBerkas();
  }

  @override
  void dispose() {
    _cariController.dispose();
    super.dispose();
  }

  Future<List<(File, int, DateTime, int?)>> _muatBerkas() async {
    final provider = context.read<DokumentasiProvider>();
    final berkas = await provider.daftarBerkas();
    final ukuranAsliPerPath = <String, int?>{
      for (final foto in provider.daftarFoto)
        if (foto.pathPermanen != null) foto.pathPermanen!: foto.ukuranAsli,
    };
    final hasil = <(File, int, DateTime, int?)>[];
    for (final b in berkas) {
      final stat = await b.stat();
      hasil.add((b, stat.size, stat.modified, ukuranAsliPerPath[b.path]));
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

  void _hapusPencarian() {
    _cariController.clear();
    setState(() => _kataKunci = '');
  }

  List<(File, int, DateTime, int?)> _saring(
    List<(File, int, DateTime, int?)> daftar,
  ) {
    final kataKunci = _kataKunci.trim().toLowerCase();
    if (kataKunci.isEmpty) return daftar;
    return daftar
        .where(
          (berkas) =>
              namaBerkas(berkas.$1.path).toLowerCase().contains(kataKunci),
        )
        .toList();
  }

  List<(File, int, DateTime, int?)> _urutkan(
    List<(File, int, DateTime, int?)> daftar,
  ) {
    final salinan = List<(File, int, DateTime, int?)>.of(daftar);
    salinan.sort((a, b) {
      return switch (_urutan) {
        _UrutanBerkas.tanggalTerbaru => b.$3.compareTo(a.$3),
        _UrutanBerkas.tanggalTerlama => a.$3.compareTo(b.$3),
        _UrutanBerkas.ukuranTerbesar => b.$2.compareTo(a.$2),
        _UrutanBerkas.ukuranTerkecil => a.$2.compareTo(b.$2),
      };
    });
    return salinan;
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

  void _tampilkanPesan(String pesan) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(pesan)));
  }

  Future<void> _buatBackup() async {
    final provider = context.read<DokumentasiProvider>();
    final path = await provider.backupCatatan();
    if (!mounted) return;
    if (path == null) {
      _tampilkanPesan(provider.pesanError ?? 'Gagal membuat backup catatan.');
      return;
    }
    _tampilkanPesan('Backup dibuat: ${namaBerkas(path)}');
    _segarkan();
  }

  Future<void> _pilihBackupUntukDipulihkan() async {
    final provider = context.read<DokumentasiProvider>();
    final List<File> daftar;
    try {
      daftar = await provider.daftarBackup();
    } catch (e) {
      if (!mounted) return;
      _tampilkanPesan('Gagal membaca daftar backup: $e');
      return;
    }
    final info = <(File, int, DateTime)>[];
    for (final berkas in daftar) {
      try {
        final stat = await berkas.stat();
        info.add((berkas, stat.size, stat.modified));
      } catch (_) {
        // Lewati berkas backup yang gagal dibaca.
      }
    }
    if (!mounted) return;
    if (info.isEmpty) {
      _tampilkanPesan('Belum ada berkas backup catatan.');
      return;
    }
    final terpilih = await showDialog<String>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: const Text('Pulihkan Catatan dari Backup'),
        children: [
          for (final (berkas, ukuran, diubah) in info)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(dialogContext, berkas.path),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      namaBerkas(berkas.path),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${formatUkuran(ukuran)} • ${formatTanggal(diubah)}',
                      style: Theme.of(dialogContext).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
    if (terpilih == null || !mounted) return;
    final yakin = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Pulihkan Catatan?'),
        content: Text(
          'Catatan aktif akan diganti dengan ${namaBerkas(terpilih)}. '
          'Foto yang berkasnya tidak ditemukan akan disaring.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Pulihkan'),
          ),
        ],
      ),
    );
    if (yakin != true || !mounted) return;
    final berhasil = await provider.pulihkanCatatan(terpilih);
    if (!mounted) return;
    if (berhasil) {
      _tampilkanPesan('Catatan berhasil dipulihkan dari backup.');
      _segarkan();
    } else {
      _tampilkanPesan(provider.pesanError ?? 'Gagal memulihkan catatan.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Daftar Berkas'),
        actions: [
          PopupMenuButton<_UrutanBerkas>(
            icon: const Icon(Icons.sort),
            tooltip: 'Urutkan berkas',
            initialValue: _urutan,
            onSelected: (urutan) => setState(() => _urutan = urutan),
            itemBuilder: (context) => [
              for (final urutan in _UrutanBerkas.values)
                CheckedPopupMenuItem<_UrutanBerkas>(
                  value: urutan,
                  checked: urutan == _urutan,
                  child: Text(urutan.label),
                ),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Segarkan',
            onPressed: _segarkan,
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            tooltip: 'Backup & pulihkan catatan',
            onSelected: (nilai) {
              if (nilai == 'backup') {
                _buatBackup();
              } else if (nilai == 'pulihkan') {
                _pilihBackupUntukDipulihkan();
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'backup',
                child: Row(
                  children: [
                    Icon(Icons.backup_outlined),
                    SizedBox(width: 12),
                    Text('Backup catatan JSON'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'pulihkan',
                child: Row(
                  children: [
                    Icon(Icons.restore),
                    SizedBox(width: 12),
                    Text('Pulihkan dari backup'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: TextField(
              controller: _cariController,
              onChanged: (nilai) => setState(() => _kataKunci = nilai),
              decoration: InputDecoration(
                hintText: 'Cari nama berkas',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _kataKunci.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        tooltip: 'Hapus pencarian',
                        onPressed: _hapusPencarian,
                      ),
                border: const OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ),
          Expanded(
            child: FutureBuilder<List<(File, int, DateTime, int?)>>(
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
                final semua = snapshot.data ?? [];
                if (semua.isEmpty) {
                  return const Center(
                    child: Text('Belum ada berkas di penyimpanan permanen.'),
                  );
                }
                final daftar = _urutkan(_saring(semua));
                if (daftar.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'Tidak ada berkas yang cocok dengan "$_kataKunci".',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }
                return ListView.builder(
                  itemCount: daftar.length,
                  itemBuilder: (context, indeks) {
                    final (berkas, ukuran, diubah, ukuranAsli) = daftar[indeks];
                    final perbandingan = ukuranAsli == null
                        ? ''
                        : '\nAsli ${formatUkuran(ukuranAsli)} → '
                              '${formatUkuran(ukuran)} '
                              '(hemat ${persenHemat(ukuranAsli, ukuran)}%)';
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
                        '${formatUkuran(ukuran)} • ${formatTanggal(diubah)}'
                        '$perbandingan',
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete),
                        tooltip: 'Hapus berkas',
                        onPressed: () => _konfirmasiHapus(berkas),
                      ),
                      onTap: gambar
                          ? () {
                              final provider = context
                                  .read<DokumentasiProvider>();
                              final cocok = provider.daftarFoto.where(
                                (item) => item.pathTampil == berkas.path,
                              );
                              if (cocok.isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Metadata foto tidak ditemukan.',
                                    ),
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
          ),
        ],
      ),
    );
  }
}
