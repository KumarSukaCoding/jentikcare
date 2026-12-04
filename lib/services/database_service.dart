import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/kelompok_rt.dart';
import '../models/pemeriksaan.dart';
import '../models/rumah.dart';
import '../models/wilayah.dart';

/// Penyimpanan SQLite dengan relasi:
/// wilayah 1-N kelompok_rt 1-N rumah 1-N pemeriksaan (ON DELETE CASCADE).
class DatabaseService {
  DatabaseService._();

  static Database? _db;

  static String get _uid => FirebaseAuth.instance.currentUser?.uid ?? '';

  static Future<Database> get db async => _db ??= await _open();

  static Future<Database> _open() async {
    final String path;
    if (kIsWeb) {
      path = 'jentikcare.db';
    } else {
      path = join(await getDatabasesPath(), 'jentikcare.db');
    }
    return openDatabase(
      path,
      version: 4,
      onConfigure: (d) => d.execute('PRAGMA foreign_keys = ON'),
      onCreate: (d, version) async {
        await d.execute('''
CREATE TABLE wilayah (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  nama TEXT NOT NULL,
  keterangan TEXT NOT NULL DEFAULT '',
  owner_uid TEXT NOT NULL DEFAULT '',
  cloud_id TEXT
)''');
        await d.execute('''
CREATE TABLE kelompok_rt (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  wilayah_id INTEGER NOT NULL,
  nama TEXT NOT NULL,
  rw TEXT NOT NULL DEFAULT '',
  keterangan TEXT NOT NULL DEFAULT '',
  foto TEXT NOT NULL DEFAULT '',
  owner_uid TEXT NOT NULL DEFAULT '',
  cloud_id TEXT,
  FOREIGN KEY (wilayah_id) REFERENCES wilayah(id) ON DELETE CASCADE
)''');
        await d.execute('''
CREATE TABLE rumah (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  rt_id INTEGER NOT NULL,
  pemilik TEXT NOT NULL,
  alamat TEXT NOT NULL,
  catatan TEXT NOT NULL DEFAULT '',
  foto TEXT NOT NULL DEFAULT '',
  owner_uid TEXT NOT NULL DEFAULT '',
  cloud_id TEXT,
  FOREIGN KEY (rt_id) REFERENCES kelompok_rt(id) ON DELETE CASCADE
)''');
        await d.execute('''
CREATE TABLE pemeriksaan (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  rumah_id INTEGER NOT NULL,
  tanggal TEXT NOT NULL,
  jumlah_wadah INTEGER NOT NULL CHECK (jumlah_wadah >= 0),
  jumlah_positif INTEGER NOT NULL CHECK (jumlah_positif >= 0),
  jenis_penampungan TEXT NOT NULL DEFAULT '[]',
  tindakan TEXT NOT NULL DEFAULT '',
  nama_kader TEXT NOT NULL,
  catatan TEXT NOT NULL DEFAULT '',
  owner_uid TEXT NOT NULL DEFAULT '',
  cloud_id TEXT,
  CHECK (jumlah_positif <= jumlah_wadah),
  FOREIGN KEY (rumah_id) REFERENCES rumah(id) ON DELETE CASCADE
)''');
        await d.execute(
          'CREATE INDEX idx_rt_wilayah ON kelompok_rt(wilayah_id)',
        );
        await d.execute('CREATE INDEX idx_rumah_rt ON rumah(rt_id)');
        await d.execute(
          'CREATE INDEX idx_periksa_rumah ON pemeriksaan(rumah_id)',
        );
      },
      onUpgrade: (d, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _ensureColumn(
            d,
            'kelompok_rt',
            'foto',
            "foto TEXT NOT NULL DEFAULT ''",
          );
          await _ensureColumn(
            d,
            'rumah',
            'foto',
            "foto TEXT NOT NULL DEFAULT ''",
          );
        }
        if (oldVersion < 3) {
          for (final table in [
            'wilayah',
            'kelompok_rt',
            'rumah',
            'pemeriksaan',
          ]) {
            await _ensureColumn(
              d,
              table,
              'owner_uid',
              "owner_uid TEXT NOT NULL DEFAULT ''",
            );
            await _ensureColumn(d, table, 'cloud_id', 'cloud_id TEXT');
          }
        }
        if (oldVersion < 4) {
          await _ensureColumn(
            d,
            'pemeriksaan',
            'jenis_penampungan',
            "jenis_penampungan TEXT NOT NULL DEFAULT '[]'",
          );
          await _ensureColumn(
            d,
            'pemeriksaan',
            'tindakan',
            "tindakan TEXT NOT NULL DEFAULT ''",
          );
        }
      },
    );
  }

  static Future<void> _ensureColumn(
    Database d,
    String table,
    String column,
    String definition,
  ) async {
    final columns = await d.rawQuery('PRAGMA table_info($table)');
    final exists = columns.any((row) => row['name'] == column);
    if (!exists) {
      await d.execute('ALTER TABLE $table ADD COLUMN $definition');
    }
  }

  static Future<Map<String, List<Map<String, Object?>>>>
  exportLocalDataForMigration() async {
    final d = await db;
    final uid = _uid;
    final tables = <String>['wilayah', 'kelompok_rt', 'rumah', 'pemeriksaan'];
    final result = <String, List<Map<String, Object?>>>{};
    for (final table in tables) {
      final rows = await d.query(
        table,
        where: "owner_uid = ? OR owner_uid = ''",
        whereArgs: [uid],
        orderBy: 'id ASC',
      );
      result[table] = rows
          .map((row) => Map<String, Object?>.from(row))
          .toList();
    }
    return result;
  }

  static Future<void> claimMigratedRows(
    String uid,
    Map<String, Map<String, String>> documentIds,
  ) async {
    final d = await db;
    await d.transaction((txn) async {
      for (final table in ['wilayah', 'kelompok_rt', 'rumah', 'pemeriksaan']) {
        for (final entry
            in documentIds[table]?.entries ??
                const <MapEntry<String, String>>[]) {
          await txn.update(
            table,
            {'owner_uid': uid, 'cloud_id': entry.value},
            where: 'id = ? AND (owner_uid = ? OR owner_uid = \'\')',
            whereArgs: [int.parse(entry.key), uid],
          );
        }
      }
    });
  }

  static Future<int> importCloudData(
    String uid,
    Map<String, List<Map<String, Object?>>> cloudData,
  ) async {
    final d = await db;
    return d.transaction((txn) async {
      final localIds = <String, Map<String, int>>{
        'wilayah': {},
        'kelompok_rt': {},
        'rumah': {},
      };
      var imported = 0;

      for (final document in cloudData['wilayah'] ?? const []) {
        final cloudId = document['cloud_id'] as String;
        final result = await _findOrInsertCloudRow(
          txn,
          'wilayah',
          uid,
          cloudId,
          {
            'nama': document['nama'] as String,
            'keterangan': document['keterangan'] as String? ?? '',
          },
        );
        localIds['wilayah']![cloudId] = result.id;
        if (result.inserted) imported++;
      }

      for (final document in cloudData['kelompok_rt'] ?? const []) {
        final cloudId = document['cloud_id'] as String;
        final parentCloudId = document['wilayahId'] as String;
        final wilayahId = localIds['wilayah']![parentCloudId];
        if (wilayahId == null) {
          throw StateError('Wilayah Firestore $parentCloudId tidak ditemukan.');
        }
        final result = await _findOrInsertCloudRow(
          txn,
          'kelompok_rt',
          uid,
          cloudId,
          {
            'wilayah_id': wilayahId,
            'nama': document['nama'] as String,
            'rw': document['rw'] as String? ?? '',
            'keterangan': document['keterangan'] as String? ?? '',
            'foto': document['foto'] as String? ?? '',
          },
        );
        await _updateCloudPhoto(
          txn,
          'kelompok_rt',
          uid,
          cloudId,
          document['foto'],
        );
        localIds['kelompok_rt']![cloudId] = result.id;
        if (result.inserted) imported++;
      }

      for (final document in cloudData['rumah'] ?? const []) {
        final cloudId = document['cloud_id'] as String;
        final parentCloudId = document['rtId'] as String;
        final rtId = localIds['kelompok_rt']![parentCloudId];
        if (rtId == null) {
          throw StateError(
            'Kelompok RT Firestore $parentCloudId tidak ditemukan.',
          );
        }
        final result = await _findOrInsertCloudRow(txn, 'rumah', uid, cloudId, {
          'rt_id': rtId,
          'pemilik': document['pemilik'] as String,
          'alamat': document['alamat'] as String,
          'catatan': document['catatan'] as String? ?? '',
          'foto': document['foto'] as String? ?? '',
        });
        await _updateCloudPhoto(txn, 'rumah', uid, cloudId, document['foto']);
        localIds['rumah']![cloudId] = result.id;
        if (result.inserted) imported++;
      }

      for (final document in cloudData['pemeriksaan'] ?? const []) {
        final cloudId = document['cloud_id'] as String;
        final parentCloudId = document['rumahId'] as String;
        final rumahId = localIds['rumah']![parentCloudId];
        if (rumahId == null) {
          throw StateError('Rumah Firestore $parentCloudId tidak ditemukan.');
        }
        final result = await _findOrInsertCloudRow(
          txn,
          'pemeriksaan',
          uid,
          cloudId,
          {
            'rumah_id': rumahId,
            'tanggal': document['tanggal'] as String,
            'jumlah_wadah': (document['jumlahWadah'] as num).toInt(),
            'jumlah_positif': (document['jumlahPositif'] as num).toInt(),
            'jenis_penampungan': jsonEncode(
              ((document['jenisPenampungan'] as List?) ?? const [])
                  .map((value) => value as String)
                  .toList(),
            ),
            'tindakan': document['tindakan'] as String? ?? '',
            'nama_kader': document['namaKader'] as String,
            'catatan': document['catatan'] as String? ?? '',
          },
        );
        if (result.inserted) imported++;
      }

      return imported;
    });
  }

  static Future<({int id, bool inserted})> _findOrInsertCloudRow(
    Transaction txn,
    String table,
    String uid,
    String cloudId,
    Map<String, Object?> values,
  ) async {
    final existing = await txn.query(
      table,
      columns: ['id'],
      where: 'owner_uid = ? AND cloud_id = ?',
      whereArgs: [uid, cloudId],
      limit: 1,
    );
    if (existing.isNotEmpty) {
      return (id: (existing.first['id'] as num).toInt(), inserted: false);
    }
    final id = await txn.insert(table, {
      ...values,
      'owner_uid': uid,
      'cloud_id': cloudId,
    });
    return (id: id, inserted: true);
  }

  static Future<void> _updateCloudPhoto(
    Transaction txn,
    String table,
    String uid,
    String cloudId,
    Object? photo,
  ) async {
    if (photo is! String || photo.isEmpty) return;
    await txn.update(
      table,
      {'foto': photo},
      where: 'owner_uid = ? AND cloud_id = ?',
      whereArgs: [uid, cloudId],
    );
  }

  // ---------------- Wilayah ----------------
  static Future<List<Wilayah>> getWilayah() async {
    final d = await db;
    final rows = await d.rawQuery(
      '''
SELECT w.id, w.nama, w.keterangan,
  (SELECT COUNT(*) FROM kelompok_rt k WHERE k.wilayah_id = w.id
     AND k.owner_uid = w.owner_uid) AS jumlah_rt,
  (SELECT COUNT(*) FROM rumah r JOIN kelompok_rt k ON k.id = r.rt_id
     WHERE k.wilayah_id = w.id AND r.owner_uid = w.owner_uid
       AND k.owner_uid = w.owner_uid) AS jumlah_rumah
FROM wilayah w
WHERE w.owner_uid = ?
ORDER BY w.nama COLLATE NOCASE''',
      [_uid],
    );
    return rows.map(Wilayah.fromMap).toList();
  }

  static Future<int> insertWilayah(Wilayah w) async =>
      (await db).insert('wilayah', {...w.toMap(), 'owner_uid': _uid});

  static Future<void> updateWilayah(Wilayah w) async => (await db).update(
    'wilayah',
    w.toMap(),
    where: 'id = ? AND owner_uid = ?',
    whereArgs: [w.id, _uid],
  );

  static Future<void> deleteWilayah(int id) async => (await db).delete(
    'wilayah',
    where: 'id = ? AND owner_uid = ?',
    whereArgs: [id, _uid],
  );

  // ---------------- Kelompok RT ----------------
  static Future<List<KelompokRt>> getRt({int? wilayahId}) async {
    final d = await db;
    final rows = await d.rawQuery(
      '''
SELECT k.id, k.wilayah_id, k.nama, k.rw, k.keterangan, k.foto,
  w.nama AS wilayah_nama,
  (SELECT COUNT(*) FROM rumah r WHERE r.rt_id = k.id
     AND r.owner_uid = k.owner_uid) AS jumlah_rumah
FROM kelompok_rt k
JOIN wilayah w ON w.id = k.wilayah_id AND w.owner_uid = k.owner_uid
WHERE k.owner_uid = ? ${wilayahId == null ? '' : 'AND k.wilayah_id = ?'}
ORDER BY w.nama COLLATE NOCASE, k.nama COLLATE NOCASE''',
      wilayahId == null ? [_uid] : [_uid, wilayahId],
    );
    return rows.map(KelompokRt.fromMap).toList();
  }

  static Future<int> insertRt(KelompokRt k) async =>
      (await db).insert('kelompok_rt', {...k.toMap(), 'owner_uid': _uid});

  static Future<void> updateRt(KelompokRt k) async => (await db).update(
    'kelompok_rt',
    k.toMap(),
    where: 'id = ? AND owner_uid = ?',
    whereArgs: [k.id, _uid],
  );

  static Future<void> deleteRt(int id) async => (await db).delete(
    'kelompok_rt',
    where: 'id = ? AND owner_uid = ?',
    whereArgs: [id, _uid],
  );

  // ---------------- Rumah ----------------
  static const String _rumahSelect = '''
SELECT r.id, r.rt_id, r.pemilik, r.alamat, r.catatan, r.foto,
  k.nama AS rt_nama, k.rw AS rw, w.id AS wilayah_id, w.nama AS wilayah_nama,
  (SELECT COUNT(*) FROM pemeriksaan p WHERE p.rumah_id = r.id
     AND p.owner_uid = r.owner_uid) AS jumlah_periksa,
  COALESCE((SELECT p.jumlah_wadah FROM pemeriksaan p WHERE p.rumah_id = r.id
     AND p.owner_uid = r.owner_uid
     ORDER BY p.tanggal DESC, p.id DESC LIMIT 1), 0) AS last_wadah,
  COALESCE((SELECT p.jumlah_positif FROM pemeriksaan p WHERE p.rumah_id = r.id
     AND p.owner_uid = r.owner_uid
     ORDER BY p.tanggal DESC, p.id DESC LIMIT 1), 0) AS last_positif,
  COALESCE((SELECT p.tanggal FROM pemeriksaan p WHERE p.rumah_id = r.id
     AND p.owner_uid = r.owner_uid
     ORDER BY p.tanggal DESC, p.id DESC LIMIT 1), '') AS last_tanggal
FROM rumah r
JOIN kelompok_rt k ON k.id = r.rt_id AND k.owner_uid = r.owner_uid
JOIN wilayah w ON w.id = k.wilayah_id AND w.owner_uid = r.owner_uid
WHERE r.owner_uid = ?
''';

  static Future<List<Rumah>> getRumah({int? rtId}) async {
    final d = await db;
    final rows = await d.rawQuery(
      '$_rumahSelect ${rtId == null ? '' : 'AND r.rt_id = ?'} '
      'ORDER BY r.pemilik COLLATE NOCASE',
      rtId == null ? [_uid] : [_uid, rtId],
    );
    return rows.map(Rumah.fromMap).toList();
  }

  static Future<Rumah?> getRumahById(int id) async {
    final d = await db;
    final rows = await d.rawQuery('$_rumahSelect AND r.id = ?', [_uid, id]);
    return rows.isEmpty ? null : Rumah.fromMap(rows.first);
  }

  static Future<int> insertRumah(Rumah r) async =>
      (await db).insert('rumah', {...r.toMap(), 'owner_uid': _uid});

  static Future<void> updateRumah(Rumah r) async => (await db).update(
    'rumah',
    r.toMap(),
    where: 'id = ? AND owner_uid = ?',
    whereArgs: [r.id, _uid],
  );

  static Future<void> deleteRumah(int id) async => (await db).delete(
    'rumah',
    where: 'id = ? AND owner_uid = ?',
    whereArgs: [id, _uid],
  );

  // ---------------- Pemeriksaan ----------------
  static Future<List<Pemeriksaan>> getPemeriksaan(int rumahId) async {
    final d = await db;
    final rows = await d.query(
      'pemeriksaan',
      where: 'rumah_id = ? AND owner_uid = ?',
      whereArgs: [rumahId, _uid],
      orderBy: 'tanggal DESC, id DESC',
    );
    return rows.map(Pemeriksaan.fromMap).toList();
  }

  static Future<List<Pemeriksaan>> getPemeriksaanTerbaru(int limit) async {
    final d = await db;
    final rows = await d.rawQuery(
      '''
SELECT p.*, r.pemilik AS pemilik, k.nama AS rt_nama, k.rw AS rw
FROM pemeriksaan p
JOIN rumah r ON r.id = p.rumah_id AND r.owner_uid = p.owner_uid
JOIN kelompok_rt k ON k.id = r.rt_id AND k.owner_uid = p.owner_uid
WHERE p.owner_uid = ?
ORDER BY p.tanggal DESC, p.id DESC
LIMIT ?''',
      [_uid, limit],
    );
    return rows.map(Pemeriksaan.fromMap).toList();
  }

  /// Selalu menambah baris baru untuk pemeriksaan baru, sehingga riwayat
  /// lama tidak pernah terhapus. Update hanya bila id sudah ada (edit).
  static Future<void> savePemeriksaan(Pemeriksaan p) async {
    final d = await db;
    if (p.id == null) {
      await d.insert('pemeriksaan', {...p.toMap(), 'owner_uid': _uid});
    } else {
      await d.update(
        'pemeriksaan',
        p.toMap(),
        where: 'id = ? AND owner_uid = ?',
        whereArgs: [p.id, _uid],
      );
    }
  }

  static Future<void> deletePemeriksaan(int id) async => (await db).delete(
    'pemeriksaan',
    where: 'id = ? AND owner_uid = ?',
    whereArgs: [id, _uid],
  );
}
