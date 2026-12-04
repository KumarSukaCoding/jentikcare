import 'dart:convert';

class Pemeriksaan {
  final int? id;
  final int rumahId;
  DateTime tanggal;
  int jumlahWadah;
  int jumlahPositif;
  final List<String> jenisPenampungan;
  String tindakan;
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
    this.jenisPenampungan = const [],
    this.tindakan = '',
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
    'jenis_penampungan': jsonEncode(jenisPenampungan),
    'tindakan': tindakan,
    'nama_kader': namaKader,
    'catatan': catatan,
  };

  factory Pemeriksaan.fromMap(Map<String, Object?> m) {
    final rtNama = (m['rt_nama'] as String?) ?? '';
    final rw = (m['rw'] as String?) ?? '';
    final rawJenis = m['jenis_penampungan'];
    final List<String> jenisPenampungan;
    if (rawJenis == null || rawJenis == '') {
      jenisPenampungan = const [];
    } else if (rawJenis is List) {
      jenisPenampungan = rawJenis.map((value) => value as String).toList();
    } else {
      final decoded = jsonDecode(rawJenis as String);
      if (decoded is! List || decoded.any((value) => value is! String)) {
        throw const FormatException(
          'Data jenis penampungan pada pemeriksaan tidak valid.',
        );
      }
      jenisPenampungan = decoded.cast<String>();
    }
    return Pemeriksaan(
      id: m['id'] as int,
      rumahId: m['rumah_id'] as int,
      tanggal: DateTime.parse(m['tanggal'] as String),
      jumlahWadah: m['jumlah_wadah'] as int,
      jumlahPositif: m['jumlah_positif'] as int,
      jenisPenampungan: jenisPenampungan,
      tindakan: (m['tindakan'] as String?) ?? '',
      namaKader: m['nama_kader'] as String,
      catatan: (m['catatan'] as String?) ?? '',
      pemilik: (m['pemilik'] as String?) ?? '',
      rtNama: rw.isEmpty ? rtNama : '$rtNama / RW $rw',
    );
  }
}
