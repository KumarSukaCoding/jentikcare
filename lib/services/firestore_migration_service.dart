import 'dart:convert';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'auth_service.dart';
import 'database_service.dart';
import 'photo_firestore_service.dart';

typedef MigrationProgressCallback = void Function(
  int completed,
  int total,
  String collection,
);

class MigrationResult {
  const MigrationResult({
    required this.wilayah,
    required this.kelompokRt,
    required this.rumah,
    required this.pemeriksaan,
  });

  final int wilayah;
  final int kelompokRt;
  final int rumah;
  final int pemeriksaan;

  int get total => wilayah + kelompokRt + rumah + pemeriksaan;
}

class FirestoreMigrationService {
  FirestoreMigrationService._();

  static const _mappingPrefix = 'firestore_migration_ids_';
  static const _deviceIdKey = 'firestore_migration_device_id';
  static const _batchSize = 400;

  static Future<MigrationResult> migrateLocalData({
    MigrationProgressCallback? onProgress,
  }) async {
    final user = AuthService.currentUser;
    if (user == null) {
      throw StateError('Silakan login sebelum memigrasikan data.');
    }

    final localData = await DatabaseService.exportLocalDataForMigration();
    final counts = {
      'wilayah': localData['wilayah']!.length,
      'kelompok_rt': localData['kelompok_rt']!.length,
      'rumah': localData['rumah']!.length,
      'pemeriksaan': localData['pemeriksaan']!.length,
    };
    final total = counts.values.fold<int>(
      0,
      (accumulated, value) => accumulated + value,
    );
    final photoCount = [
      ...localData['kelompok_rt']!,
      ...localData['rumah']!,
    ].where((row) => (row['foto'] as String?)?.isNotEmpty ?? false).length;
    final totalOperations = total + photoCount;
    if (total == 0) {
      return const MigrationResult(
        wilayah: 0,
        kelompokRt: 0,
        rumah: 0,
        pemeriksaan: 0,
      );
    }

    final preferences = await SharedPreferences.getInstance();
    final deviceId = await _getDeviceId(preferences);
    final mappingKey = '$_mappingPrefix${user.uid}';
    final documentIds = _readDocumentIds(preferences.getString(mappingKey));
    final firestore = FirebaseFirestore.instance;
    final root = firestore.collection('users').doc(user.uid);
    final collectionPaths = {
      'wilayah': root.collection('wilayah'),
      'kelompok_rt': root.collection('kelompok_rt'),
      'rumah': root.collection('rumah'),
      'pemeriksaan': root.collection('pemeriksaan'),
    };

    for (final table in counts.keys) {
      final tableIds = documentIds.putIfAbsent(table, () => <String, String>{});
      for (final row in localData[table]!) {
        final localId = _localId(row);
        tableIds.putIfAbsent(tableIdsKey(localId), () {
          final cloudId = row['cloud_id'] as String?;
          return cloudId?.isNotEmpty == true
              ? cloudId!
              : collectionPaths[table]!.doc().id;
        });
      }
    }
    final mappingSaved = await preferences.setString(
      mappingKey,
      jsonEncode(documentIds),
    );
    if (!mappingSaved) {
      throw StateError('Pemetaan migrasi lokal gagal disimpan.');
    }

    final writes = <_MigrationWrite>[];
    var completed = 0;
    for (final row in localData['wilayah']!) {
      final localId = _localId(row);
      writes.add(
        _MigrationWrite(
          collectionPaths['wilayah']!,
          documentIds['wilayah']![tableIdsKey(localId)]!,
          {
            'nama': row['nama'],
            'keterangan': row['keterangan'] ?? '',
            'sourceDeviceId': deviceId,
            'sourceLocalId': localId,
            'migrationVersion': 1,
          },
        ),
      );
    }
    for (final row in localData['kelompok_rt']!) {
      final localId = _localId(row);
      final wilayahId = (row['wilayah_id'] as num).toInt();
      final documentId = documentIds['kelompok_rt']![tableIdsKey(localId)]!;
      final photo = row['foto'] as String? ?? '';
      final data = <String, Object?>{
        'wilayahId': _mappedId(documentIds, 'wilayah', wilayahId),
        'nama': row['nama'],
        'rw': row['rw'] ?? '',
        'keterangan': row['keterangan'] ?? '',
        'sourceDeviceId': deviceId,
        'sourceLocalId': localId,
        'migrationVersion': 1,
      };
      if (photo.isNotEmpty) {
        data['photoBase64'] = PhotoFirestoreService.compressBase64(photo);
        completed++;
        onProgress?.call(completed, totalOperations, 'foto kelompok RT');
      }
      writes.add(
        _MigrationWrite(collectionPaths['kelompok_rt']!, documentId, data),
      );
    }
    for (final row in localData['rumah']!) {
      final localId = _localId(row);
      final rtId = (row['rt_id'] as num).toInt();
      final documentId = documentIds['rumah']![tableIdsKey(localId)]!;
      final photo = row['foto'] as String? ?? '';
      final data = <String, Object?>{
        'rtId': _mappedId(documentIds, 'kelompok_rt', rtId),
        'pemilik': row['pemilik'],
        'alamat': row['alamat'],
        'catatan': row['catatan'] ?? '',
        'sourceDeviceId': deviceId,
        'sourceLocalId': localId,
        'migrationVersion': 1,
      };
      if (photo.isNotEmpty) {
        data['photoBase64'] = PhotoFirestoreService.compressBase64(photo);
        completed++;
        onProgress?.call(completed, totalOperations, 'foto rumah');
      }
      writes.add(_MigrationWrite(collectionPaths['rumah']!, documentId, data));
    }
    for (final row in localData['pemeriksaan']!) {
      final localId = _localId(row);
      final rumahId = (row['rumah_id'] as num).toInt();
      writes.add(
        _MigrationWrite(
          collectionPaths['pemeriksaan']!,
          documentIds['pemeriksaan']![tableIdsKey(localId)]!,
          {
            'rumahId': _mappedId(documentIds, 'rumah', rumahId),
            'tanggal': row['tanggal'],
            'jumlahWadah': row['jumlah_wadah'],
            'jumlahPositif': row['jumlah_positif'],
            'jenisPenampungan': jsonDecode(
              row['jenis_penampungan'] as String? ?? '[]',
            ),
            'tindakan': row['tindakan'] ?? '',
            'namaKader': row['nama_kader'],
            'catatan': row['catatan'] ?? '',
            'sourceDeviceId': deviceId,
            'sourceLocalId': localId,
            'migrationVersion': 1,
          },
        ),
      );
    }

    for (var start = 0; start < writes.length; start += _batchSize) {
      var end = start;
      var batchBytes = 0;
      while (end < writes.length && end - start < _batchSize) {
        final writeBytes = utf8.encode(jsonEncode(writes[end].data)).length;
        if (end > start && batchBytes + writeBytes > 8 * 1024 * 1024) break;
        batchBytes += writeBytes;
        end++;
      }
      final batch = firestore.batch();
      for (final write in writes.sublist(start, end)) {
        batch.set(write.reference, write.data, SetOptions(merge: true));
      }
      await batch.commit();
      completed += end - start;
      onProgress?.call(
        completed,
        totalOperations,
        writes[end - 1].collectionName,
      );
    }

    for (final table in counts.keys) {
      final migrated = await collectionPaths[table]!
          .where('sourceDeviceId', isEqualTo: deviceId)
          .get();
      final expectedIds = localData[table]!.map((row) => _localId(row)).toSet();
      final foundIds = migrated.docs
          .map((document) => document.data()['sourceLocalId'])
          .whereType<int>()
          .toSet();
      if (!foundIds.containsAll(expectedIds)) {
        throw StateError(
          'Verifikasi migrasi $table tidak cocok. '
          'Jalankan migrasi ulang untuk melanjutkan.',
        );
      }
    }

    await DatabaseService.claimMigratedRows(user.uid, documentIds);

    return MigrationResult(
      wilayah: counts['wilayah']!,
      kelompokRt: counts['kelompok_rt']!,
      rumah: counts['rumah']!,
      pemeriksaan: counts['pemeriksaan']!,
    );
  }

