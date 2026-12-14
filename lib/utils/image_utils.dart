import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:image/image.dart' as img;

class ImageUtils {
  static String getImageMimeType(String path) {
    final ext = path.toLowerCase();
    if (ext.endsWith('.png')) return 'image/png';
    if (ext.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }

  /// Obtiene el MIME type a partir de un nombre de archivo o extensión.
  static String mimeTypeFromName(String name) => getImageMimeType(name);

  /// Comprime una imagen en memoria (bytes) a menos de [maxSizeKB] KB.
  ///
  /// Compatible con web y móvil: recibe [bytes] y devuelve bytes comprimidos.
  static Future<Uint8List> compressBytes(
    Uint8List bytes, {
    int maxSizeKB = 500,
    int maxWidth = 1200,
  }) async {
    try {
      img.Image? image = img.decodeImage(bytes);

      if (image == null) {
        return bytes;
      }

      // Redimensionar si es muy grande
      if (image.width > maxWidth || image.height > maxWidth) {
        double aspectRatio = image.width / image.height;
        int newWidth, newHeight;

        if (image.width > image.height) {
          newWidth = maxWidth;
          newHeight = (maxWidth / aspectRatio).round();
        } else {
          newHeight = maxWidth;
          newWidth = (maxWidth * aspectRatio).round();
        }

        image = img.copyResize(image, width: newWidth, height: newHeight);
      }

      // Comprimir con calidad ajustable
      int quality = 85;
      List<int> compressedBytes = img.encodeJpg(image, quality: quality);

      while (compressedBytes.length > maxSizeKB * 1024 && quality > 30) {
        quality -= 10;
        compressedBytes = img.encodeJpg(image, quality: quality);
      }

      return Uint8List.fromList(compressedBytes);
    } catch (e) {
      return bytes;
    }
  }
}