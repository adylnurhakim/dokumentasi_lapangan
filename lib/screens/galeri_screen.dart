import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/foto_dokumentasi.dart';
import '../providers/dokumentasi_provider.dart';
import '../utils/izin_perangkat.dart';
import '../widgets/empty_state.dart';
import '../widgets/foto_card.dart';
import 'detail_foto_screen.dart';
import 'kamera_preview_screen.dart';

/// Pilihan pengurutan galeri.
enum _UrutanGaleri { terbaru, terlama, judulAZ, judulZA }

/// Layar utama: galeri foto dokumentasi lapangan.
class GaleriScreen extends StatefulWidget {
  const GaleriScreen({super.key});

  @override
  State<GaleriScreen> createState() => _GaleriScreenState();
}

class _GaleriScreenState extends State<GaleriScreen> {
  final Set<String> _terpilih = {};
  final TextEditingController _cariController = TextEditingController();
  String _kataKunci = '';
  _UrutanGaleri _urutan = _UrutanGaleri.terbaru;

  bool get _modeSeleksi => _terpilih.isNotEmpty;

  @override
  void dispose() {
    _cariController.dispose();
    super.dispose();
  }

  void _togglePilih(String id) {
    setState(() {
      if (!_terpilih.add(id)) {
        _terpilih.remove(id);
      }
    });
  }

  void _keluarModeSeleksi() {
    setState(() {
      _terpilih.clear();
    });
  }

  void _hapusPencarian() {
    _cariController.clear();
    setState(() => _kataKunci = '');
  }

  List<FotoDokumentasi> _daftarTampil(List<FotoDokumentasi> daftarFoto) {
    final kataKunci = _kataKunci.trim().toLowerCase();
    final hasil = daftarFoto
        .where((foto) => foto.judul.toLowerCase().contains(kataKunci))
        .toList();
    switch (_urutan) {
      case _UrutanGaleri.terbaru:
        hasil.sort((a, b) => b.waktuAmbil.compareTo(a.waktuAmbil));
        break;
      case _UrutanGaleri.terlama:
        hasil.sort((a, b) => a.waktuAmbil.compareTo(b.waktuAmbil));
        break;
      case _UrutanGaleri.judulAZ:
        hasil.sort(
          (a, b) => a.judul.toLowerCase().compareTo(b.judul.toLowerCase()),
        );
        break;
      case _UrutanGaleri.judulZA:
        hasil.sort(
          (a, b) => b.judul.toLowerCase().compareTo(a.judul.toLowerCase()),
        );
        break;
    }
    return hasil;
  }

  @override
  Widget build(BuildContext context) {
    final sedangMemuat = context.watch<DokumentasiProvider>().sedangMemuat;
    return Scaffold(
      appBar: _modeSeleksi ? _appBarSeleksi() : _appBarNormal(),
      body: Consumer<DokumentasiProvider>(
        builder: (context, provider, child) {
          if (provider.kosong) return const EmptyState();
          final daftarTampil = _daftarTampil(provider.daftarFoto);
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: TextField(
                  controller: _cariController,
                  onChanged: (nilai) => setState(() => _kataKunci = nilai),
                  decoration: InputDecoration(
                    hintText: 'Cari judul foto',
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
                child: daftarTampil.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            'Tidak ada foto dengan judul "$_kataKunci".',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      )
                    : GridView.builder(
                        padding: const EdgeInsets.all(16),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 0.85,
                        ),
                        itemCount: daftarTampil.length,
                        itemBuilder: (context, indeks) {
                          final foto = daftarTampil[indeks];
                          return _itemGaleri(context, provider, foto);
                        },
                      ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: _modeSeleksi
          ? null
          : FloatingActionButton(
              onPressed: sedangMemuat
                  ? null
                  : () => _tampilkanPilihanSumber(context),
              tooltip: 'Tambah foto',
              child: sedangMemuat
                  ? const CircularProgressIndicator()
                  : const Icon(Icons.add_a_photo),
            ),
    );
  }

  AppBar _appBarNormal() {
    return AppBar(
      title: const Text('Dokumentasi Lapangan'),
      backgroundColor: Colors.deepPurple,
      foregroundColor: Colors.white,
      actions: [
        PopupMenuButton<_UrutanGaleri>(
          tooltip: 'Urutkan',
          icon: const Icon(Icons.sort),
          initialValue: _urutan,
          onSelected: (urutan) => setState(() => _urutan = urutan),
          itemBuilder: (context) => [
            _menuUrutan(_UrutanGaleri.terbaru, 'Terbaru'),
            _menuUrutan(_UrutanGaleri.terlama, 'Terlama'),
            _menuUrutan(_UrutanGaleri.judulAZ, 'Judul A-Z'),
            _menuUrutan(_UrutanGaleri.judulZA, 'Judul Z-A'),
          ],
        ),
      ],
    );
  }

  PopupMenuItem<_UrutanGaleri> _menuUrutan(
    _UrutanGaleri nilai,
    String label,
  ) {
    final dipilih = _urutan == nilai;
    return PopupMenuItem<_UrutanGaleri>(
      value: nilai,
      child: Row(
        children: [
          SizedBox(
            width: 24,
            child: dipilih ? const Icon(Icons.check, size: 18) : null,
          ),
          Text(label),
        ],
      ),
    );
  }

  AppBar _appBarSeleksi() {
    final fotoTerpilih = _terpilih.length == 1
        ? _cariFoto(_terpilih.first)
        : null;
    return AppBar(
      leading: IconButton(
        icon: const Icon(Icons.close),
        tooltip: 'Batal pilih',
        onPressed: _keluarModeSeleksi,
      ),
      title: Text('${_terpilih.length} foto dipilih'),
      backgroundColor: Colors.deepPurple,
      foregroundColor: Colors.white,
      actions: [
        if (fotoTerpilih != null)
          IconButton(
            icon: const Icon(Icons.edit),
            tooltip: 'Ubah Judul',
            onPressed: () => _ubahJudul(
              context,
              context.read<DokumentasiProvider>(),
              fotoTerpilih,
            ),
          ),
        IconButton(
          icon: const Icon(Icons.delete),
          tooltip: 'Hapus terpilih',
          onPressed: _hapusTerpilih,
        ),
      ],
    );
  }

  FotoDokumentasi? _cariFoto(String id) {
    final daftar = context.read<DokumentasiProvider>().daftarFoto;
    for (final foto in daftar) {
      if (foto.id == id) return foto;
    }
    return null;
  }

  Widget _itemGaleri(
    BuildContext context,
    DokumentasiProvider provider,
    FotoDokumentasi foto,
  ) {
    return Dismissible(
      key: ValueKey(foto.id),
      direction: _modeSeleksi
          ? DismissDirection.none
          : DismissDirection.endToStart,
      background: Container(
        color: Colors.red,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      confirmDismiss: (_) => _konfirmasiHapus(context, foto),
      onDismissed: (_) {
        provider.hapusFoto(foto.id);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Foto "${foto.judul}" dihapus')),
        );
      },
      child: FotoCard(
        foto: foto,
        terpilih: _terpilih.contains(foto.id),
        onTap: _modeSeleksi
            ? () => _togglePilih(foto.id)
            : () => _bukaDetail(context, foto),
        onLongPress: () => _togglePilih(foto.id),
      ),
    );
  }

  void _bukaDetail(BuildContext context, FotoDokumentasi foto) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DetailFotoScreen(foto: foto, pathFoto: foto.pathFoto),
      ),
    );
  }

