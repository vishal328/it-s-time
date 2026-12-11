import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/api/api_client.dart';
import 'package:vibra_app/core/media/image_encoder.dart';
import 'package:vibra_app/core/media/media_uploader.dart';
import 'package:vibra_app/core/storage/secure_store.dart';

import '../helpers.dart';

class FakeEncoder implements ImageEncoder {
  FakeEncoder({this.webp = true});

  /// false: like iOS, where ImageIO can't write WebP.
  final bool webp;
  final calls = <(String, int, int)>[];
  final formats = <String>[];
  @override
  Future<EncodedImage> encode(String path, {required int maxSide, required int maxBytes, String format = 'webp'}) async {
    calls.add((path, maxSide, maxBytes));
    formats.add(format);
    if (format == 'webp' && !webp) throw const MediaUploadException('WEBP_UNSUPPORTED');
    return EncodedImage(bytes: Uint8List(50 * 1024), width: 1080, height: 810, contentType: kImageMimes[format]!);
  }
}

Map<String, Object?> media(String id, {String status = 'ready'}) => {
  'id': id,
  'status': status,
  'contentType': 'image/webp',
  'sizeBytes': 51200,
  'url': 'https://media.vibra.app/media/u1/$id.webp',
  'urlExpiresAt': null,
  'rejectedReason': null,
  'createdAt': '2026-12-04T10:00:00.000Z',
};

