// Native resize + encoding (MainActivity.kt / AppDelegate.swift, channel "vibra/image"): the longest
// side down to maxSide, then lower quality until the file fits in maxBytes. WebP where the device can
// write it; iOS cannot (ImageIO reads WebP but never writes it), so iPhones send JPEG.
import 'package:flutter/services.dart';

/// Formats the encoder can write, with their MIME type (the server's uploads.imageFormats names).
const kImageMimes = {'webp': 'image/webp', 'jpeg': 'image/jpeg'};

class EncodedImage {
  const EncodedImage({required this.bytes, required this.width, required this.height, this.contentType = 'image/webp'});
  final Uint8List bytes;
  final int width;
  final int height;
  final String contentType;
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
  /// [format] is a key of [kImageMimes]. Throws WEBP_UNSUPPORTED where the device can't write WebP.
  Future<EncodedImage> encode(String path, {required int maxSide, required int maxBytes, String format = 'webp'});
}

class PlatformImageEncoder implements ImageEncoder {
  const PlatformImageEncoder();
  static const _channel = MethodChannel('vibra/image');

  @override
  Future<EncodedImage> encode(String path, {required int maxSide, required int maxBytes, String format = 'webp'}) async {
    try {
      final r = (await _channel.invokeMapMethod<String, Object?>('encode', {
        'path': path,
        'maxSide': maxSide,
        'maxBytes': maxBytes,
        'format': format,
      }))!;
      return EncodedImage(
        bytes: r['bytes']! as Uint8List,
        width: r['width']! as int,
        height: r['height']! as int,
        contentType: kImageMimes[format]!,
      );
    } on PlatformException catch (e) {
      throw MediaUploadException(e.code, e.message ?? '');
    }
  }
}
