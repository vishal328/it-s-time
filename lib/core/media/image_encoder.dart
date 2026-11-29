// Native resize + WebP encoding (MainActivity.kt / AppDelegate.swift, channel "vibra/image"): the
// longest side down to maxSide, then lower quality until the file fits in maxBytes.
import 'package:flutter/services.dart';

class EncodedImage {
  const EncodedImage({required this.bytes, required this.width, required this.height});
  final Uint8List bytes;
  final int width;
  final int height;
}

class MediaUploadException implements Exception {
  const MediaUploadException(this.code, [this.message = '']);

  /// NOT_AN_IMAGE, TOO_LARGE, WEBP_UNSUPPORTED, ENCODE_FAILED, or an API code (MEDIA_TOO_LARGE,
  /// MEDIA_TYPE_NOT_ALLOWED, MEDIA_REJECTED, OFFLINE, ...).
  final String code;
  final String message;

  @override
  String toString() => 'MediaUploadException($code: $message)';
}

abstract interface class ImageEncoder {
  Future<EncodedImage> toWebp(String path, {required int maxSide, required int maxBytes});
}

class PlatformImageEncoder implements ImageEncoder {
  const PlatformImageEncoder();
  static const _channel = MethodChannel('vibra/image');

  @override
  Future<EncodedImage> toWebp(String path, {required int maxSide, required int maxBytes}) async {
    try {
      final r = (await _channel.invokeMapMethod<String, Object?>('encodeWebp', {
        'path': path,
        'maxSide': maxSide,
        'maxBytes': maxBytes,
      }))!;
      return EncodedImage(bytes: r['bytes']! as Uint8List, width: r['width']! as int, height: r['height']! as int);
    } on PlatformException catch (e) {
      throw MediaUploadException(e.code, e.message ?? '');
    }
  }
}
