import 'package:cloud_firestore/cloud_firestore.dart';

import 'auth_service.dart';
import 'database_service.dart';

class FirestoreSyncService {
  FirestoreSyncService._();

  static Future<int> downloadMissingData() async {
    final user = AuthService.currentUser;
    if (user == null) {
      throw StateError('Silakan login untuk mengunduh data.');
    }

    final root = FirebaseFirestore.instance.collection('users').doc(user.uid);
    final collectionNames = ['wilayah', 'kelompok_rt', 'rumah', 'pemeriksaan'];
    final cloudData = <String, List<Map<String, Object?>>>{};
    for (final name in collectionNames) {
      final snapshot = await root.collection(name).get();
      cloudData[name] = snapshot.docs
          .where((document) => document.data()['isDeleted'] != true)
          .map(
            (document) => <String, Object?>{
              ...document.data(),
              'cloud_id': document.id,
            },
          )
          .toList();
    }

    return DatabaseService.importCloudData(user.uid, cloudData);
  }
}