  Future<bool> _konfirmasiHapus(
    BuildContext context,
    FotoDokumentasi foto,
  ) async {
    final hasil = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Foto'),
        content: Text('Hapus foto "${foto.judul}" dari galeri?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    return hasil ?? false;
  }

  Future<void> _hapusTerpilih() async {
    final jumlah = _terpilih.length;
    if (jumlah == 0) return;

    final yakin = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Foto'),
        content: Text('Hapus $jumlah foto terpilih dari galeri?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (yakin != true) return;
    if (!mounted) return;

    final provider = context.read<DokumentasiProvider>();
    provider.hapusBanyak(Set.of(_terpilih));
    setState(() {
      _terpilih.clear();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$jumlah foto dihapus')),
    );
  }

  Future<void> _ubahJudul(
    BuildContext context,
    DokumentasiProvider provider,
    FotoDokumentasi foto,
  ) async {
    final judulBaru = await showDialog<String>(
      context: context,
      builder: (_) => _UbahJudulDialog(judulAwal: foto.judul),
    );
    if (judulBaru == null) return;

    provider.ubahJudul(foto.id, judulBaru);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Judul diubah menjadi "$judulBaru"')),
    );
  }

  void _tampilkanPilihanSumber(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: const Text('Ambil dari Kamera'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _tambahFoto(context, dariKamera: true);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Pilih dari Galeri'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _tambahFoto(context, dariKamera: false);
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Kamera Langsung'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const KameraPreviewScreen(),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _tambahFoto(
    BuildContext context, {
    required bool dariKamera,
  }) async {
    final status = dariKamera
        ? await mintaIzinKamera()
        : await mintaIzinGaleri();
    if (!context.mounted) return;
    if (status == StatusIzin.ditolak) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Izin ditolak. Aktifkan izin untuk melanjutkan.'),
        ),
      );
      return;
    }
    if (status == StatusIzin.ditolakPermanen) {
      await _tampilkanDialogPengaturan(context);
      return;
    }
    final provider = context.read<DokumentasiProvider>();
    if (dariKamera) {
      await provider.tambahDariKamera();
    } else {
      await provider.tambahDariGaleri();
    }
  }

  Future<void> _tampilkanDialogPengaturan(BuildContext context) async {
    final buka = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Izin Diperlukan'),
        content: const Text(
          'Izin kamera/galeri ditolak permanen. '
          'Aktifkan izin melalui Pengaturan aplikasi.',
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
}

class _UbahJudulDialog extends StatefulWidget {
  const _UbahJudulDialog({required this.judulAwal});

  final String judulAwal;

  @override
  State<_UbahJudulDialog> createState() => _UbahJudulDialogState();
}

class _UbahJudulDialogState extends State<_UbahJudulDialog> {
  late final TextEditingController _controller;
  String? _pesanError;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.judulAwal);
    _controller.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _controller.text.length,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _simpan() {
    final judulBaru = _controller.text.trim();
    if (judulBaru.isEmpty) {
      setState(() {
        _pesanError = 'Judul tidak boleh kosong.';
      });
      return;
    }
    Navigator.of(context).pop(judulBaru);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Ubah Judul'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: 60,
        decoration: InputDecoration(
          labelText: 'Judul foto',
          hintText: 'Masukkan judul baru',
          errorText: _pesanError,
        ),
        textInputAction: TextInputAction.done,
        onChanged: (_) {
          if (_pesanError != null) {
            setState(() => _pesanError = null);
          }
        },
        onSubmitted: (_) => _simpan(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        TextButton(onPressed: _simpan, child: const Text('Simpan')),
      ],
    );
  }
}
