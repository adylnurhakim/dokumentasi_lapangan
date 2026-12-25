import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/foto_dokumentasi.dart';
import '../providers/dokumentasi_provider.dart';
import '../utils/izin_perangkat.dart';

/// Layar pratinjau kamera langsung (live preview) dengan package camera.
class KameraPreviewScreen extends StatefulWidget {
  const KameraPreviewScreen({super.key});

  @override
  State<KameraPreviewScreen> createState() => _KameraPreviewScreenState();
}

class _KameraPreviewScreenState extends State<KameraPreviewScreen> {
  CameraController? _controller;
  bool _memuat = true;
  bool _mengambilFoto = false;
  bool _izinDitolakPermanen = false;
  String? _pesanError;

  @override
  void initState() {
    super.initState();
    _inisialisasiKamera();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _inisialisasiKamera() async {
    if (!_memuat || _pesanError != null || _izinDitolakPermanen) {
      setState(() {
        _memuat = true;
        _pesanError = null;
        _izinDitolakPermanen = false;
      });
    }

    try {
      final status = await mintaIzinKamera();
      if (!mounted) return;

      if (status == StatusIzin.ditolak) {
        setState(() {
          _memuat = false;
          _pesanError =
              'Izin kamera ditolak. Kamera langsung memerlukan izin kamera '
              'untuk menampilkan pratinjau.';
        });
        return;
      }
      if (status == StatusIzin.ditolakPermanen) {
        setState(() {
          _memuat = false;
          _izinDitolakPermanen = true;
          _pesanError =
              'Izin kamera ditolak permanen. Aktifkan izin kamera melalui '
              'Pengaturan aplikasi.';
        });
        return;
      }

      final daftarKamera = await availableCameras();
      if (!mounted) return;
      if (daftarKamera.isEmpty) {
        setState(() {
          _memuat = false;
          _pesanError = 'Kamera tidak tersedia pada perangkat ini.';
        });
        return;
      }

      final kameraBelakang = daftarKamera.firstWhere(
        (kamera) => kamera.lensDirection == CameraLensDirection.back,
        orElse: () => daftarKamera.first,
      );

      final controller = CameraController(
        kameraBelakang,
        ResolutionPreset.high,
        enableAudio: false,
      );
      try {
        await controller.initialize();
      } catch (_) {
        await controller.dispose();
        rethrow;
      }
      if (!mounted) {
        await controller.dispose();
        return;
      }

      setState(() {
        _controller = controller;
        _memuat = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _memuat = false;
        _pesanError = 'Gagal membuka kamera: $error';
      });
    }
  }

  Future<void> _ambilFoto() async {
    final controller = _controller;
    if (controller == null || _mengambilFoto) return;

    setState(() => _mengambilFoto = true);
    try {
      final hasil = await controller.takePicture();
      if (!mounted) return;

      final provider = context.read<DokumentasiProvider>();
      provider.tambahFoto(FotoDokumentasi.dariPath(hasil.path));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Foto disimpan ke galeri')),
      );
      Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;
      setState(() => _mengambilFoto = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengambil foto: $error')),
      );
    }
  }

  Future<void> _bukaPengaturan() async {
    await bukaPengaturanAplikasi();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Kamera Langsung'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
      ),
      body: _bangunIsi(),
    );
  }

  Widget _bangunIsi() {
    if (_memuat) {
      return const Center(child: CircularProgressIndicator());
    }

    final pesanError = _pesanError;
    if (pesanError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.no_photography_outlined,
                size: 64,
                color: Colors.white70,
              ),
              const SizedBox(height: 16),
              Text(
                pesanError,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 16),
              if (_izinDitolakPermanen) ...[
                FilledButton.icon(
                  onPressed: _bukaPengaturan,
                  icon: const Icon(Icons.settings),
                  label: const Text('Buka Pengaturan'),
                ),
                const SizedBox(height: 8),
              ],
              OutlinedButton.icon(
                onPressed: _inisialisasiKamera,
                icon: const Icon(Icons.refresh),
                label: const Text('Coba Lagi'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final controller = _controller;
    if (controller == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return Column(
      children: [
        Expanded(
          child: Center(child: CameraPreview(controller)),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _mengambilFoto ? null : _ambilFoto,
                icon: _mengambilFoto
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.camera_alt),
                label: Text(_mengambilFoto ? 'Menyimpan...' : 'Ambil Foto'),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