void main() {
  late FakeAdapter api;
  late FakeAdapter storage;
  late MediaUploader uploader;
  late FakeEncoder encoder;
  var urls = 0;

  setUp(() async {
    urls = 0;
    api = FakeAdapter((req) {
      if (req.path.endsWith('media/upload-url')) {
        urls++;
        final body = req.data is String ? req.data as String : '';
        expect(body, contains('"contentType":"image/webp"'));
        return FakeResponse(200, {
          'mediaId': 'm$urls',
          'uploadUrl': 'https://acc.r2.cloudflarestorage.com/vibra-media/media/u1/m$urls.webp?X-Amz-Signature=sig$urls',
          'method': 'PUT',
          'headers': {'Content-Type': 'image/webp', 'Content-Length': '51200'},
          'expiresAt': '2026-12-04T10:10:00.000Z',
        });
      }
      final id = RegExp(r'media/([^/]+)/confirm').firstMatch(req.path)!.group(1)!;
      return FakeResponse(200, media(id));
    });
    storage = FakeAdapter((_) => const FakeResponse(200));
    final store = SecureStore(MemorySecureKeyValue());
    await store.writeTokens(const AuthTokens(accessToken: 'user-token', refreshToken: ''));
    final dio = createDio(env: devEnv, store: store, refresher: noRefresh, adapter: api);
    encoder = FakeEncoder();
    uploader = MediaUploader(
      api: createApi(dio),
      encoder: encoder,
      maxBytes: 300 * 1024,
      storage: Dio()..httpClientAdapter = storage,
      backoff: (_) => Duration.zero,
    );
  });

  test('resizes to 1080 px under the size limit, uploads straight to storage, confirms', () async {
    final progress = <double>[];
    final result = await uploader.uploadFile('/tmp/photo.jpg', onProgress: progress.add);
    expect(encoder.calls.single, ('/tmp/photo.jpg', 1080, 300 * 1024));
    expect(result.status.value, 'ready');
    expect(result.url, 'https://media.vibra.app/media/u1/m1.webp');

    final put = storage.requests.single;
    expect(put.method, 'PUT');
    expect(put.uri.toString(), startsWith('https://acc.r2.cloudflarestorage.com/vibra-media/'));
    // Exactly the signed headers; never the user's token or the ngrok header.
    expect(put.headers['Content-Type'], 'image/webp');
    expect(put.headers['Content-Length'], '51200');
    expect(put.headers['Authorization'], isNull);
    expect(put.headers['ngrok-skip-browser-warning'], isNull);
    // The API calls carry the user's token.
    expect(api.requests.map((r) => r.headers['Authorization']), everyElement('Bearer user-token'));
    expect(progress.last, 1);
    expect(progress, orderedEquals([...progress]..sort()));
  });

  test('retries a failed upload (server error) with the same link', () async {
    var puts = 0;
    storage.handler = (_) => ++puts == 1 ? const FakeResponse(503) : const FakeResponse(200);
    final result = await uploader.uploadBytes(Uint8List(51200), contentType: 'image/webp');
    expect(result.id, 'm1');
    expect(storage.requests, hasLength(2));
    expect(urls, 1);
  });

  test('an expired or refused link (403) is replaced by a new one', () async {
    var puts = 0;
    storage.handler = (_) => ++puts == 1 ? const FakeResponse(403) : const FakeResponse(200);
    final result = await uploader.uploadBytes(Uint8List(51200), contentType: 'image/webp');
    expect(urls, 2);
    expect(result.id, 'm2');
  });

  test('gives up after 3 attempts when offline', () async {
    storage.offline = true;
    await expectLater(
      uploader.uploadBytes(Uint8List(51200), contentType: 'image/webp'),
      throwsA(isA<MediaUploadException>().having((e) => e.code, 'code', 'OFFLINE')),
    );
    expect(storage.requests, hasLength(3));
  });

  test('a refusal from the API is final (no retry)', () async {
    api.handler = (_) => const FakeResponse(400, {'code': 'MEDIA_TYPE_NOT_ALLOWED', 'message': 'x', 'details': null});
    await expectLater(
      uploader.uploadBytes(Uint8List(100), contentType: 'image/png'),
      throwsA(isA<MediaUploadException>().having((e) => e.code, 'code', 'MEDIA_TYPE_NOT_ALLOWED')),
    );
    expect(api.requests, hasLength(1));
    expect(storage.requests, isEmpty);
  });

  test('a file over the limit is refused before calling the API', () async {
    await expectLater(
      uploader.uploadBytes(Uint8List(300 * 1024 + 1), contentType: 'image/webp'),
      throwsA(isA<MediaUploadException>().having((e) => e.code, 'code', 'MEDIA_TOO_LARGE')),
    );
    expect(api.requests, isEmpty);
  });

  test('a rejected confirm is reported', () async {
    final base = api.handler;
    api.handler = (req) => req.path.contains('confirm')
        ? const FakeResponse(422, {
            'code': 'MEDIA_REJECTED',
            'message': 'refused',
            'details': {'reason': 'not_an_image'},
          })
        : base(req);
    await expectLater(
      uploader.uploadBytes(Uint8List(51200), contentType: 'image/webp'),
      throwsA(isA<MediaUploadException>().having((e) => e.code, 'code', 'MEDIA_REJECTED')),
    );
  });

  group('format', () {
    MediaUploader withFormats(FakeEncoder e, List<String> formats) => MediaUploader(
      api: uploader.api,
      encoder: e,
      maxBytes: 300 * 1024,
      formats: formats,
      storage: uploader.storage,
      backoff: (_) => Duration.zero,
    );

    test('WebP where the device can write it, even when JPEG is allowed', () async {
      final e = FakeEncoder();
      final image = await withFormats(e, ['jpeg', 'webp']).encodeFile('/tmp/p.jpg');
      expect(e.formats, ['webp']);
      expect(image.contentType, 'image/webp');
    });

    test('an iPhone (no WebP writer) sends JPEG when the server allows it', () async {
      api.handler = (req) {
        if (req.path.endsWith('media/upload-url')) {
          expect(req.data as String, contains('"contentType":"image/jpeg"'));
          return const FakeResponse(200, {
            'mediaId': 'j1',
            'uploadUrl': 'https://acc.r2.cloudflarestorage.com/vibra-media/media/u1/j1.jpg?X-Amz-Signature=s',
            'method': 'PUT',
            'headers': {'Content-Type': 'image/jpeg', 'Content-Length': '51200'},
            'expiresAt': '2026-12-04T10:10:00.000Z',
          });
        }
        return FakeResponse(200, media('j1'));
      };
      final e = FakeEncoder(webp: false);
      final result = await withFormats(e, ['webp', 'jpeg']).uploadFile('/tmp/p.jpg');
      expect(e.formats, ['webp', 'jpeg']);
      expect(result.id, 'j1');
      expect(storage.requests.single.headers['Content-Type'], 'image/jpeg');
    });

    test('without JPEG allowed, the WebP error is reported', () async {
      final e = FakeEncoder(webp: false);
      await expectLater(
        withFormats(e, ['webp']).encodeFile('/tmp/p.jpg'),
        throwsA(isA<MediaUploadException>().having((x) => x.code, 'code', 'WEBP_UNSUPPORTED')),
      );
      expect(e.formats, ['webp']);
    });
  });
}
