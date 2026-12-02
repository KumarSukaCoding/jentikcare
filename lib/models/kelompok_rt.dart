class KelompokRt {
  final int? id;
  final int wilayahId;
  String nama;
  String rw;
  String keterangan;
  String foto;
  final String wilayahNama;
  final int jumlahRumah;

  KelompokRt({
    this.id,
    required this.wilayahId,
    required this.nama,
    this.rw = '',
    this.keterangan = '',
    this.foto = '',
    this.wilayahNama = '',
    this.jumlahRumah = 0,
  });

  String get label => rw.isEmpty ? nama : '$nama / RW $rw';

  Map<String, Object?> toMap() => {
        'wilayah_id': wilayahId,
        'nama': nama,
        'rw': rw,
        'keterangan': keterangan,
        'foto': foto,
      };

  factory KelompokRt.fromMap(Map<String, Object?> m) => KelompokRt(
        id: m['id'] as int,
        wilayahId: m['wilayah_id'] as int,
        nama: m['nama'] as String,
        rw: (m['rw'] as String?) ?? '',
        keterangan: (m['keterangan'] as String?) ?? '',
        foto: (m['foto'] as String?) ?? '',
        wilayahNama: (m['wilayah_nama'] as String?) ?? '',
        jumlahRumah: (m['jumlah_rumah'] as int?) ?? 0,
      );
}
