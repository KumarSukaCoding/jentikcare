import 'package:flutter_test/flutter_test.dart';
import 'package:jentikcare_final/models/kelompok_rt.dart';
import 'package:jentikcare_final/models/pemeriksaan.dart';
import 'package:jentikcare_final/models/rumah.dart';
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

  test('ABJ dihitung dari rumah aman dibanding rumah diperiksa', () {
    final s = Stat.from([rumah(null), rumah(0), rumah(2)]);

    expect(s.abj, 50.0);
    expect(Stat.abjTargetPercent, 95.0);
  });

  test('persentase 0 bila belum ada rumah', () {
    expect(Stat.from(const <Rumah>[]).persen, 0);
    expect(Stat.from(const <Rumah>[]).abj, 0);
  });

  test('model pemeriksaan menyimpan jenis penampungan dan tindakan', () {
    final pemeriksaan = Pemeriksaan(
      id: 1,
      rumahId: 2,
      tanggal: DateTime(2025, 1, 2),
      jumlahWadah: 3,
      jumlahPositif: 1,
      jenisPenampungan: const ['Bak mandi', 'Ember'],
      tindakan: 'Menguras dan menutup wadah',
      namaKader: 'Kader',
    );
    final map = pemeriksaan.toMap();
    final restored = Pemeriksaan.fromMap({'id': 1, ...map});

    expect(restored.jenisPenampungan, ['Bak mandi', 'Ember']);
    expect(restored.tindakan, 'Menguras dan menutup wadah');
  });

  test('pemeriksaan lama tanpa kolom tambahan tetap dapat dibaca', () {
    final restored = Pemeriksaan.fromMap({
      'id': 1,
      'rumah_id': 2,
      'tanggal': '2025-01-02T00:00:00.000',
      'jumlah_wadah': 3,
      'jumlah_positif': 0,
      'nama_kader': 'Kader',
    });

    expect(restored.jenisPenampungan, isEmpty);
    expect(restored.tindakan, isEmpty);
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
