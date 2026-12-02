enum StatusRumah { belum, aman, positif }

extension StatusRumahLabel on StatusRumah {
  String get label {
    switch (this) {
      case StatusRumah.belum:
        return 'Belum Diperiksa';
      case StatusRumah.aman:
        return 'Aman';
      case StatusRumah.positif:
        return 'Positif';
    }
  }
}

class Rumah {
  final int? id;
  final int rtId;
  String pemilik;
  String alamat;
  String catatan;
  String foto;

  // Data turunan dari query (join + pemeriksaan terbaru).
  final String rtNama;
  final String rw;
  final int wilayahId;
  final String wilayahNama;
  final int jumlahPeriksa;
  final int? lastWadah;
  final int? lastPositif;
  final DateTime? lastTanggal;

  Rumah({
    this.id,
    required this.rtId,
    required this.pemilik,
    required this.alamat,
    this.catatan = '',
    this.foto = '',
    this.rtNama = '',
    this.rw = '',
    this.wilayahId = 0,
    this.wilayahNama = '',
    this.jumlahPeriksa = 0,
    this.lastWadah,
    this.lastPositif,
    this.lastTanggal,
  });

  /// Belum Diperiksa jika tanpa riwayat, selain itu Aman/Positif
  /// berdasarkan pemeriksaan terbaru.
  StatusRumah get status {
    final p = lastPositif;
    if (p == null) return StatusRumah.belum;
    return p > 0 ? StatusRumah.positif : StatusRumah.aman;
  }

  String get rtLabel => rw.isEmpty ? rtNama : '$rtNama / RW $rw';

  Map<String, Object?> toMap() => {
    'rt_id': rtId,
    'pemilik': pemilik,
    'alamat': alamat,
    'catatan': catatan,
    'foto': foto,
  };

  factory Rumah.fromMap(Map<String, Object?> m) {
    final jumlahPeriksa = (m['jumlah_periksa'] as int?) ?? 0;
    return Rumah(
      id: m['id'] as int,
      rtId: m['rt_id'] as int,
      pemilik: m['pemilik'] as String,
      alamat: m['alamat'] as String,
      catatan: (m['catatan'] as String?) ?? '',
      foto: (m['foto'] as String?) ?? '',
      rtNama: (m['rt_nama'] as String?) ?? '',
      rw: (m['rw'] as String?) ?? '',
      wilayahId: (m['wilayah_id'] as int?) ?? 0,
      wilayahNama: (m['wilayah_nama'] as String?) ?? '',
      jumlahPeriksa: jumlahPeriksa,
      lastWadah: jumlahPeriksa == 0 ? null : m['last_wadah'] as int?,
      lastPositif: jumlahPeriksa == 0 ? null : m['last_positif'] as int?,
      lastTanggal: (m['last_tanggal'] as String?)?.isEmpty ?? true
          ? null
          : DateTime.tryParse(m['last_tanggal'] as String),
    );
  }
}
