/// Mengubah ukuran byte menjadi teks B, KB, atau MB.
String formatUkuran(int byte) {
  if (byte < 1024) return '$byte B';
  if (byte < 1024 * 1024) {
    return '${(byte / 1024).toStringAsFixed(1)} KB';
  }
  return '${(byte / (1024 * 1024)).toStringAsFixed(2)} MB';
}

/// Memformat tanggal menjadi dd/MM/yyyy HH:mm.
String formatTanggal(DateTime waktu) {
  String dua(int n) => n.toString().padLeft(2, '0');
  return '${dua(waktu.day)}/${dua(waktu.month)}/${waktu.year} '
      '${dua(waktu.hour)}:${dua(waktu.minute)}';
}

/// Mengambil nama berkas dari path lengkap.
String namaBerkas(String path) => path.split('/').last;

/// Persentase penghematan ukuran dari [sebelum] ke [sesudah].
int persenHemat(int sebelum, int sesudah) {
  if (sebelum <= 0) return 0;
  return (((sebelum - sesudah) / sebelum) * 100).round();
}
