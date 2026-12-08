import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/api/api_client.dart';
import 'package:vibra_app/core/media/media_uploader.dart';
import 'package:vibra_app/core/providers.dart';
import 'package:vibra_app/core/storage/secure_store.dart';
import 'package:vibra_app/features/dev/media_upload_test_screen.dart';

import 'core/media_uploader_test.dart' show FakeEncoder, media;
import 'helpers.dart';

void main() {
  Future<void> pump(WidgetTester tester, FakeResponse Function(RequestOptions) server) async {
    final api = FakeAdapter(server);
    final dio = createDio(env: devEnv, store: SecureStore(MemorySecureKeyValue()), refresher: noRefresh, adapter: api);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          mediaUploaderProvider.overrideWithValue(
            MediaUploader(
              api: createApi(dio),
              encoder: FakeEncoder(),
              maxBytes: 300 * 1024,
              storage: Dio()..httpClientAdapter = FakeAdapter((_) => const FakeResponse(200)),
              backoff: (_) => Duration.zero,
            ),
          ),
          pickImageProvider.overrideWithValue((_) async => '/tmp/photo.jpg'),
        ],
        child: themed(const MediaUploadTestScreen()),
      ),
    );
  }

  testWidgets('picks a photo, uploads it and shows it from its URL', (tester) async {
    await pump(
      tester,
      (req) => req.path.endsWith('upload-url')
          ? const FakeResponse(200, {
              'mediaId': 'm1',
              'uploadUrl': 'https://acc.r2.cloudflarestorage.com/b/m1.webp?X-Amz-Signature=s',
              'method': 'PUT',
              'headers': {'Content-Type': 'image/webp', 'Content-Length': '51200'},
              'expiresAt': '2026-12-04T10:10:00.000Z',
            })
          : FakeResponse(200, media('m1')),
    );
    await tester.tap(find.text('Pick a photo'));
    await settle(tester);
    await tester.tap(find.text('Choose from gallery'));
    await settle(tester);
    final image = tester.widget<Image>(find.byKey(const Key('uploaded-image')));
    expect((image.image as NetworkImage).url, 'https://media.vibra.app/media/u1/m1.webp');
    expect(find.text('Uploaded 50 KB · 1080×810 · WebP'), findsOneWidget);
  });

  testWidgets('shows the server refusing a wrong type', (tester) async {
    await pump(tester, (_) => const FakeResponse(400, {'code': 'MEDIA_TYPE_NOT_ALLOWED', 'message': 'x', 'details': null}));
    await tester.tap(find.text('Try a PNG (wrong type)'));
    await settle(tester);
    expect(find.text('Refused: This file type is not allowed. (MEDIA_TYPE_NOT_ALLOWED)'), findsOneWidget);
  });
}
