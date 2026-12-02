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
      final documents = <Map<String, Object?>>[];
      for (final document in snapshot.docs) {
        final data = document.data();
        if (data['isDeleted'] == true) continue;

        final photoBase64 = data['photoBase64'];
        if ((name == 'kelompok_rt' || name == 'rumah') &&
            photoBase64 is String &&
            photoBase64.isNotEmpty) {
          data['foto'] = photoBase64;
        }
        documents.add({...data, 'cloud_id': document.id});
      }
      cloudData[name] = documents;
    }

    return DatabaseService.importCloudData(user.uid, cloudData);
  }
}
