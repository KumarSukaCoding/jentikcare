class Pemeriksaan {
  final int? id;
  final int rumahId;
  DateTime tanggal;
  int jumlahWadah;
  int jumlahPositif;
  String namaKader;
  String catatan;

  // Hanya untuk tampilan (daftar pemeriksaan terbaru).
  final String pemilik;
  final String rtNama;

  Pemeriksaan({
    this.id,
    required this.rumahId,
    required this.tanggal,
    required this.jumlahWadah,
    required this.jumlahPositif,
    required this.namaKader,
    this.catatan = '',
    this.pemilik = '',
    this.rtNama = '',
  });

  bool get positif => jumlahPositif > 0;

  Map<String, Object?> toMap() => {
        'rumah_id': rumahId,
        'tanggal': tanggal.toIso8601String(),
        'jumlah_wadah': jumlahWadah,
        'jumlah_positif': jumlahPositif,
        'nama_kader': namaKader,
        'catatan': catatan,
      };

  factory Pemeriksaan.fromMap(Map<String, Object?> m) {
    final rtNama = (m['rt_nama'] as String?) ?? '';
    final rw = (m['rw'] as String?) ?? '';
    return Pemeriksaan(
      id: m['id'] as int,
      rumahId: m['rumah_id'] as int,
      tanggal: DateTime.parse(m['tanggal'] as String),
      jumlahWadah: m['jumlah_wadah'] as int,
      jumlahPositif: m['jumlah_positif'] as int,
      namaKader: m['nama_kader'] as String,
      catatan: (m['catatan'] as String?) ?? '',
      pemilik: (m['pemilik'] as String?) ?? '',
      rtNama: rw.isEmpty ? rtNama : '$rtNama / RW $rw',
    );
  }
}
