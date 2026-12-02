class Wilayah {
  final int? id;
  String nama;
  String keterangan;
  final int jumlahRt;
  final int jumlahRumah;

  Wilayah({
    this.id,
    required this.nama,
    this.keterangan = '',
    this.jumlahRt = 0,
    this.jumlahRumah = 0,
  });

  Map<String, Object?> toMap() => {'nama': nama, 'keterangan': keterangan};

  factory Wilayah.fromMap(Map<String, Object?> m) => Wilayah(
        id: m['id'] as int,
        nama: m['nama'] as String,
        keterangan: (m['keterangan'] as String?) ?? '',
        jumlahRt: (m['jumlah_rt'] as int?) ?? 0,
        jumlahRumah: (m['jumlah_rumah'] as int?) ?? 0,
      );
}
