import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';

import '../models/foto_dokumentasi.dart';
import '../services/kamera_service.dart';
import '../services/penyimpanan_service.dart';

class DokumentasiProvider extends ChangeNotifier {
  DokumentasiProvider({
    KameraService? kameraService,
    PenyimpananService? penyimpananService,
  }) : _kameraService = kameraService ?? KameraService(),
       _penyimpananService = penyimpananService ?? PenyimpananService();
  final KameraService _kameraService;
  final PenyimpananService _penyimpananService;
  final List<FotoDokumentasi> _daftarFoto = [];
  bool _isLoading = false;
  String? _pesanError;
  List<FotoDokumentasi> get daftarFoto => List.unmodifiable(_daftarFoto);
  bool get isLoading => _isLoading;
  String? get pesanError => _pesanError;
  void bersihkanError() {
    _pesanError = null;
    notifyListeners();
  }

  /// Mengambil foto (kamera/galeri) lalu menyimpannya permanen.
  Future<bool> ambilDanSimpanFoto({
    required bool dariKamera,
    String judul = '',
    String keterangan = '',
  }) async {
    final String? pathCache;
    try {
      pathCache = dariKamera
          ? await _kameraService.ambilDariKamera()
          : await _kameraService.pilihDariGaleri();
    } catch (e) {
      _pesanError = dariKamera
          ? 'Gagal mengambil foto: izin kamera ditolak atau kamera tidak tersedia.'
          : 'Gagal memilih foto: izin galeri ditolak atau galeri tidak tersedia.';
      notifyListeners();
      return false;
    }
    if (pathCache == null) return false; // pengguna membatalkan
    return tambahFotoDariCache(pathCache, judul: judul, keterangan: keterangan);
  }

