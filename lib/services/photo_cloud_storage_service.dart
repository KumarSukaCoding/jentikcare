import 'dart:convert';
import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';

class PhotoCloudStorageService {
  PhotoCloudStorageService._();

  static const int maxPhotoBytes = 10 * 1024 * 1024;

  static String _userId() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      throw StateError('Silakan login untuk menyinkronkan foto.');
    }
    return uid;
  }

  static Future<String> uploadBase64({
    required String collection,
    required String documentId,
    required String photoBase64,
  }) async {
    final uid = _userId();
    final bytes = base64Decode(photoBase64);
    if (bytes.length > maxPhotoBytes) {
      throw const FormatException('Ukuran foto melebihi batas 10 MB.');
    }
    final metadata = _imageMetadata(bytes);

    final reference = FirebaseStorage.instance.ref().child(
      'users/$uid/$collection/$documentId.${metadata.extension}',
    );
    await reference.putData(
      bytes,
      SettableMetadata(
        contentType: metadata.contentType,
        customMetadata: {'ownerUid': uid},
      ),
    );
    return reference.fullPath;
  }

  static Future<String> downloadBase64(String storagePath) async {
    final uid = _userId();
    if (!storagePath.startsWith('users/$uid/')) {
      throw StateError('Path foto bukan milik akun yang sedang login.');
    }

    final bytes = await FirebaseStorage.instance
        .ref(storagePath)
        .getData(maxPhotoBytes);
    if (bytes == null) {
      throw StateError('Foto dari Firebase Storage tidak ditemukan.');
    }
    return base64Encode(bytes);
  }

  static ({String extension, String contentType}) _imageMetadata(
    Uint8List bytes,
  ) {
    if (bytes.length >= 3 &&
        bytes[0] == 0xff &&
        bytes[1] == 0xd8 &&
        bytes[2] == 0xff) {
      return (extension: 'jpg', contentType: 'image/jpeg');
    }
    if (bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4e &&
        bytes[3] == 0x47) {
      return (extension: 'png', contentType: 'image/png');
    }
    if (bytes.length >= 12 &&
        String.fromCharCodes(bytes.sublist(0, 4)) == 'RIFF' &&
        String.fromCharCodes(bytes.sublist(8, 12)) == 'WEBP') {
      return (extension: 'webp', contentType: 'image/webp');
    }
    if (bytes.length >= 6) {
      final signature = String.fromCharCodes(bytes.sublist(0, 6));
      if (signature == 'GIF87a' || signature == 'GIF89a') {
        return (extension: 'gif', contentType: 'image/gif');
      }
    }
    throw const FormatException('Format foto tidak didukung.');
  }
}
