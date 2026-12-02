import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

class PhotoFirestoreService {
  PhotoFirestoreService._();

  static const int maxPhotoBytes = 650 * 1024;
  static const int _maxDimension = 1600;
  static const List<int> _qualities = [85, 75, 65, 55, 45, 35];

  static String compressBase64(String photoBase64) {
    return compressBytes(base64Decode(photoBase64));
  }

  static String compressBytes(List<int> bytes) {
    final decoded = img.decodeImage(Uint8List.fromList(bytes));
    if (decoded == null) {
      throw const FormatException('File yang dipilih bukan gambar didukung.');
    }

    var image = img.bakeOrientation(decoded);
    final longestSide = max(image.width, image.height);
    if (longestSide > _maxDimension) {
      final scale = _maxDimension / longestSide;
      image = img.copyResize(
        image,
        width: max(1, (image.width * scale).round()),
        height: max(1, (image.height * scale).round()),
      );
    }

    for (var resizeAttempt = 0; resizeAttempt < 10; resizeAttempt++) {
      for (final quality in _qualities) {
        final compressed = img.encodeJpg(image, quality: quality);
        if (compressed.length <= maxPhotoBytes) {
          return base64Encode(compressed);
        }
      }

      final width = (image.width * 0.8).round();
      final height = (image.height * 0.8).round();
      if (width < 1 || height < 1) break;
      image = img.copyResize(image, width: width, height: height);
    }

    throw const FormatException(
      'Foto tidak dapat dikompres di bawah batas 650 KiB.',
    );
  }
}