  /// Menyalin foto dari cache ke permanen dan mencatat metadata.
  Future<bool> tambahFotoDariCache(
    String pathCache, {
    String judul = '',
    String keterangan = '',
  }) async {
    _isLoading = true;
    _pesanError = null;
    notifyListeners();
    try {
      final sekarang = DateTime.now();
      final id = sekarang.millisecondsSinceEpoch.toString();
      final hasilKompres = await _kompresFoto(pathCache, id);
      final pathPermanen = await _penyimpananService.salinKePermanen(
        hasilKompres.path,
        id,
      );
      if (hasilKompres.path != pathCache) {
        try {
          await File(hasilKompres.path).delete();
        } catch (_) {
          // Berkas sementara boleh dibiarkan bila gagal dihapus.
        }
      }
      final foto = FotoDokumentasi(
        id: id,
        pathFoto: pathCache,
        pathPermanen: pathPermanen,
        judul: judul.isEmpty ? 'Dokumentasi $id' : judul,
        keterangan: keterangan,
        waktuAmbil: sekarang,
        ukuranAsli: hasilKompres.ukuranAsli,
      );
      _daftarFoto.insert(0, foto);
      await _penyimpananService.simpanCatatanJson(_daftarFoto);
      return true;
    } catch (e) {
      _pesanError = 'Gagal menyimpan foto: $e';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Mengompres foto hasil kamera/galeri ke JPEG di direktori sementara.
  ///
  /// Mengembalikan path hasil kompresi beserta ukuran berkas asli sebelum
  /// dikompres. Bila kompresi gagal atau tidak memperkecil ukuran, berkas
  /// asli dipakai sebagai fallback agar foto tetap tersimpan.
  Future<({String path, int ukuranAsli})> _kompresFoto(
    String pathSumber,
    String id,
  ) async {
    final ukuranAsli = await File(pathSumber).length();
    try {
      final direktori = await _penyimpananService.direktoriSementara();
      final target = '${direktori.path}/kompres_$id.jpg';
      final hasil = await FlutterImageCompress.compressAndGetFile(
        pathSumber,
        target,
        quality: 80,
        minWidth: 1280,
        minHeight: 1280,
        format: CompressFormat.jpeg,
      );
      if (hasil == null) return (path: pathSumber, ukuranAsli: ukuranAsli);
      final berkas = File(hasil.path);
      if (!await berkas.exists()) {
        return (path: pathSumber, ukuranAsli: ukuranAsli);
      }
      final ukuranHasil = await berkas.length();
      if (ukuranHasil <= 0 || ukuranHasil >= ukuranAsli) {
        await berkas.delete();
        return (path: pathSumber, ukuranAsli: ukuranAsli);
      }
      return (path: berkas.path, ukuranAsli: ukuranAsli);
    } catch (e) {
      debugPrint('Kompresi foto gagal, memakai berkas asli: $e');
      return (path: pathSumber, ukuranAsli: ukuranAsli);
    }
  }

  /// Memuat ulang daftar foto dari catatan JSON penyimpanan.
  Future<void> muatDariPenyimpanan() async {
    _isLoading = true;
    notifyListeners();
    try {
      final tersimpan = await _penyimpananService.bacaCatatanJson();
      _daftarFoto.clear();
      for (final foto in tersimpan) {
        final path = foto.pathPermanen;
        if (path != null && await File(path).exists()) {
          _daftarFoto.add(foto);
        }
      }
      _daftarFoto.sort((a, b) => b.waktuAmbil.compareTo(a.waktuAmbil));
    } catch (e) {
      _pesanError = 'Gagal memuat data tersimpan: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<List<File>> daftarBerkas() => _penyimpananService.daftarBerkas();

  /// Membuat backup bertanggal dari catatan JSON sesuai data terkini.
  Future<String?> backupCatatan() async {
    try {
      await _penyimpananService.simpanCatatanJson(_daftarFoto);
      final path = await _penyimpananService.backupCatatanJson();
      _pesanError = null;
      return path;
    } catch (e) {
      _pesanError = 'Gagal membuat backup catatan: $e';
      notifyListeners();
      return null;
    }
  }

  Future<List<File>> daftarBackup() => _penyimpananService.daftarBackup();

  /// Memulihkan catatan dari berkas backup lalu memuat ulang daftar foto.
  Future<bool> pulihkanCatatan(String pathBackup) async {
    try {
      await _penyimpananService.pulihkanCatatanJson(pathBackup);
      _pesanError = null;
      await muatDariPenyimpanan();
      return _pesanError == null;
    } catch (e) {
      _pesanError = 'Gagal memulihkan catatan: $e';
      notifyListeners();
      return false;
    }
  }

  /// Menghapus foto beserta berkas permanen dan catatan JSON-nya.
  Future<void> hapusFoto(String id) async {
    final indeks = _daftarFoto.indexWhere((f) => f.id == id);
    if (indeks < 0) return;
    final foto = _daftarFoto[indeks];
    try {
      if (foto.pathPermanen != null) {
        await _penyimpananService.hapusBerkas(foto.pathPermanen!);
      }
      _daftarFoto.removeAt(indeks);
      await _penyimpananService.simpanCatatanJson(_daftarFoto);
    } catch (e) {
      _pesanError = 'Gagal menghapus foto: $e';
    }
    notifyListeners();
  }

  /// Menghapus berkas dari DaftarBerkasScreen berdasarkan path.
  Future<void> hapusBerkasDariPath(String path) async {
    final cocok = _daftarFoto.where((f) => f.pathPermanen == path);
    if (cocok.isNotEmpty) {
      await hapusFoto(cocok.first.id);
      return;
    }
    await _penyimpananService.hapusBerkas(path);
    notifyListeners();
  }

  Future<void> perbaruiKeterangan(String id, String keterangan) async {
    final indeks = _daftarFoto.indexWhere((f) => f.id == id);
    if (indeks < 0) return;
    _daftarFoto[indeks] = _daftarFoto[indeks].copyWith(keterangan: keterangan);
    await _penyimpananService.simpanCatatanJson(_daftarFoto);
    notifyListeners();
  }
}
