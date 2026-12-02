import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:jentikcare_final/services/photo_firestore_service.dart';

void main() {
  test('compresses picked photos to Firestore-safe JPEG data', () {
    final source = img.Image(width: 40, height: 30);
    for (var y = 0; y < source.height; y++) {
      for (var x = 0; x < source.width; x++) {
        source.setPixelRgba(x, y, x * 5, y * 7, (x + y) * 3, 255);
      }
    }

    final photo = PhotoFirestoreService.compressBytes(img.encodePng(source));
    final bytes = base64Decode(photo);
    final decoded = img.decodeImage(bytes);

    expect(
      bytes.length,
      lessThanOrEqualTo(PhotoFirestoreService.maxPhotoBytes),
    );
    expect(decoded, isNotNull);
    expect(decoded!.width, 40);
    expect(decoded.height, 30);
  });

  test('rejects data that is not a supported image', () {
    expect(
      () => PhotoFirestoreService.compressBytes([1, 2, 3]),
      throwsA(isA<FormatException>()),
    );
  });
}
