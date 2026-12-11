// Photo upload: resize to 1080 px and encode under the config's size limit (WebP, or JPEG where the
// device can't write WebP and the config allows it), ask the API for a
// presigned URL, PUT the bytes straight to storage (with progress), then confirm. Network failures and
// server errors are retried; an expired or refused link is replaced by a new one.
import 'dart:async';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../api/generated/vibra_api.dart';
import 'image_encoder.dart';

const kUploadMaxSide = 1080;

class MediaUploader {
  MediaUploader({
    required this.api,
    required this.encoder,
    required this.maxBytes,
    this.formats = const ['webp'],
    Dio? storage,
    this.maxAttempts = 3,
    Duration Function(int attempt)? backoff,
  }) : storage = storage ?? Dio(),
       _backoff = backoff ?? ((a) => Duration(milliseconds: 600 * pow(2, a - 1).toInt()));

  final VibraApi api;
  final ImageEncoder encoder;

  /// From the remote config (uploads.imageMaxBytes).
  final int maxBytes;

  /// From the remote config (uploads.imageFormats): what the server accepts.
  final List<String> formats;

  /// A plain Dio for the storage PUT: no API base URL, no token, no ngrok header.
  final Dio storage;
  final int maxAttempts;
  final Duration Function(int attempt) _backoff;

  /// Resizes and encodes the file at [path], then uploads it. [onProgress] gets 0..1.
  /// [purpose] selfie (G-03): stored privately and never linked.
  Future<Media> uploadFile(
    String path, {
    void Function(double progress)? onProgress,
    CancelToken? cancel,
    MediaUploadUrlBodyPurpose? purpose,
  }) async {
    final image = await encodeFile(path);
    return uploadBytes(image.bytes, contentType: image.contentType, onProgress: onProgress, cancel: cancel, purpose: purpose);
  }

  /// The first format, WebP before JPEG, that both the server accepts and this device can write.
  Future<EncodedImage> encodeFile(String path) async {
    final usable = [
      for (final f in kImageMimes.keys)
        if (formats.contains(f)) f,
    ];
    if (usable.isEmpty) usable.add('webp');
    for (var i = 0; ; i++) {
      try {
        return await encoder.encode(path, maxSide: kUploadMaxSide, maxBytes: maxBytes, format: usable[i]);
      } on MediaUploadException catch (e) {
        if (e.code != 'WEBP_UNSUPPORTED' || i == usable.length - 1) rethrow;
      }
    }
  }

  Future<Media> uploadBytes(
    Uint8List bytes, {
    required String contentType,
    void Function(double progress)? onProgress,
    CancelToken? cancel,
    MediaUploadUrlBodyPurpose? purpose,
  }) async {
    if (bytes.length > maxBytes) throw const MediaUploadException('MEDIA_TOO_LARGE', 'The file is too large');
    MediaUploadUrl? target;
    for (var attempt = 1; ; attempt++) {
      try {
        target ??= await _createUrl(contentType, bytes.length, purpose);
        await storage.put<void>(
          target.uploadUrl,
          // Chunks, so progress moves smoothly.
          data: Stream.fromIterable([for (var i = 0; i < bytes.length; i += 16 * 1024) bytes.sublist(i, min(i + 16 * 1024, bytes.length))]),
          options: Options(headers: target.headers, contentType: contentType),
          cancelToken: cancel,
          onSendProgress: (sent, total) => onProgress?.call(total > 0 ? sent / total : 0),
        );
        onProgress?.call(1);
        return await _confirm(target.mediaId);
      } on MediaUploadException {
        rethrow;
      } on DioException catch (e) {
        if (CancelToken.isCancel(e)) rethrow;
        final status = e.response?.statusCode;
        final retryable = status == null || status >= 500 || status == 403 || status == 408 || status == 429;
        if (!retryable || attempt >= maxAttempts) throw _toUploadException(e);
        // 403 from storage: the link expired or was refused; ask for a new one.
        if (status == 403) target = null;
        await Future<void>.delayed(_backoff(attempt));
      }
    }
  }

  Future<MediaUploadUrl> _createUrl(String contentType, int size, MediaUploadUrlBodyPurpose? purpose) async {
    try {
      final res = await api.media.createMediaUploadUrl(
        body: MediaUploadUrlBody(contentType: contentType, sizeBytes: size, purpose: purpose),
      );
      return res.data!;
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      // A refusal from our API (too large, wrong type, signed out) is final, not retried.
      if (status != null && status < 500) throw _toUploadException(e);
      rethrow;
    }
  }

  Future<Media> _confirm(String id) async {
    try {
      return (await api.media.confirmMedia(id: id)).data!;
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status != null && status < 500) throw _toUploadException(e);
      rethrow;
    }
  }

  MediaUploadException _toUploadException(DioException e) {
    final api = ApiException.from(e);
    if (api.code == 'NETWORK' && e.response?.statusCode == 403) {
      return const MediaUploadException('UPLOAD_REFUSED', 'Storage refused the upload');
    }
    return MediaUploadException(api.code, api.message);
  }
}
