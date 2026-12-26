class FotoDokumentasi {
  final String id;
  final String pathFoto;
  final String? pathPermanen;
  final String judul;
  final String keterangan;
  final DateTime waktuAmbil;
  final int? ukuranAsli;
  const FotoDokumentasi({
    required this.id,
    required this.pathFoto,
    this.pathPermanen,
    required this.judul,
    this.keterangan = '',
    required this.waktuAmbil,
    this.ukuranAsli,
  });

  /// Path yang ditampilkan UI: utamakan berkas permanen.
  String get pathTampil => pathPermanen ?? pathFoto;
  FotoDokumentasi copyWith({
    String? pathPermanen,
    String? judul,
    String? keterangan,
    int? ukuranAsli,
  }) {
    return FotoDokumentasi(
      id: id,
      pathFoto: pathFoto,
      pathPermanen: pathPermanen ?? this.pathPermanen,
      judul: judul ?? this.judul,
      keterangan: keterangan ?? this.keterangan,
      waktuAmbil: waktuAmbil,
      ukuranAsli: ukuranAsli ?? this.ukuranAsli,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'pathFoto': pathFoto,
    'pathPermanen': pathPermanen,
    'judul': judul,
    'keterangan': keterangan,
    'waktuAmbil': waktuAmbil.toIso8601String(),
    'ukuranAsli': ukuranAsli,
  };
  factory FotoDokumentasi.fromJson(Map<String, dynamic> json) {
    return FotoDokumentasi(
      id: json['id'] as String,
      pathFoto: json['pathFoto'] as String,
      pathPermanen: json['pathPermanen'] as String?,
      judul: json['judul'] as String,
      keterangan: (json['keterangan'] as String?) ?? '',
      waktuAmbil: DateTime.parse(json['waktuAmbil'] as String),
      ukuranAsli: (json['ukuranAsli'] as num?)?.toInt(),
    );
  }
}