  static String tableIdsKey(int id) => id.toString();

  static int _localId(Map<String, Object?> row) => (row['id'] as num).toInt();

  static String _mappedId(
    Map<String, Map<String, String>> ids,
    String table,
    int localId,
  ) {
    final documentId = ids[table]?[tableIdsKey(localId)];
    if (documentId == null) {
      throw StateError('Relasi lokal $table/$localId tidak ditemukan.');
    }
    return documentId;
  }

  static Map<String, Map<String, String>> _readDocumentIds(String? value) {
    if (value == null || value.isEmpty) return {};
    final decoded = jsonDecode(value);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Data pemetaan migrasi tidak valid.');
    }
    final result = <String, Map<String, String>>{};
    for (final entry in decoded.entries) {
      if (entry.value is! Map) {
        throw const FormatException('Data pemetaan migrasi tidak valid.');
      }
      final tableIds = <String, String>{};
      (entry.value as Map).forEach((key, id) {
        if (key is! String || id is! String) {
          throw const FormatException('Data pemetaan migrasi tidak valid.');
        }
        tableIds[key] = id;
      });
      result[entry.key] = tableIds;
    }
    return result;
  }

  static Future<String> _getDeviceId(SharedPreferences preferences) async {
    final existing = preferences.getString(_deviceIdKey);
    if (existing != null && existing.isNotEmpty) return existing;
    final random = Random.secure();
    final id = List<int>.generate(
      16,
      (_) => random.nextInt(256),
    ).map((value) => value.toRadixString(16).padLeft(2, '0')).join();
    final saved = await preferences.setString(_deviceIdKey, id);
    if (!saved) {
      throw StateError('ID perangkat untuk migrasi gagal disimpan.');
    }
    return id;
  }
}

class _MigrationWrite {
  const _MigrationWrite(this.collection, this.documentId, this.data);

  final CollectionReference<Map<String, dynamic>> collection;
  final String documentId;
  final Map<String, Object?> data;

  String get collectionName => collection.path.split('/').last;

  DocumentReference<Map<String, dynamic>> get reference =>
      collection.doc(documentId);
}
