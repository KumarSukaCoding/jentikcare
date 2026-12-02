import 'package:flutter_test/flutter_test.dart';
import 'package:jentikcare_final/models/rumah.dart';
import 'package:jentikcare_final/models/kelompok_rt.dart';
import 'package:jentikcare_final/models/stats.dart';

Rumah rumah(int? positif) => Rumah(
  rtId: 1,
  pemilik: 'A',
  alamat: 'x',
  jumlahPeriksa: positif == null ? 0 : 1,
  lastWadah: positif == null ? null : 5,
  lastPositif: positif,
);

void main() {
  test('status rumah mengikuti pemeriksaan terbaru', () {
    expect(rumah(null).status, StatusRumah.belum);
    expect(rumah(0).status, StatusRumah.aman);
    expect(rumah(2).status, StatusRumah.positif);
  });

  test('statistik dihitung dari status rumah', () {
    final s = Stat.from([rumah(null), rumah(0), rumah(2), rumah(1)]);
    expect(s.total, 4);
    expect(s.diperiksa, 3);
    expect(s.belum, 1);
    expect(s.positif, 2);
    expect(s.aman, 1);
    expect(s.persen, 75.0);
  });

  test('persentase 0 bila belum ada rumah', () {
    expect(Stat.from(const <Rumah>[]).persen, 0);
  });

  test('rumah tanpa pemeriksaan tetap memiliki nilai riwayat null', () {
    final rumah = Rumah.fromMap({
      'id': 1,
      'rt_id': 2,
      'pemilik': 'A',
      'alamat': 'x',
      'jumlah_periksa': 0,
      'last_wadah': 0,
      'last_positif': 0,
      'last_tanggal': '',
    });

    expect(rumah.lastWadah, isNull);
    expect(rumah.lastPositif, isNull);
    expect(rumah.lastTanggal, isNull);
    expect(rumah.status, StatusRumah.belum);
  });

  test('foto rumah dan RT disimpan dalam model database', () {
    final rumah = Rumah(rtId: 1, pemilik: 'A', alamat: 'x', foto: 'rumah-foto');
    final rt = KelompokRt(wilayahId: 1, nama: 'RT 01', foto: 'rt-foto');

    expect(rumah.toMap()['foto'], 'rumah-foto');
    expect(
      Rumah.fromMap({
        'id': 1,
        'rt_id': 1,
        'pemilik': 'A',
        'alamat': 'x',
        'foto': 'rumah-foto',
      }).foto,
      'rumah-foto',
    );
    expect(rt.toMap()['foto'], 'rt-foto');
    expect(
      KelompokRt.fromMap({
        'id': 1,
        'wilayah_id': 1,
        'nama': 'RT 01',
        'foto': 'rt-foto',
      }).foto,
      'rt-foto',
    );
  });
}
